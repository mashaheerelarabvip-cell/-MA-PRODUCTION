// Local-only MOV/MP4 conversion. No media is sent over the network.
import { Input, BufferSource, Output, BufferTarget, Mp4OutputFormat, Conversion, MP4, QTFF, Quality } from 'mediabunny';

import { EFFECT_IDS, makeEffectProcessor } from './effects.mjs';

export const MAX_INPUT = 50 * 1024 * 1024;
export const MAX_OUTPUT = 6 * 1024 * 1024;
const fail = message => { throw new Error(message); };
const isMp4 = bytes => bytes.length >= 16 &&
  String.fromCharCode(...bytes.subarray(4, 8)) === 'ftyp' &&
  String.fromCharCode(...bytes.subarray(8, 12)) !== 'qt  ';

export async function convertReelVideo(bytes, progress = () => {}, effect = 'none', strength = .7) {
  if (!EFFECT_IDS.includes(effect) || !Number.isFinite(strength) || strength < .1 || strength > 1) {
    fail('تأثير الفيديو غير صالح.');
  }
  const hasEffect = effect !== 'none';
  if (!(bytes instanceof Uint8Array) || !bytes.length || bytes.length > MAX_INPUT) {
    fail('اختر فيديو MOV أو MP4 لا يزيد عن 50 MB.');
  }
  const input = new Input({ source: new BufferSource(bytes), formats: [MP4, QTFF] });
  try {
    const video = await input.getPrimaryVideoTrack();
    const audio = await input.getPrimaryAudioTrack();
    if (!video) fail('لم يتم العثور على مسار فيديو صالح.');
    const duration = await input.computeDuration();
    if (!Number.isFinite(duration) || duration <= 0) fail('تعذر قراءة مدة الفيديو.');
    const sourceAvc = await video.getCodec() === 'avc';
    const sourceAac = !audio || await audio.getCodec() === 'aac';
    const verify = async result => {
      if (!isMp4(result)) fail('تعذر إنشاء ملف MP4 صالح.');
      const check = new Input({ source: new BufferSource(result), formats: [MP4] });
      try {
        const v = await check.getPrimaryVideoTrack();
        const a = await check.getPrimaryAudioTrack();
        const seconds = await check.computeDuration();
        if (!v || await v.getCodec() !== 'avc' ||
            (audio && (!a || await a.getCodec() !== 'aac')) ||
            Math.abs(seconds - duration) > Math.max(1, duration * 0.05)) {
          fail('تعذر الحفاظ على الفيديو والصوت بالكامل.');
        }
      } finally { check.dispose(); }
      return result;
    };
    const attempt = async (videoOptions, start, span) => {
      const target = new BufferTarget();
      const output = new Output({ format: new Mp4OutputFormat(), target });
      const conversion = await Conversion.init({
        input, output, tracks: 'primary', video: videoOptions,
        audio: { codec: 'aac' }, tags: {},
      });
      if (!conversion.isValid || conversion.discardedTracks.some(d => d.track === video || d.track === audio)) {
        fail('ترميز الفيديو أو الصوت غير مدعوم على هذا الجهاز. جرّب فيديو H.264 مع AAC.');
      }
      conversion.onProgress = p => progress(start + Math.max(0, Math.min(1, p)) * span);
      await conversion.execute();
      if (!target.buffer) fail('تعذر تجهيز الفيديو.');
      return new Uint8Array(target.buffer);
    };
    progress(0.05);
    // Repackage compatible iPhone MOV losslessly, without needing WebCodecs.
    if (!hasEffect && bytes.length <= MAX_OUTPUT && sourceAvc && sourceAac) {
      const result = await attempt({ codec: 'avc' }, 0.05, 0.35);
      if (result.length <= MAX_OUTPUT) {
        await verify(result);
        progress(1);
        return result;
      }
    }
    if (hasEffect && duration > 60) fail('مؤثرات الفيديو تدعم مقطعاً حتى دقيقة واحدة. اختر مقطعاً أقصر.');
    if (hasEffect && (typeof OffscreenCanvas === 'undefined' || typeof VideoEncoder === 'undefined' || typeof VideoDecoder === 'undefined')) {
      fail('هذا المتصفح لا يدعم مؤثرات الفيديو. يمكنك نشر الفيديو الأصلي أو استخدام متصفح يدعم معالجة H.264.');
    }
    if (duration > 120) fail('الضغط يدعم فيديوهات حتى دقيقتين. اختر مقطعاً أقصر.');
    const width = await video.getDisplayWidth();
    const height = await video.getDisplayHeight();
    // Reserve room for the original AAC track and MP4 container. Retry more
    // conservatively if the first output still exceeds the gateway limit.
    for (const [index, ratio] of [0.75, 0.50].entries()) {
      const bitrate = Math.floor((MAX_OUTPUT * 8 * ratio / duration) - 192000);
      if (bitrate < 100000) fail('الفيديو طويل بالنسبة إلى حد 6 MB. اختر مقطعاً أقصر.');
      const scale = Math.min(1, (index === 0 ? 960 : 720) / Math.max(width, height));
      const w = Math.max(2, 2 * Math.floor(width * scale / 2));
      const h = Math.max(2, 2 * Math.floor(height * scale / 2));
      const result = await attempt({
        codec: 'avc', forceTranscode: true, width: w, height: h, fit: 'contain',
        quality: new Quality({ bitrate: Math.min(bitrate, 4000000), bitrateMode: 'constant' }),
        ...(hasEffect ? {
          allowTransformationMetadata: false,
          process: makeEffectProcessor(effect, strength, w, h),
          processedWidth: w, processedHeight: h,
        } : {}),
      }, 0.40 + index * 0.28, 0.28);
      if (result.length <= MAX_OUTPUT) {
        await verify(result);
        progress(1);
        return result;
      }
    }
    fail('بقي حجم الفيديو أكبر من 6 MB بعد الضغط. اختر مقطعاً أقصر.');
  } finally { input.dispose(); }
}
