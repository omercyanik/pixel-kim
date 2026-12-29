import 'package:material_ui/material_ui.dart';
import '../models/character.dart';
import '../services/online_room_service.dart';
import '../services/supabase_config.dart';
import '../state/app_settings.dart';
import '../theme/retro_theme.dart';
import '../widgets/pixel_art_illustrations.dart';
import '../widgets/retro_widgets.dart';
import 'online_game_screen.dart';

/// 2-Phone Online Lobby: Create a 4-digit room or join an existing room via Supabase Realtime.
class OnlineLobbyScreen extends StatefulWidget {
  final CharacterSet characterSet;
  final AppSettings settings;

  const OnlineLobbyScreen({
    super.key,
    required this.characterSet,
    required this.settings,
  });

  @override
  State<OnlineLobbyScreen> createState() => _OnlineLobbyScreenState();
}

class _OnlineLobbyScreenState extends State<OnlineLobbyScreen> {
  final _service = OnlineRoomService();
  final _nameController = TextEditingController(text: 'OYUNCU');
  final _codeController = TextEditingController();

  bool _isCreateTab = true;
  int _bestOf = 3;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final room = await _service.createRoom(
        setId: widget.characterSet.id,
        bestOf: _bestOf,
        player1Name: _nameController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OnlineGameScreen(
            initialRoom: room,
            localPlayerNum: 1,
            settings: widget.settings,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _joinRoom() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final room = await _service.joinRoom(
        roomCode: _codeController.text,
        player2Name: _nameController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OnlineGameScreen(
            initialRoom: room,
            localPlayerNum: 2,
            settings: widget.settings,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configured = SupabaseConfig.isConfigured;

    return Scaffold(
      backgroundColor: RetroColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const RetroHandheldBar(rightText: '2 TELEFON • ONLİNE'),
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: RetroColors.creamDark,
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
                      '2 TELEFON • ODA KODU',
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
                  const SizedBox(width: 28),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    // Create / Join Tabs
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _isCreateTab = true;
                              _error = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              decoration: RetroTheme.pixelBox(
                                color: _isCreateTab
                                    ? RetroColors.mustard
                                    : RetroColors.creamLight,
                                shadowOffset: _isCreateTab ? 0 : 2,
                              ),
                              child: const Text(
                                'ODA KUR',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontFamilyFallback: ['Consolas', 'monospace'],
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: RetroColors.charcoal,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _isCreateTab = false;
                              _error = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              decoration: RetroTheme.pixelBox(
                                color: !_isCreateTab
                                    ? RetroColors.mustard
                                    : RetroColors.creamLight,
                                shadowOffset: !_isCreateTab ? 0 : 2,
                              ),
                              child: const Text(
                                'ODAYA KATIL',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontFamilyFallback: ['Consolas', 'monospace'],
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: RetroColors.charcoal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (!configured)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: RetroTheme.pixelBox(
                          color: RetroColors.creamLight,
                          borderColor: RetroColors.terracotta,
                          shadowOffset: 2,
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SUPABASE BAĞLANTISI BEKLENİYOR',
                              style: TextStyle(
                                fontFamily: 'Courier',
                                fontFamilyFallback: ['Consolas', 'monospace'],
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: RetroColors.terracotta,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              '1. supabase/schema.sql dosyasını Supabase SQL Editor\'de çalıştır.\n'
                              '2. Uygulamayı şu parametrelerle başlat:\n'
                              '--dart-define=SUPABASE_URL=... '
                              '--dart-define=SUPABASE_ANON_KEY=...',
                              style: TextStyle(
                                fontFamily: 'Courier',
                                fontFamilyFallback: ['Consolas', 'monospace'],
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: RetroColors.charcoal,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const PixelPassPlayIllustration(width: 140, height: 84),
                    const SizedBox(height: 16),
                    // Name input
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _isCreateTab ? 'SENİN ADIN (OYUNCU 1)' : 'SENİN ADIN (OYUNCU 2)',
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: RetroColors.charcoal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontFamilyFallback: ['Consolas', 'monospace'],
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: RetroColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_isCreateTab) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: RetroTheme.pixelBox(
                          color: RetroColors.creamLight,
                          shadowOffset: 2,
                        ),
                        child: Column(
                          children: [
                            Text(
                              'SEÇİLİ SET: ${widget.characterSet.title}',
                              style: const TextStyle(
                                fontFamily: 'Courier',
                                fontFamilyFallback: ['Consolas', 'monospace'],
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: RetroColors.charcoal,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [1, 3, 5].map((r) {
                                final sel = _bestOf == r;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: GestureDetector(
                                    onTap: () => setState(() => _bestOf = r),
                                    child: Container(
                                      width: 60,
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      decoration: RetroTheme.pixelBox(
                                        color: sel
                                            ? RetroColors.mustard
                                            : RetroColors.cream,
                                        shadowOffset: sel ? 0 : 2,
                                      ),
                                      child: Text(
                                        '$r TUR',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontFamily: 'Courier',
                                          fontFamilyFallback: [
                                            'Consolas',
                                            'monospace'
                                          ],
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: RetroColors.charcoal,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '4 HANELİ ODA KODU',
                          style: TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: RetroColors.charcoal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          hintText: 'ÖRN: 4821',
                          counterText: '',
                        ),
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          fontFamilyFallback: ['Consolas', 'monospace'],
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6,
                          color: RetroColors.charcoal,
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: RetroTheme.pixelBox(
                          color: RetroColors.terracotta,
                          shadowOffset: 0,
                        ),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontFamilyFallback: ['Consolas', 'monospace'],
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: RetroColors.onAccent,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    RetroButton(
                      label: _loading
                          ? 'BAĞLANILIYOR...'
                          : (_isCreateTab ? 'ODA KUR (4 HANELİ KOD)' : 'ODAYA KATIL'),
                      icon: _isCreateTab ? Icons.add_box : Icons.login,
                      backgroundColor: RetroColors.terracotta,
                      textColor: RetroColors.onAccent,
                      expand: true,
                      fontSize: 14,
                      enableHaptics: widget.settings.hapticFeedback,
                      onPressed: (!configured || _loading)
                          ? null
                          : (_isCreateTab ? _createRoom : _joinRoom),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
