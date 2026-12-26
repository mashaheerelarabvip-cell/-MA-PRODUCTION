import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:arab_vip/reel_video_validation.dart';

Uint8List header(String brand) => Uint8List.fromList([
  0, 0, 0, 16, ...'ftyp'.codeUnits, ...brand.codeUnits, 0, 0, 0, 0,
]);

void main() {
  test('MP4 envelope and exact size limit', () {
    expect(() => validateReelVideoBytes(header('isom')), returnsNormally);
    expect(() => validateReelVideoSize(maxReelVideoBytes), returnsNormally);
  });
  test('QuickTime MOV rejected, even if extension renamed', () {
    expect(() => validateReelVideoBytes(header('qt  ')), throwsStateError);
  });
  test('empty, malformed and oversized media rejected', () {
    expect(() => validateReelVideoSize(0), throwsStateError);
    expect(() => validateReelVideoBytes(Uint8List(12)), throwsStateError);
    expect(() => validateReelVideoBytes(Uint8List(16)), throwsStateError);
    expect(() => validateReelVideoSize(maxReelVideoBytes + 1), throwsStateError);
  });
}
