import 'dart:typed_data';

const maxReelVideoBytes = 6 * 1024 * 1024;

void validateReelVideoSize(int size) {
  if (size < 1) {
    throw StateError('الملف فارغ. اختر فيديو MP4 محفوظاً على الجهاز.');
  }
  if (size > maxReelVideoBytes) {
    throw StateError('حجم الفيديو أكبر من 6 MB. اختر فيديو MP4 أقصر أو اضغطه.');
  }
}

// Match the existing gateway's MP4 envelope checks; not a codec or full media validation.
void validateReelVideoBytes(Uint8List bytes) {
  validateReelVideoSize(bytes.length);
  if (bytes.length < 16 || String.fromCharCodes(bytes.sublist(4,8)) != 'ftyp') {
    throw StateError('هذا الملف ليس فيديو MP4 صالحاً. اختر MP4 من الملفات.');
  }
  if (String.fromCharCodes(bytes.sublist(8,12)) == 'qt  ') {
    throw StateError('الفيديو بصيغة MOV وليس MP4. حوّله إلى MP4 أولاً.');
  }
}
