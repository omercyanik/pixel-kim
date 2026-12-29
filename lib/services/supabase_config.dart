import 'package:supabase_flutter/supabase_flutter.dart';

/// Holds Supabase connection configuration.
/// Pass credentials at run/build time:
///   flutter run -d chrome \
///     --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  static Future<void> initializeIfConfigured() async {
    if (!isConfigured || _initialized) return;
    await Supabase.initialize(url: url, publishableKey: anonKey);
    _initialized = true;
  }
}
