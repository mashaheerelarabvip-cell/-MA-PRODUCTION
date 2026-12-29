// Only change the matching local video; never other players on the page.
// Platform views can sit inside an open Flutter shadow root.
const allowedRates=new Set([.5,.75,1,1.25,1.5,2]);
export function setPreviewPlaybackRate(url,rate,root=document){
  if(typeof url!=='string'||!url.startsWith('blob:')||!allowedRates.has(rate))return 0;
  const find=(scope)=>{
    for(const video of scope.querySelectorAll('video')){
      if(video.src===url||video.currentSrc===url)return video;
    }
    for(const el of scope.querySelectorAll('*')){
      if(el.shadowRoot){const video=find(el.shadowRoot);if(video)return video;}
    }
    return null;
  };
  try{
    const video=find(root);
    if(!video)return 0;
    video.defaultPlaybackRate=rate;
    video.playbackRate=rate;
    // The export retimes sound rather than preserving pitch.
    try{if('preservesPitch' in video)video.preservesPitch=false;}catch(_){}
    return Math.abs(video.playbackRate-rate)<.01?video.playbackRate:0;
  }catch(_){return 0;}
}
