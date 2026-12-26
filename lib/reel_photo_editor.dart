import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'reel_photo_filters.dart';

class VipPhotoEditResult {
  const VipPhotoEditResult(this.bytes, this.edits);
  final Uint8List bytes;
  final VipPhotoEdits edits;
}

class VipPhotoEditor extends StatefulWidget {
  const VipPhotoEditor({super.key, required this.source, this.initial = const VipPhotoEdits()});
  final img.Image source;
  final VipPhotoEdits initial;
  @override State<VipPhotoEditor> createState() => _VipPhotoEditorState();
}

class _VipPhotoEditorState extends State<VipPhotoEditor> {
  static const _gold = Color(0xffe5c477);
  static const _surface = Color(0xff250e17);
  late VipPhotoEdits edits;
  late Uint8List geometry;
  late Uint8List original;
  late Uint8List thumb;
  int tab = 0;
  bool compare = false, saving = false;
  String error = '';

  @override void initState() {
    super.initState();
    edits = widget.initial;
    original = Uint8List.fromList(img.encodeJpg(widget.source, quality: 86));
    final source = widget.source;
    final miniature = math.max(source.width,source.height) <= 112 ? source : img.copyResize(source,
      width:source.width >= source.height ? 112 : null,
      height:source.width < source.height ? 112 : null);
    thumb = Uint8List.fromList(img.encodeJpg(miniature, quality: 75));
    _refreshGeometry();
  }

  void _refreshGeometry() {
    geometry = Uint8List.fromList(img.encodeJpg(vipPhotoGeometry(widget.source, edits), quality: 86));
  }

