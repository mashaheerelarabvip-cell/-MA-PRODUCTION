// Only change the matching local video; never other players on the page.
// Platform views can sit inside an open Flutter shadow root.
const allowedRates=new Set([.5,.75,1,1.25,1.5,2]);
function findLocalVideo(url,root){
  if(typeof url!=='string'||!url.startsWith('blob:'))return null;
  const find=(scope)=>{
    for(const video of scope.querySelectorAll('video')){
      if(video.src===url||video.currentSrc===url)return video;
    }
    for(const el of scope.querySelectorAll('*')){
      if(el.shadowRoot){const video=find(el.shadowRoot);if(video)return video;}
    }
    return null;
  };
  return find(root);
}
export function setPreviewPlaybackRate(url,rate,root=document){
  if(!allowedRates.has(rate))return 0;
  try{
    const video=findLocalVideo(url,root);if(!video)return 0;
    video.defaultPlaybackRate=rate;
    video.playbackRate=rate;
    try{if('preservesPitch' in video)video.preservesPitch=false;}catch(_){}
    return Math.abs(video.playbackRate-rate)<.01?video.playbackRate:0;
  }catch(_){return 0;}
}
export function setPreviewVolume(url,volume,root=document){
  if(!Number.isFinite(volume)||volume<0||volume>1)return false;
  try{
    const video=findLocalVideo(url,root);if(!video)return false;
    video.muted=volume===0;
    try{video.volume=volume;}catch(_){}
    return volume===0?video.muted:!video.muted&&Math.abs(video.volume-volume)<.02;
  }catch(_){return false;}
}
