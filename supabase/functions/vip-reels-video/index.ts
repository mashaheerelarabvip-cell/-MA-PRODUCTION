import { createClient } from "npm:@supabase/supabase-js@2.49.4";
import { handle, firebaseAccess } from "./handler.mjs";

const url = Deno.env.get("SUPABASE_URL");
const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const project = Deno.env.get("FIREBASE_PROJECT_ID");
const key = Deno.env.get("FIREBASE_WEB_API_KEY");
const allowed = (Deno.env.get("VIP_REELS_ALLOWED_ORIGINS") ?? "").split(",").map(x=>x.trim()).filter(Boolean);
const enabled = Deno.env.get("VIP_REELS_VIDEO_ENABLED") === "true";
const bucket = "vip-reels-video";
Deno.serve(async (request: Request) => {
  if (!enabled || !url || !service || project !== "ma-production-vip" || !key || !allowed.length) {
    return new Response(JSON.stringify({error:"not_configured"}),{status:503,headers:{"Content-Type":"application/json","Cache-Control":"no-store"}});
  }
  const sb = createClient(url, service, {auth:{persistSession:false,autoRefreshToken:false}});
  const auth = firebaseAccess(project,key);
  const rpc = async (name:string,args:Record<string,unknown>) => {
    const {data,error}=await sb.rpc(name,args);
    if(error) throw new Error("quota_unavailable");
    return data;
  };
  return handle(request,{
    ...auth,
    reserve:(uid:string,id:string,bytes:number)=>rpc("vip_video_reserve",{p_uid:uid,p_post:id,p_bytes:bytes}),
    authorizeDownload:(uid:string,id:string,owner:string)=>rpc("vip_video_allow_download",{p_uid:uid,p_post:id,p_owner:owner}),
    completeUpload:(id:string,owner:string)=>rpc("vip_video_commit_upload",{p_post:id,p_owner:owner}),
    beginDelete:(id:string,owner:string)=>rpc("vip_video_begin_delete",{p_post:id,p_owner:owner}),
    release:(id:string,owner:string)=>rpc("vip_video_release",{p_post:id,p_owner:owner}),
    upload:async(path:string,bytes:Uint8Array)=>{
      const {error}=await sb.storage.from(bucket).upload(path,bytes,{contentType:"video/mp4",cacheControl:"0",upsert:false});
      if(error) throw new Error("upload_failed");
    },
    download:async(path:string)=>{
      const {data,error}=await sb.storage.from(bucket).download(path);
      if(error||!data||data.size>6*1024*1024) throw new Error("download_failed");
      return new Uint8Array(await data.arrayBuffer());
    },
    remove:async(path:string)=>{
      const {error}=await sb.storage.from(bucket).remove([path]);
      if(error) throw new Error("delete_failed");
    }
  },allowed,{adminOnly:true});
});
