import { sameSecret, toChange } from "./event.ts";

// RevenueCat calls this after every purchase, renewal, refund and expiry.
// JWT checking is off for this function; the shared secret below takes its place.
const secret = Deno.env.get("REVENUECAT_WEBHOOK_SECRET") ?? "";
const url = Deno.env.get("SUPABASE_URL")!, key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response(null, { status: 405 });
  if (secret.length < 32 || !(await sameSecret(req.headers.get("authorization") ?? "", `Bearer ${secret}`))) return new Response(null, { status: 401 });

  let body: unknown;
  try {
    const text = await req.text();
    if (text.length > 100_000) return new Response(null, { status: 413 });
    body = JSON.parse(text);
  } catch {
    return new Response(null, { status: 400 });
  }

  const change = toChange(body);
  if (!change) return new Response(null, { status: 204 });

  const res = await fetch(`${url}/rest/v1/rpc/apply_billing_event`, {
    method: "POST",
    headers: { apikey: key, authorization: `Bearer ${key}`, "content-type": "application/json" },
    body: JSON.stringify(change),
  });
  if (!res.ok) {
    console.error("billing event not saved", res.status); // No user data in the log.
    return new Response(null, { status: 500 }); // RevenueCat tries again.
  }
  return new Response(null, { status: 204 });
});
