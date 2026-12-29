import 'package:material_ui/material_ui.dart';
import 'screens/splash_screen.dart';
import 'services/retro_audio.dart';
import 'services/supabase_config.dart';
import 'state/app_settings.dart';
import 'state/custom_sets_store.dart';
import 'state/player_stats_store.dart';
import 'theme/retro_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initializeIfConfigured();

  final settings = AppSettings();
  await settings.load();
  RetroAudio.enabled = settings.soundEffects;

  final customSets = CustomSetsStore();
  await customSets.load();

  final stats = PlayerStatsStore();
  await stats.load();

  runApp(
    PikselKimApp(
      settings: settings,
      customSets: customSets,
      stats: stats,
    ),
  );
}

class PikselKimApp extends StatefulWidget {
  final AppSettings settings;
  final CustomSetsStore customSets;
  final PlayerStatsStore stats;

  const PikselKimApp({
    super.key,
    required this.settings,
    required this.customSets,
    required this.stats,
  });

  @override
  State<PikselKimApp> createState() => _PikselKimAppState();
}

class _PikselKimAppState extends State<PikselKimApp> {
  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_syncAudio);
  }

  void _syncAudio() {
    RetroAudio.enabled = widget.settings.soundEffects;
  }

  @override
  void dispose() {
    widget.settings.removeListener(_syncAudio);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Piksel Kim?',
      debugShowCheckedModeBanner: false,
      theme: RetroTheme.build(),
      home: SplashScreen(
        settings: widget.settings,
        customSets: widget.customSets,
        stats: widget.stats,
      ),
    );
  }
}
