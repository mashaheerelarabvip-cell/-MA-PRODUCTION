// Private video gateway for MA Production. Never issue a public/signed media URL.
export const MAX_VIDEO_BYTES = 6 * 1024 * 1024;
const UID = /^[A-Za-z0-9_-]{1,128}$/;
const POST = /^[A-Za-z0-9]{20}$/;
const VIDEO_STATES = new Set(["uploading","pending","approved","rejected","removed"]);
const mp4Brands = new Set(["isom","iso2","iso4","iso5","iso6","mp41","mp42","avc1","M4V ","MSNV","dash","cmfc","cmfs"]);
const brand = (bytes, offset) => String.fromCharCode(...bytes.subarray(offset,offset+4));

export function validMp4(bytes) {
  if (!(bytes instanceof Uint8Array) || bytes.length < 16 || bytes.length > MAX_VIDEO_BYTES || brand(bytes,4) !== "ftyp") return false;
  const size = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength).getUint32(0);
  if (size < 16 || size > Math.min(bytes.length,4096) || size % 4 !== 0 || brand(bytes,8) === "qt  ") return false;
  if (mp4Brands.has(brand(bytes,8))) return true;
  for (let i=16;i+4<=size;i+=4) if (mp4Brands.has(brand(bytes,i))) return true;
  return false;
}

async function boundedBody(request) {
  const length = request.headers.get("Content-Length");
  if (length !== null && (!/^\d+$/.test(length) || Number(length) > MAX_VIDEO_BYTES)) return null;
  const reader = request.body?.getReader();
  if (!reader) return null;
  const parts = [];
  let total=0;
  try {
    while (true) {
      const {done,value} = await reader.read();
      if (done) break;
      total += value.byteLength;
      if (total > MAX_VIDEO_BYTES) { await reader.cancel(); return null; }
      parts.push(value);
    }
  } finally { reader.releaseLock(); }
  if (total === 0 || (length !== null && total !== Number(length))) return null;
  const bytes=new Uint8Array(total);
  let offset=0;
  for (const part of parts) { bytes.set(part,offset); offset+=part.byteLength; }
  return bytes;
}

// deps: authenticate(token), getPost(token,id), reserve(uid,id,bytes),
//       authorizeDownload(uid,id,owner), upload(path,bytes), completeUpload(id,owner),
//       download(path), beginDelete(id,owner), remove(path), release(id,owner). All errors fail closed.
export async function handle(request, deps, allowedOrigins, {adminOnly=true}={}) {
  const origin=request.headers.get("Origin");
  const allowed=origin && allowedOrigins.includes(origin);
  const headers={"Cache-Control":"private, no-store","Vary":"Origin","X-Content-Type-Options":"nosniff",
    ...(allowed?{"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Methods":"GET, PUT, DELETE, OPTIONS","Access-Control-Allow-Headers":"Authorization, Content-Type, apikey"}:{})};
  const error=(status,code)=>new Response(JSON.stringify({error:code}),{status,headers:{...headers,"Content-Type":"application/json"}});
  if(origin&&!allowed) return error(403,"origin_not_allowed");
  if(request.method==="OPTIONS") return new Response(null,{status:allowed?204:403,headers});
  if(!["GET","PUT","DELETE"].includes(request.method)) return error(405,"method_not_allowed");
  const id=new URL(request.url).searchParams.get("post")||"";
  if(!POST.test(id)) return error(400,"invalid_post");
  const match=/^Bearer ([A-Za-z0-9_.-]{20,8192})$/.exec(request.headers.get("Authorization")||"");
  if(!match) return error(401,"sign_in_required");
  const token=match[1];
  try {
    const actor=await deps.authenticate(token);
    if(!actor || !UID.test(actor.uid) || actor.member!==true || actor.banned===true) return error(403,"membership_required");
    // Commissioning: verified admitted administrators only, even for approved videos.
    if(adminOnly && actor.admin!==true) return error(403,"admin_pilot_only");
    const post=await deps.getPost(token,id);
    if(!post || post.kind!=="video" || !UID.test(post.owner) || !VIDEO_STATES.has(post.status)) return error(404,"post_not_found");
    const owner=post.owner, mine=owner===actor.uid, admin=actor.admin===true;
    const path=owner+"/"+id+".mp4";
    if(request.method==="PUT") {
      if(!mine || actor.muted===true || post.status!=="uploading") return error(403,"upload_not_allowed");
      if(request.headers.get("Content-Type")?.split(";")[0].trim()!=="video/mp4") return error(415,"mp4_required");
      const bytes=await boundedBody(request);
      if(!bytes) return error(413,"video_too_large");
      if(!validMp4(bytes)) return error(415,"mp4_required");
      if(!await deps.reserve(actor.uid,id,bytes.length)) return error(429,"storage_limit");
      // Retain the reservation if upload outcome is uncertain. Only confirmed deletion
      // can free capacity; this prevents concurrent failures from exceeding the cap.
      await deps.upload(path,bytes);
      if(!await deps.completeUpload(id,owner)) return error(503,"video_unavailable");
      return new Response(null,{status:204,headers});
    }
    if(request.method==="DELETE") {
      if(!mine&&!admin) return error(403,"delete_not_allowed");
      const outcome=await deps.beginDelete(id,owner);
      if(outcome===0) return new Response(null,{status:204,headers});
      if(outcome!==1) return error(409,"upload_in_progress");
      await deps.remove(path);
      await deps.release(id,owner);
      return new Response(null,{status:204,headers});
    }
    if(post.status==="removed" || (post.status!=="approved"&&!mine&&!admin)) return error(403,"video_not_available");
    const expected=await deps.authorizeDownload(actor.uid,id,owner);
    if(!Number.isInteger(expected)||expected<1||expected>MAX_VIDEO_BYTES) return error(429,"download_limit");
    const data=await deps.download(path);
    if(!(data instanceof Uint8Array)||data.length!==expected||!validMp4(data)) return error(503,"video_unavailable");
    return new Response(data,{status:200,headers:{...headers,"Content-Type":"video/mp4","Content-Length":String(data.length)}});
  } catch {
    return error(503,"video_unavailable");
  }
}

