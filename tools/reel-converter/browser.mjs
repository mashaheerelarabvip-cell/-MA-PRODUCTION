import { convertReelVideo } from './convert.mjs';

// The same bundled script is loaded on demand and run as a dedicated worker.
// The input stays local; transfer a copy so the caller's Dart buffer survives.
if (typeof document !== 'undefined') {
  const workerUrl = document.currentScript.src;
  window.vipConvertReelVideo = (bytes, onProgress, effect = 'none', strength = .7) => new Promise(resolve => {
    let worker, timer;
    const finish = result => {
      clearTimeout(timer);
      if (worker) worker.terminate();
      resolve(result);
    };
    try {
      worker = new Worker(workerUrl);
      timer = setTimeout(() => finish({error: 'انتهت مهلة التحويل. اختر مقطعاً أقصر وحاول مجدداً.'}), 120000);
      worker.onmessage = ({ data }) => {
        if (typeof data.progress === 'number') onProgress(data.progress);
        else if (data.bytes || data.error) finish(data);
      };
      worker.onerror = () => finish({error: 'تعذر تشغيل محوّل الفيديو في هذا المتصفح.'});
      const copy = new Uint8Array(bytes);
      worker.postMessage({bytes: copy, effect, strength}, [copy.buffer]);
    } catch (_) {
      finish({error: 'تعذر تشغيل محوّل الفيديو في هذا المتصفح.'});
    }
  });
} else {
  self.onmessage = async ({data}) => {
    try {
      const input = data instanceof Uint8Array ? {bytes:data} : data;
      const bytes = await convertReelVideo(input.bytes, progress => self.postMessage({progress}), input.effect, input.strength);
      self.postMessage({bytes}, [bytes.buffer]);
    } catch (error) {
      // Keep detailed internal diagnostic messages out of the UI.
      const message = error instanceof Error ? error.message : '';
      self.postMessage({error: /[\u0600-\u06ff]/.test(message) ? message : 'تعذر تحويل الفيديو. تأكد أنه MOV أو MP4 صالح، وجرّب مقطعاً أقصر أو متصفحاً أحدث.'});
    }
  };
}
