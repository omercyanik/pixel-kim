import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../data/character_sets.dart';
import '../services/pixelizer_service.dart';
import '../services/retro_audio.dart';
import '../state/app_settings.dart';
import '../state/custom_sets_store.dart';
import '../theme/retro_theme.dart';
import '../widgets/pixel_avatar.dart';
import '../widgets/retro_widgets.dart';

/// Custom Set Creator ("Kendi Setini Yap") with automatic on-device 32x32 pixel-art filter.
class CustomSetCreatorScreen extends StatefulWidget {
  final CustomSetsStore store;
  final AppSettings settings;

  const CustomSetCreatorScreen({
    super.key,
    required this.store,
    required this.settings,
  });

  @override
  State<CustomSetCreatorScreen> createState() => _CustomSetCreatorScreenState();
}

class _CustomSetCreatorScreenState extends State<CustomSetCreatorScreen> {
  final _titleController = TextEditingController(text: 'BİZİM EKİP');
  final _picker = ImagePicker();
  final List<CustomCharacterDraft> _drafts = [];

  bool _pixelFilterEnabled = true;
  bool _processing = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    if (_drafts.length >= 24) return;
    setState(() => _processing = true);
    try {
      final picked = await _picker.pickMultiImage();
      if (picked.isEmpty) return;

      final remaining = 24 - _drafts.length;
      for (final file in picked.take(remaining)) {
        final rawBytes = await file.readAsBytes();
        final processed = PixelizerService.processPhoto(
          rawBytes,
          pixelFilterEnabled: _pixelFilterEnabled,
          gridSize: 32,
        );
        if (processed != null) {
          final idx = _drafts.length + 1;
          _drafts.add(
            CustomCharacterDraft(
              id: 'c_${DateTime.now().microsecondsSinceEpoch}_$idx',
              name: 'KİŞİ $idx',
              imageBytes: processed,
            ),
          );
        }
      }
      RetroAudio.playSelect();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: RetroColors.charcoal,
            content: Text(
              'GALERİ AÇILAMADI. İZİNLERİ KONTROL ET.',
              style: TextStyle(
                fontFamily: 'Courier',
                fontWeight: FontWeight.w900,
                color: RetroColors.mustard,
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _autoFillRemainingTo24() {
    final pool = [
      for (final set in CharacterSetsData.allSets) ...set.characters,
    ]..shuffle(Random());

    int cursor = 0;
    while (_drafts.length < 24 && cursor < pool.length) {
      final sample = pool[cursor++];
      _drafts.add(
        CustomCharacterDraft(
          id: 'c_auto_${DateTime.now().microsecondsSinceEpoch}_${_drafts.length}',
          name: sample.name,
          fallbackTraits: sample.traits,
        ),
      );
    }
    RetroAudio.playSelect();
    setState(() {});
  }

  Future<void> _renameDraft(int index) async {
    final current = _drafts[index];
    final controller = TextEditingController(text: current.name);
    final newName = await showDialog<String>(
      context: context,
      barrierColor: const Color(0xAA1F2421),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        child: Container(
          decoration: RetroTheme.pixelBox(
            color: RetroColors.creamLight,
            shadowOffset: 3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  color: RetroColors.mustard,
                  border: Border(
                    bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                  ),
                ),
                child: const Text(
                  'KARAKTER İSMİ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontFamilyFallback: ['Consolas', 'monospace'],
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: RetroColors.charcoal,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: controller,
                      autofocus: true,
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: RetroButton(
                            label: 'KAYDET',
                            backgroundColor: RetroColors.mustard,
                            onPressed: () =>
                                Navigator.of(ctx).pop(controller.text),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: RetroButton(
                            label: 'SİL',
                            backgroundColor: RetroColors.terracotta,
                            textColor: RetroColors.onAccent,
                            onPressed: () => Navigator.of(ctx).pop('__DELETE__'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    controller.dispose();

    if (newName == null || !mounted) return;
    setState(() {
      if (newName == '__DELETE__') {
        _drafts.removeAt(index);
      } else {
        _drafts[index] = CustomCharacterDraft(
          id: current.id,
          name: newName.trim().isEmpty ? current.name : newName.trim().toUpperCase(),
          imageBytes: current.imageBytes,
          fallbackTraits: current.fallbackTraits,
        );
      }
    });
  }

  Future<void> _saveSet() async {
    if (_drafts.length < 24) {
      _autoFillRemainingTo24();
    }
    final created = await widget.store.saveNewSet(
      title: _titleController.text,
      characters: List.of(_drafts),
    );
    RetroAudio.playWin();
    if (!mounted) return;
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 640 ? 6 : 4;

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const RetroHandheldBar(rightText: '32x32 PİKSEL FİLTRE'),
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: RetroColors.mustard,
                border: Border(
                  bottom: BorderSide(color: RetroColors.charcoal, width: 2),
                ),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: RetroTheme.pixelBox(
                        color: RetroColors.creamLight,
                        shadowOffset: 0,
                      ),
                      child: const Icon(
                        Icons.arrow_back,
                        size: 16,
                        color: RetroColors.charcoal,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'KENDİ SETİNİ YAP',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                  ),
                  Text(
                    '${_drafts.length}/24',
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.charcoal,
                    ),
                  ),
                ],
              ),
            ),
            // Set Name + Auto 32x32 Pixel Filter Toggle
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'SET ADI (ÖRN: BİZİM SINIF)',
                    ),
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontFamilyFallback: ['Consolas', 'monospace'],
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: RetroColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: RetroTheme.pixelBox(
                      color: RetroColors.creamLight,
                      shadowOffset: 2,
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'OTOMATİK 32×32 PİKSEL FİLTRESİ',
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontFamilyFallback: ['Consolas', 'monospace'],
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: RetroColors.charcoal,
                                ),
                              ),
                              Text(
                                'Normal fotoğrafları anında retro pixel-art yapar',
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontFamilyFallback: ['Consolas', 'monospace'],
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: RetroColors.charcoalMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        RetroToggle(
                          value: _pixelFilterEnabled,
                          onChanged: (v) =>
                              setState(() => _pixelFilterEnabled = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: RetroButton(
                          label: _processing
                              ? 'PİKSELLENİYOR...'
                              : 'GALERİDEN EKLE',
                          icon: Icons.add_photo_alternate,
                          backgroundColor: RetroColors.mustard,
                          fontSize: 11,
                          enableHaptics: widget.settings.hapticFeedback,
                          onPressed: _processing ? null : _pickPhotos,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RetroButton(
                          label: '24\'E TAMAMLA',
                          icon: Icons.auto_fix_high,
                          backgroundColor: RetroColors.creamLight,
                          fontSize: 11,
                          enableHaptics: widget.settings.hapticFeedback,
                          onPressed: _drafts.length >= 24
                              ? null
                              : _autoFillRemainingTo24,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Character Grid
            Expanded(
              child: _drafts.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: RetroTheme.pixelBox(
                            color: RetroColors.creamLight,
                            shadowOffset: 2,
                          ),
                          child: const Text(
                            'GALERİDEN ARKADAŞLARININ FOTOĞRAFLARINI EKLE!\n'
                            'FOTOĞRAFLAR OTOMATİK 32×32 PİKSEL ART\'A DÖNÜŞÜR.\n\n'
                            'EKLEDİĞİN KARTLARA DOKUNARAK İSİM VEREBİLİRSİN.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Courier',
                              fontFamilyFallback: ['Consolas', 'monospace'],
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: RetroColors.charcoal,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      itemCount: _drafts.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: 0.82,
                      ),
                      itemBuilder: (context, index) {
                        final char = _drafts[index].toCharacter();
                        return GestureDetector(
                          onTap: () => _renameDraft(index),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: RetroTheme.pixelBox(
                              color: RetroColors.creamLight,
                              shadowOffset: 2,
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: RetroColors.charcoal,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: PixelAvatar(
                                      character: char,
                                      size: 64,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  char.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Courier',
                                    fontFamilyFallback: [
                                      'Consolas',
                                      'monospace'
                                    ],
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: RetroColors.charcoal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            // Save Button
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: RetroColors.creamDark,
                border: Border(
                  top: BorderSide(color: RetroColors.charcoal, width: 2),
                ),
              ),
              child: RetroButton(
                label: _drafts.length < 24
                    ? '24\'E TAMAMLA VE KAYDET'
                    : 'ÖZEL SETİ KAYDET ✓',
                icon: Icons.save,
                backgroundColor: RetroColors.terracotta,
                textColor: RetroColors.onAccent,
                expand: true,
                fontSize: 13,
                enableHaptics: widget.settings.hapticFeedback,
                onPressed: _drafts.isEmpty ? null : _saveSet,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