// Use Firebase's account lookup and the caller's own token against Firestore.
// Firebase Security Rules are still enforced; no Firebase Admin secret is used.
export function firebaseAccess(project,key,fetcher=fetch) {
  if(project!=="ma-production-vip"||!key) throw new Error("firebase_not_configured");
  const root="https://firestore.googleapis.com/v1/projects/"+encodeURIComponent(project)+"/databases/(default)/documents/";
  async function get(token,col,id) {
    const response=await fetcher(root+col+"/"+encodeURIComponent(id),{headers:{Authorization:"Bearer "+token},redirect:"error"});
    if(response.status===404||response.status===403||response.status===401) return null;
    if(!response.ok) throw new Error("firestore_unavailable");
    return (await response.json()).fields||{};
  }
  return {
    async authenticate(token) {
      const result=await fetcher("https://identitytoolkit.googleapis.com/v1/accounts:lookup?key="+encodeURIComponent(key),{
        method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({idToken:token}),redirect:"error"});
      if(result.status===400||result.status===401||result.status===403) return null;
      if(!result.ok) throw new Error("auth_unavailable");
      const user=(await result.json()).users?.[0];
      if(!user?.localId||!UID.test(user.localId)||user.emailVerified!==true||user.disabled===true) return null;
      // Sanction and admin reads must distinguish a genuine absence (404)
      // from a permission failure (403/401). Fail closed on the latter.
      const uid=user.localId;
      const [access,sanction,admin]=await Promise.all(["chatAccess","chatSanctions","chatAdmins"].map(async col=>{
        const response=await fetcher(root+col+"/"+encodeURIComponent(uid),{headers:{Authorization:"Bearer "+token},redirect:"error"});
        if(response.status===404) return null;
        if(!response.ok) throw new Error("membership_unavailable");
        return (await response.json()).fields||{};
      }));
      return {uid,member:access?.enabled?.booleanValue===true,
        banned:sanction?.mode?.stringValue==="ban",muted:sanction?.mode?.stringValue==="mute",admin:admin?.enabled?.booleanValue===true};
    },
    async getPost(token,id) {
      const fields=await get(token,"vipReelsV1",id);
      return fields?{owner:fields.owner?.stringValue,kind:fields.kind?.stringValue,status:fields.status?.stringValue}:null;
    }
  };
}
