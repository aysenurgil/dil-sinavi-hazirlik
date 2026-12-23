import assert from "node:assert/strict";
import { sameSecret, toChange } from "../functions/revenuecat-webhook/event.ts";

const A = "11111111-1111-4111-8111-111111111111", B = "22222222-2222-4222-8222-222222222222";
const base = { id: "e1", type: "RENEWAL", event_timestamp_ms: 1.8e12, app_user_id: A, entitlement_ids: ["premium"], expiration_at_ms: 1.9e12 };
const until = new Date(1.9e12).toISOString();
const of = (x) => toChange({ event: { ...base, ...x } });

assert.deepEqual(of({}), { p_id: "e1", p_at: new Date(1.8e12).toISOString(), p_user: A, p_until: until, p_from: [] });
assert.equal(of({ type: "BILLING_ISSUE", grace_period_expiration_at_ms: 1.95e12 }).p_until, new Date(1.95e12).toISOString());
assert.equal(of({ app_user_id: "$RCAnonymousID:x", aliases: ["$RCAnonymousID:x", B] }).p_user, B);
for (const x of [{ type: "TEST" }, { type: "PRODUCT_CHANGE" }, { entitlement_ids: null }, { entitlement_ids: ["other"] }, { app_user_id: "me' or 1=1" }, { expiration_at_ms: null }, { id: 5 }, { event_timestamp_ms: "now" }]) assert.equal(of(x), null, JSON.stringify(x));
assert.deepEqual(of({ type: "TRANSFER", transferred_from: [A, "$RCAnonymousID:x"], transferred_to: [B] }), { p_id: "e1", p_at: new Date(1.8e12).toISOString(), p_user: B, p_until: null, p_from: [A] });
assert.equal(of({ type: "TRANSFER", transferred_from: ["$RCAnonymousID:x"], transferred_to: [B] }), null);
for (const x of [null, {}, [], "x", { event: null }]) assert.equal(toChange(x), null);
assert.equal(await sameSecret("Bearer a", "Bearer a"), true);
assert.equal(await sameSecret("Bearer a", "Bearer b"), false);
assert.equal(await sameSecret("", "Bearer a"), false);
console.log("all webhook checks passed");
