import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://your-project.supabase.co',
  );
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'your-anon-key',
  );

  static String get key => publishableKey.trim().isNotEmpty ? publishableKey.trim() : anonKey.trim();

  static bool get isConfigured =>
      url.startsWith('https://') &&
      url != 'https://your-project.supabase.co' &&
      key.isNotEmpty &&
      key != 'your-anon-key';
}

class SupabaseService {
  static SupabaseClient? _client;
  static bool _initialized = false;
  static bool useMock = true;

  static Future<void> init() async {
    if (_initialized) return;
    try {
      if (SupabaseConfig.isConfigured) {
        await Supabase.initialize(
          url: SupabaseConfig.url,
          publishableKey: SupabaseConfig.key,
        );
        _client = Supabase.instance.client;
        useMock = false;
        debugPrint('Supabase initialized successfully');
      } else {
        debugPrint('Supabase not configured — using local demo mode');
        useMock = true;
      }
    } catch (error) {
      debugPrint('Supabase init error: $error — falling back to local demo mode');
      useMock = true;
    }
    _initialized = true;
  }

  static SupabaseClient? get client => _client;
  static bool get isReady => _initialized && !useMock && _client != null;
}
