// A local, per-account library. No upload, no remote retrieval, and no API keys.
const DB='vip-artist-library-v1',STORE='tracks',MAX_FILE=20*1024*1024,MAX_TOTAL=80*1024*1024,MAX_TRACKS=12;
const MIME=new Set(['audio/mpeg','audio/mp4','audio/wav','audio/aac','audio/ogg','audio/flac']);
const error=message=>new Error(message);
function ownerKey(owner){if(typeof owner!=='string'||!owner||owner.length>128)throw error('حساب الإدارة غير صالح.');return owner;}
function clean(value,max,required=true){const s=typeof value==='string'?value.trim():'';if((required&&!s)||s.length>max)throw error('تحقق من اسم الفنان والأغنية.');return s;}
function reference(value){
  const s=clean(value,500,false);if(!s)return '';
  let url;try{url=new URL(s);}catch{throw error('رابط المرجع غير صالح.');}
  const h=url.hostname.toLowerCase();
  if(url.protocol!=='https:'||url.username||url.password||url.port||!['youtube.com','youtu.be','tiktok.com'].some(d=>h===d||h.endsWith('.'+d)))throw error('المرجع يجب أن يكون رابط YouTube أو TikTok آمناً.');
  return url.href;
}
let dbPromise;
function database(){
  if(!dbPromise)dbPromise=new Promise((resolve,reject)=>{
    const req=indexedDB.open(DB,1);
    req.onupgradeneeded=()=>{const db=req.result;const store=db.createObjectStore(STORE,{keyPath:'id'});store.createIndex('owner','owner',{unique:false});};
    req.onsuccess=()=>resolve(req.result);
    req.onerror=()=>reject(error('تعذر فتح مكتبة الأغاني على هذا الجهاز.'));
    req.onblocked=()=>reject(error('أغلق نوافذ التطبيق الأخرى ثم حاول مجدداً.'));
  }).catch(e=>{dbPromise=null;throw e;});
  return dbPromise;
}
async function durationOf(blob){
  const url=URL.createObjectURL(blob),audio=new Audio();
  try{return await new Promise((resolve,reject)=>{
    const timer=setTimeout(()=>reject(error('تعذر قراءة مدة الملف الصوتي.')),10000);
    audio.preload='metadata';
    audio.onloadedmetadata=()=>{clearTimeout(timer);const d=audio.duration;Number.isFinite(d)&&d>=2&&d<=900?resolve(d):reject(error('اختر ملفاً صوتياً بين ثانيتين و15 دقيقة.'));};
    audio.onerror=()=>{clearTimeout(timer);reject(error('صيغة الصوت غير مدعومة في هذا المتصفح.'));};
    audio.src=url;audio.load();
  });}finally{audio.removeAttribute('src');audio.load();URL.revokeObjectURL(url);}
}
function publicInfo(r){return {id:r.id,artist:r.artist,title:r.title,source:r.source,mime:r.mime,duration:r.duration,size:r.blob.size};}
async function list(owner){
  ownerKey(owner);const db=await database();
  const rows=await new Promise((resolve,reject)=>{
    const tx=db.transaction(STORE,'readonly'),r=tx.objectStore(STORE).index('owner').getAll(owner);
    r.onsuccess=()=>resolve(r.result);r.onerror=()=>reject(error('تعذر قراءة المكتبة.'));
  });
  return JSON.stringify(rows.sort((a,b)=>a.artist.localeCompare(b.artist)||a.title.localeCompare(b.title)).map(publicInfo));
}
async function save(owner,artist,title,source,mime,bytes){
  ownerKey(owner);artist=clean(artist,80);title=clean(title,80);source=reference(source);
  if(!MIME.has(mime)||!(bytes instanceof Uint8Array)||!bytes.length||bytes.length>MAX_FILE)throw error('اختر ملف صوت مدعوماً حتى 20 MB.');
  const blob=new Blob([bytes],{type:mime});const duration=await durationOf(blob);
  const db=await database();const row={id:crypto.randomUUID(),owner,artist,title,source,mime,duration,blob};
  await new Promise((resolve,reject)=>{
    const tx=db.transaction(STORE,'readwrite'),store=tx.objectStore(STORE),req=store.index('owner').getAll(owner);let reason;
    req.onsuccess=()=>{
      if(req.result.length>=MAX_TRACKS||req.result.reduce((n,r)=>n+r.blob.size,0)+blob.size>MAX_TOTAL){reason='المكتبة ممتلئة (12 أغنية أو 80 MB). احذف ملفاً أولاً.';tx.abort();return;}
      store.add(row);
    };
    tx.oncomplete=()=>resolve();
    tx.onerror=()=>reject(error(reason||'تعذر حفظ الملف محلياً. تحقق من مساحة الجهاز.'));
    tx.onabort=()=>reject(error(reason||'تعذر حفظ الملف محلياً.'));
  });
  return JSON.stringify(publicInfo(row));
}
async function read(owner,id){
  ownerKey(owner);const db=await database();
  const row=await new Promise((resolve,reject)=>{
    const r=db.transaction(STORE,'readonly').objectStore(STORE).get(id);
    r.onsuccess=()=>resolve(r.result);r.onerror=()=>reject(error('تعذر قراءة الأغنية.'));
  });
  if(!row||row.owner!==owner)throw error('الأغنية غير موجودة على هذا الجهاز.');
  return new Uint8Array(await row.blob.arrayBuffer());
}
async function remove(owner,id){
  ownerKey(owner);const db=await database();
  return await new Promise((resolve,reject)=>{
    const tx=db.transaction(STORE,'readwrite'),store=tx.objectStore(STORE),r=store.get(id);let removed=false;
    r.onsuccess=()=>{if(r.result?.owner===owner){store.delete(id);removed=true;}};
    tx.oncomplete=()=>resolve(removed);tx.onerror=()=>reject(error('تعذر حذف الأغنية.'));
    tx.onabort=()=>reject(error('تعذر حذف الأغنية.'));
  });
}
export function installMusicLibrary(window){
  window.vipArtistLibraryList=list;window.vipArtistLibrarySave=save;window.vipArtistLibraryRead=read;window.vipArtistLibraryRemove=remove;
}
