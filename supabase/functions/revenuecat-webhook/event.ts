/** Turns a RevenueCat webhook event into the arguments of `apply_billing_event`, or null when it changes nothing. */
export type Change = { p_id: string; p_at: string; p_user: string; p_until: string | null; p_from: string[] };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const uuids = (v: unknown): string[] => (Array.isArray(v) ? v : [v]).filter((x): x is string => typeof x === "string" && UUID.test(x));
const iso = (ms: unknown): string | null => (typeof ms === "number" && Number.isFinite(ms) && ms > 0 && ms < 8.64e15 ? new Date(ms).toISOString() : null);

export function toChange(body: unknown): Change | null {
  // deno-lint-ignore no-explicit-any
  const e = (body as any)?.event;
  const at = iso(e?.event_timestamp_ms);
  if (typeof e?.id !== "string" || e.id.length > 100 || !at) return null;

  if (e.type === "TRANSFER") {
    const [to] = uuids(e.transferred_to), from = uuids(e.transferred_from).filter((id) => id !== to);
    return to && from.length ? { p_id: e.id, p_at: at, p_user: to, p_until: null, p_from: from } : null;
  }
  // These announce something that has not happened yet, or say nothing about access.
  if (["TEST", "PRODUCT_CHANGE", "SUBSCRIPTION_PAUSED", "INVOICE_ISSUANCE"].includes(e.type)) return null;
  if (!Array.isArray(e.entitlement_ids) || !e.entitlement_ids.includes("premium")) return null;

  const [user] = uuids([e.app_user_id, e.original_app_user_id, ...(Array.isArray(e.aliases) ? e.aliases : [])]);
  const until = iso(Math.max(e.expiration_at_ms ?? 0, e.grace_period_expiration_at_ms ?? 0));
  return user && until ? { p_id: e.id, p_at: at, p_user: user, p_until: until, p_from: [] } : null;
}

/** Compares in constant time, so the secret cannot be guessed letter by letter. */
export async function sameSecret(a: string, b: string): Promise<boolean> {
  const hash = async (s: string) => new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s)));
  const [x, y] = await Promise.all([hash(a), hash(b)]);
  return x.reduce((diff, v, i) => diff | (v ^ y[i]), 0) === 0;
}
