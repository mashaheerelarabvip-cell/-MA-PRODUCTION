import { setPreviewPlaybackRate, setPreviewVolume } from './preview-rate.mjs';
import { installMusicLibrary } from './music-library.mjs';
import { convertReelVideo } from './convert.mjs';
import { editReelTimeline, stillToReelVideo, editManualVideo } from './timeline.mjs';

// The same bundled script is loaded on demand and run as a dedicated worker.
// The input stays local; transfer a copy so the caller's Dart buffer survives.
if (typeof document !== 'undefined') {
  const workerUrl = document.currentScript.src;
  installMusicLibrary(window);
  window.vipSetPreviewPlaybackRate = setPreviewPlaybackRate;
  window.vipSetPreviewVolume = setPreviewVolume;
  const run = (message, onProgress, timeout=120000) => new Promise(resolve => {
    let worker, timer;
    const finish = result => {
      clearTimeout(timer);
      if (worker) worker.terminate();
      resolve(result);
    };
    try {
      worker = new Worker(workerUrl);
      timer = setTimeout(() => finish({error: 'انتهت مهلة التحويل. اختر مقطعاً أقصر وحاول مجدداً.'}), timeout);
      worker.onmessage = ({ data }) => {
        if (typeof data.progress === 'number') onProgress(data.progress);
        else if (data.bytes || data.error) finish(data);
      };
      worker.onerror = () => finish({error: 'تعذر تشغيل محوّل الفيديو في هذا المتصفح.'});
      const transfers=[];
      for(const name of ['bytes','second','music']) if(message[name]) {message[name]=new Uint8Array(message[name]);transfers.push(message[name].buffer);}
      if(Array.isArray(message.extras))message.extras=message.extras.map(bytes=>{const copy=new Uint8Array(bytes);transfers.push(copy.buffer);return copy;});
      worker.postMessage(message,transfers);
    } catch (_) {
      finish({error: 'تعذر تشغيل محوّل الفيديو في هذا المتصفح.'});
    }
  });
  window.vipConvertReelVideo = (bytes,onProgress,effect='none',strength=.7) => run({bytes,effect,strength},onProgress);
  window.vipManualEditVideo = (bytes,onProgress,options) => run({action:'manual',bytes,options},onProgress,180000);
  window.vipStillToReelVideo = (bytes,onProgress) => run({action:'still',bytes},onProgress);
  window.vipEditReelTimeline = (bytes,second,onProgress,transition,seconds,sound,music,musicVolume,autoCut=false,textStyle=null,extras=[],musicStart=0) => run({action:'timeline',bytes,second,transition,seconds,sound,music,musicVolume,autoCut,textStyle,extras,musicStart},onProgress,180000);
} else {
  self.onmessage = async ({data}) => {
    try {
      const input = data instanceof Uint8Array ? {bytes:data} : data;
      const report=progress=>self.postMessage({progress});
      const bytes = input.action==='timeline'
        ? await editReelTimeline(input.bytes,input.second,report,input.transition,input.seconds,input.sound,input.music,input.musicVolume,input.autoCut,input.textStyle,input.extras,input.musicStart)
        : input.action==='manual' ? await editManualVideo(input.bytes,input.options,report)
        : input.action==='still' ? await stillToReelVideo(input.bytes,report)
        : await convertReelVideo(input.bytes,report,input.effect,input.strength);
      self.postMessage({bytes}, [bytes.buffer]);
    } catch (error) {
      // Keep detailed internal diagnostic messages out of the UI.
      const message = error instanceof Error ? error.message : '';
      console.error('VIP video converter:',message);
      self.postMessage({error: /[\u0600-\u06ff]/.test(message) ? message : 'تعذر تحويل الفيديو. تأكد أنه MOV أو MP4 صالح، وجرّب مقطعاً أقصر أو متصفحاً أحدث.'});
    }
  };
}
