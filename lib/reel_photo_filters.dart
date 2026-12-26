import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;

// Keep the existing Firestore photo payload cap: 165000 bytes == 220000 base64 chars.
const int vipPhotoMaxBytes = 165000;

enum VipPhotoPreset {
  original('الأصل', 1, 1, 0, 0, 0),
  golden('ذهبي VIP', 1.18, 1.08, 12, 5, -14),
  warm('دافئ', 1.05, 1.03, 13, 4, -12),
  cool('بارد', 1.03, 1.05, -9, 2, 12),
  vivid('ألوان حيوية', 1.42, 1.12, 2, 2, 2),
  mono('أبيض وأسود', 0, 1.15, 0, 0, 0),
  vintage('كلاسيكي', .73, .91, 15, 6, -8),
  rose('وردي', .95, 1.00, 12, -2, 7),
  soft('ناعم', .91, .85, 10, 10, 10),
  dramatic('سينمائي', .82, 1.26, -5, 1, 6);
  const VipPhotoPreset(this.label, this.saturation, this.contrast, this.red, this.green, this.blue);
  final String label;
  final double saturation, contrast, red, green, blue;
}

enum VipPhotoCrop {
  original('أصلي', null),
  square('1:1', 1),
  portrait('4:5', 4 / 5),
  story('9:16', 9 / 16),
  landscape('16:9', 16 / 9);
  const VipPhotoCrop(this.label, this.ratio);
  final String label;
  final double? ratio;
}

class VipPhotoEdits {
  const VipPhotoEdits({
    this.preset = VipPhotoPreset.original, this.strength = 1,
    this.brightness = 0, this.contrast = 0, this.saturation = 0,
    this.crop = VipPhotoCrop.original, this.turns = 0, this.flipped = false,
  });
  final VipPhotoPreset preset;
  final double strength, brightness, contrast, saturation;
  final VipPhotoCrop crop;
  final int turns;
  final bool flipped;
  VipPhotoEdits copyWith({
    VipPhotoPreset? preset, double? strength, double? brightness, double? contrast,
    double? saturation, VipPhotoCrop? crop, int? turns, bool? flipped,
  }) => VipPhotoEdits(
    preset: preset ?? this.preset, strength: strength ?? this.strength,
    brightness: brightness ?? this.brightness, contrast: contrast ?? this.contrast,
    saturation: saturation ?? this.saturation, crop: crop ?? this.crop,
    turns: turns ?? this.turns, flipped: flipped ?? this.flipped,
  );
}

double _bound(double value, double lo, double hi) => value.clamp(lo, hi).toDouble();

// Identical 4x5 RGB matrix for the instant Flutter preview and JPEG export.
List<double> vipPhotoMatrix(VipPhotoEdits edits) {
  final t = _bound(edits.strength, 0, 1);
  final p = edits.preset;
  final s = _bound((1 + (p.saturation - 1) * t) *
      (1 + _bound(edits.saturation, -1, 1)), 0, 3);
  final c = _bound((1 + (p.contrast - 1) * t) *
      (1 + _bound(edits.contrast, -1, 1) * .45), .3, 2);
  final lift = _bound(edits.brightness, -1, 1) * 55 + (1 - c) * 127.5;
  final rw = .2126 * (1 - s), gw = .7152 * (1 - s), bw = .0722 * (1 - s);
  return [
    (rw+s)*c, gw*c, bw*c, 0, lift + p.red*t,
    rw*c, (gw+s)*c, bw*c, 0, lift + p.green*t,
    rw*c, gw*c, (bw+s)*c, 0, lift + p.blue*t,
    0, 0, 0, 1, 0,
  ];
}

img.Image _fit(img.Image source, int maxSide) {
  if (math.max(source.width, source.height) <= maxSide) return source;
  return img.copyResize(source,
    width: source.width >= source.height ? maxSide : null,
    height: source.width < source.height ? maxSide : null,
    interpolation: img.Interpolation.average);
}

// Bake orientation and remove metadata before retaining the bounded editing source.
img.Image prepareVipPhoto(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > 8 * 1024 * 1024) {
    throw StateError('اختر صورة أصغر.');
  }
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw StateError('اختر صورة صالحة.');
  if (decoded.width < 1 || decoded.height < 1 || decoded.width * decoded.height > 16000000) {
    throw StateError('أبعاد الصورة كبيرة جداً.');
  }
  final oriented = _fit(img.bakeOrientation(decoded), 720);
  final clean = img.Image(width: oriented.width, height: oriented.height, numChannels: 3);
  img.compositeImage(clean, oriented);
  return clean;
}

img.Image vipPhotoGeometry(img.Image source, VipPhotoEdits edits) {
  var out = edits.turns % 4 == 0 ? source :
    img.copyRotate(source, angle: (edits.turns % 4) * 90);
  if (edits.flipped) out = img.copyFlip(out, direction: img.FlipDirection.horizontal);
  final ratio = edits.crop.ratio;
  if (ratio != null) {
    final w = math.min(out.width, math.max(1, (out.height * ratio).round()));
    final h = math.min(out.height, math.max(1, (out.width / ratio).round()));
    if (w != out.width || h != out.height) {
      out = img.copyCrop(out, x: (out.width-w) ~/ 2, y: (out.height-h) ~/ 2, width: w, height: h);
    }
  }
  return out;
}

int _channel(double n) => n.round().clamp(0, 255).toInt();

img.Image renderVipPhoto(img.Image source, VipPhotoEdits edits) {
  final geom = vipPhotoGeometry(source, edits);
  final matrix = vipPhotoMatrix(edits);
  // Always create a new RGB image: never mutate the editing source or carry EXIF.
  final out = img.Image(width: geom.width, height: geom.height, numChannels: 3);
  for (var y = 0; y < geom.height; y++) {
    for (var x = 0; x < geom.width; x++) {
      final p = geom.getPixel(x,y);
      final r = p.r.toDouble(), g = p.g.toDouble(), b = p.b.toDouble();
      out.setPixelRgb(x,y,
        _channel(matrix[0]*r + matrix[1]*g + matrix[2]*b + matrix[4]),
        _channel(matrix[5]*r + matrix[6]*g + matrix[7]*b + matrix[9]),
        _channel(matrix[10]*r + matrix[11]*g + matrix[12]*b + matrix[14]));
    }
  }
  return out;
}

Uint8List encodeVipPhoto(img.Image source, VipPhotoEdits edits) {
  final rendered = renderVipPhoto(source, edits);
  for (final side in [720, 600, 480, 360]) {
    final scaled = _fit(rendered, side);
    for (final quality in [82, 72, 60]) {
      final bytes = img.encodeJpg(scaled, quality: quality);
      if (bytes.length <= vipPhotoMaxBytes) return Uint8List.fromList(bytes);
    }
  }
  throw StateError('الصورة كبيرة بعد الضغط. اختر صورة أصغر.');
}
