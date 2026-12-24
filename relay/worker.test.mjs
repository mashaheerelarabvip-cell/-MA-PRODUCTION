import {test} from "node:test";
import assert from "node:assert/strict";
import {handle} from "./worker.mjs";
const origin = "https://example.test";
const allow = {limit: async () => ({success:true})};
const env = {TURN_KEY_ID:"test", TURN_KEY_API_TOKEN:"test", FIREBASE_WEB_API_KEY:"test",
  FIREBASE_PROJECT_ID:"test", ALLOWED_ORIGINS:origin, UID_LIMIT:allow, IP_LIMIT:allow};
const req = (token = "test", site = origin, method = "POST") =>
  new Request("https://worker.test/turn", {method, headers:{Origin:site, ...(token ? {Authorization:"Bearer " + token} : {})}});
const json = (status, data) => new Response(JSON.stringify(data), {status});
const mock = (changes = {}) => async url => {
  if (url.includes("accounts:lookup")) return json(changes.authStatus || 200, {users:[{localId:"uid", emailVerified:changes.verified ?? true}]});
  if (url.includes("/chatAccess/")) return json(200, {fields:{enabled:{booleanValue:changes.member ?? true}}});
  if (url.includes("/chatSanctions/")) return changes.banned ? json(200, {fields:{mode:{stringValue:"ban"}}}) : json(404, {});
  if (url.includes("generate-ice-servers")) return json(changes.turnStatus || 201, {iceServers:[{urls:["turns:turn.cloudflare.com:443?transport=tcp"], username:"temp", credential:"temp"}]});
  throw Error("Unexpected request");
};
test("accepts only allowed browser origin and signed-in members", async () => {
  const response = await handle(req(), env, mock());
  assert.equal(response.status, 200);
  assert.equal(response.headers.get("cache-control"), "no-store");
  assert.equal(response.headers.get("access-control-allow-origin"), origin);
  assert.equal((await response.json()).iceServers[0].username, "temp");
});
test("preflight, untrusted origin and missing token", async () => {
  assert.equal((await handle(req("",origin,"OPTIONS"),env,mock())).status,204);
  assert.equal((await handle(req("x","https://unknown.test"),env,mock())).status,403);
  assert.equal((await handle(req(""),env,mock())).status,401);
});
test("denies invalid tokens, unverified, banned, and unauthorized accounts", async () => {
  for (const [changes, status] of [[{authStatus:400},401],[{verified:false},403],[{member:false},403],[{banned:true},403]]) {
    assert.equal((await handle(req(),env,mock(changes))).status,status);
  }
});
test("refuses requests exceeding limit or when TURN is unavailable", async () => {
  const deny = {limit: async () => ({success:false})};
  assert.equal((await handle(req(),{...env,UID_LIMIT:deny},mock())).status,429);
  assert.equal((await handle(req(),env,mock({turnStatus:500}))).status,503);
});
