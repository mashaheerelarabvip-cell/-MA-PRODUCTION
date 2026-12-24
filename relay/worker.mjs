// Cloudflare Worker: issue short-lived relay credentials only to verified, authorized members.
// All long-lived credentials are configured as secrets in Cloudflare, never in Flutter.
export async function handle(request, env, fetcher = fetch) {
  const origin = request.headers.get("Origin");
  const allowed = (env.ALLOWED_ORIGINS || "").split(",").map(s => s.trim()).filter(Boolean);
  const cors = origin && allowed.includes(origin);
  const headers = {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "Vary": "Origin",
    ...(cors ? {"Access-Control-Allow-Origin": origin,
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Authorization, Accept, Content-Type"} : {})
  };
  const respond = (status, data) => new Response(JSON.stringify(data), {status, headers});
  if (new URL(request.url).pathname !== "/turn") return respond(404, {error: "not_found"});
  if (origin && !cors) return respond(403, {error: "origin_not_allowed"});
  if (request.method === "OPTIONS") return new Response(null, {status: cors ? 204 : 403, headers});
  if (request.method !== "POST") return respond(405, {error: "method_not_allowed"});
  if (!env.TURN_KEY_ID || !env.TURN_KEY_API_TOKEN || !env.FIREBASE_WEB_API_KEY ||
      !env.FIREBASE_PROJECT_ID || !env.UID_LIMIT || !env.IP_LIMIT)
    return respond(503, {error: "relay_not_configured"});
  const authorization = request.headers.get("Authorization") || "";
  const token = authorization.startsWith("Bearer ") ? authorization.slice(7) : "";
  if (!token || token.length > 8192) return respond(401, {error: "sign_in_required"});
  try {
    const ip = request.headers.get("CF-Connecting-IP") || "unknown";
    if (!(await env.IP_LIMIT.limit({key: ip})).success) return respond(429, {error: "try_later"});
    const userResult = await fetcher("https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=" +
      encodeURIComponent(env.FIREBASE_WEB_API_KEY), {
      method: "POST", headers: {"Content-Type": "application/json"},
      body: JSON.stringify({idToken: token}), redirect: "error"
    });
    if (!userResult.ok) return respond(userResult.status === 400 || userResult.status === 401 ? 401 : 503,
      {error: "account_check_failed"});
    const user = (await userResult.json()).users?.[0];
    const uid = user?.localId;
    if (!uid || user.emailVerified !== true || user.disabled === true) return respond(403, {error: "verified_account_required"});
    if (!(await env.UID_LIMIT.limit({key: uid})).success) return respond(429, {error: "try_later"});
    const root = "https://firestore.googleapis.com/v1/projects/" +
      encodeURIComponent(env.FIREBASE_PROJECT_ID) + "/databases/(default)/documents/";
    const get = name => fetcher(root + name + "/" + encodeURIComponent(uid),
      {headers: {Authorization: authorization}, redirect: "error"});
    const [access, sanction] = await Promise.all([get("chatAccess"), get("chatSanctions")]);
    if (!access.ok) return respond(access.status === 403 || access.status === 404 ? 403 : 503, {error: "membership_check_failed"});
    if ((await access.json()).fields?.enabled?.booleanValue !== true) return respond(403, {error: "membership_required"});
    if (sanction.status !== 404 && !sanction.ok) return respond(sanction.status === 403 ? 403 : 503, {error: "sanction_check_failed"});
    if (sanction.ok && (await sanction.json()).fields?.mode?.stringValue === "ban") return respond(403, {error: "membership_required"});
    const result = await fetcher("https://rtc.live.cloudflare.com/v1/turn/keys/" +
      encodeURIComponent(env.TURN_KEY_ID) + "/credentials/generate-ice-servers", {
      method: "POST", headers: {"Authorization": "Bearer " + env.TURN_KEY_API_TOKEN,
        "Content-Type": "application/json"}, body: JSON.stringify({ttl: 14400}), redirect: "error"
    });
    if (!result.ok) return respond(503, {error: "relay_unavailable"});
    const body = await result.json();
    if (!Array.isArray(body.iceServers) || !body.iceServers.some(s => s.username && s.credential &&
      (Array.isArray(s.urls) ? s.urls : [s.urls]).some(u => typeof u === "string" && u.startsWith("turns:") && u.includes(":443"))))
      return respond(503, {error: "relay_unavailable"});
    return respond(200, {iceServers: body.iceServers});
  } catch {
    // Never include user tokens or provider errors in client responses or logs.
    return respond(503, {error: "relay_unavailable"});
  }
}
export default {fetch: (request, env) => handle(request, env)};