  void _change(VipPhotoEdits next, {bool dimensions = false}) {
    if (saving) return;
    setState(() {
      edits = next; compare = false; error = '';
      if (dimensions) _refreshGeometry();
    });
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() { saving = true; error = ''; });
    // Allow the progress state to paint before the bounded local JPEG export.
    await Future<void>.delayed(const Duration(milliseconds: 30));
    if (!mounted) return;
    try {
      final bytes = encodeVipPhoto(widget.source, edits);
      if (mounted) Navigator.of(context).pop(VipPhotoEditResult(bytes, edits));
    } catch (_) {
      if (mounted) setState(() { saving = false; error = 'تعذر حفظ الصورة. حاول مجدداً.'; });
    }
  }

  Widget _choice(String label, bool selected, VoidCallback callback) => ChoiceChip(
    label: Text(label), selected: selected, onSelected: saving ? null : (_) => callback(),
    selectedColor: _gold, labelStyle: TextStyle(color: selected ? Colors.black : _gold),
    backgroundColor: _surface, side: BorderSide(color: _gold.withValues(alpha: .5)),
  );

  Widget _slider(String label, double value, ValueChanged<double> change, {double min = -1, double max = 1}) =>
    Row(children: [
      SizedBox(width: 80, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      Expanded(child: Slider(value: value, min: min, max: max, onChanged: saving ? null : change,
        activeColor: _gold, inactiveColor: _gold.withValues(alpha: .18))),
      SizedBox(width: 42, child: Text('${(value*100).round()}%', textAlign: TextAlign.center)),
    ]);

  Widget _filters() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    SizedBox(height: 102, child: ListView.separated(scrollDirection: Axis.horizontal,
      itemCount: VipPhotoPreset.values.length, separatorBuilder: (_,__) => const SizedBox(width: 8),
      itemBuilder: (context,index) {
        final preset = VipPhotoPreset.values[index];
        final selected = edits.preset == preset;
        return Semantics(button: true, selected: selected, label: preset.label, child: InkWell(
          key: ValueKey('photo-filter-${preset.name}'),
          borderRadius: BorderRadius.circular(10),
          onTap: saving ? null : () => _change(edits.copyWith(preset: preset)),
          child: Container(width: 80, padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? _gold : Colors.white24, width: selected ? 2 : 1)),
            child: Column(children: [
              Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(7),
                child: ColorFiltered(colorFilter: ColorFilter.matrix(vipPhotoMatrix(VipPhotoEdits(preset: preset))),
                  child: Image.memory(thumb, width: double.infinity, fit: BoxFit.cover, gaplessPlayback: true)))),
              const SizedBox(height: 4),
              Text(preset.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: selected ? _gold : Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ),
        ));
      })),
    if (edits.preset != VipPhotoPreset.original)
      _slider('قوة الفلتر', edits.strength, (v) => _change(edits.copyWith(strength:v)), min:0, max:1),
  ]);

  Widget _adjustments() => Column(children: [
    _slider('الإضاءة', edits.brightness, (v) => _change(edits.copyWith(brightness:v))),
    _slider('التباين', edits.contrast, (v) => _change(edits.copyWith(contrast:v))),
    _slider('الألوان', edits.saturation, (v) => _change(edits.copyWith(saturation:v))),
  ]);

  Widget _crop() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
      for (final c in VipPhotoCrop.values)
        _choice(c.label, edits.crop == c, () => _change(edits.copyWith(crop:c), dimensions:true)),
    ]),
    const SizedBox(height: 8),
    Row(children: [
      Expanded(child: OutlinedButton.icon(onPressed: saving ? null : () =>
        _change(edits.copyWith(turns:(edits.turns+1)%4), dimensions:true),
        icon: const Icon(Icons.rotate_right), label: const Text('تدوير'))),
      const SizedBox(width: 8),
      Expanded(child: OutlinedButton.icon(onPressed: saving ? null : () =>
        _change(edits.copyWith(flipped:!edits.flipped), dimensions:true),
        icon: const Icon(Icons.flip), label: const Text('عكس'))),
    ]),
  ]);

  @override Widget build(BuildContext context) {
    final height = math.min(360.0, math.max(180.0, MediaQuery.sizeOf(context).height * .39));
    return PopScope(canPop: !saving, child: Scaffold(
      backgroundColor: const Color(0xff11080d),
      appBar: AppBar(title: const Text('فلاتر الصور'), actions: [
        TextButton(onPressed: saving ? null : _save,
          child: Text(saving ? 'جارٍ الحفظ…' : 'حفظ', style: const TextStyle(color:_gold, fontWeight:FontWeight.bold))),
      ]),
      body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 650),
        child: ListView(padding: const EdgeInsets.all(14), children: [
          Container(height: height, decoration: BoxDecoration(color: Colors.black,
            borderRadius: BorderRadius.circular(12), border: Border.all(color: _gold.withValues(alpha: .4))),
            clipBehavior: Clip.antiAlias,
            child: Stack(alignment: Alignment.center, children: [
              Positioned.fill(child: ColorFiltered(
                colorFilter: ColorFilter.matrix(vipPhotoMatrix(compare ? const VipPhotoEdits() : edits)),
                child: Image.memory(compare ? original : geometry, fit: BoxFit.contain, gaplessPlayback: true))),
              if (compare) const Positioned(top: 10, left: 10, child: Chip(label: Text('الأصل'))),
            ])),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton.icon(onPressed: saving ? null : () => setState(() => compare = !compare),
              icon: Icon(compare ? Icons.auto_fix_high : Icons.compare), label: Text(compare ? 'عرض التعديل' : 'معاينة الأصل')),
            TextButton.icon(onPressed: saving ? null : () => _change(const VipPhotoEdits(), dimensions:true),
              icon: const Icon(Icons.restart_alt), label: const Text('إعادة ضبط')),
          ]),
          Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 4, children: [
            _choice('الفلاتر', tab == 0, () => setState(() => tab=0)),
            _choice('تعديل', tab == 1, () => setState(() => tab=1)),
            _choice('قصّ وتدوير', tab == 2, () => setState(() => tab=2)),
          ]),
          const SizedBox(height: 12),
          if (tab == 0) _filters() else if (tab == 1) _adjustments() else _crop(),
          const SizedBox(height: 12),
          if (saving) const LinearProgressIndicator(),
          if (error.isNotEmpty) Text(error, textAlign: TextAlign.center, style: const TextStyle(color:Colors.redAccent)),
          FilledButton.icon(onPressed: saving ? null : _save, icon: const Icon(Icons.check), label: const Text('تطبيق وحفظ الصورة')),
        ])))),
    ));
  }
}
