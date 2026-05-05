import 'package:flutter/foundation.dart' show kDebugMode;

/// Base URL of the vietcalorie-api backend.
///
/// - **Debug builds** (the `VietCalorie Dev` app on this phone) → `localhost:8000`
///   via `adb reverse tcp:8000 tcp:8000`. Talks directly to the dev's Mac
///   uvicorn so backend changes show up instantly.
/// - **Release builds** (the Firebase-distributed APK friends install) → EC2.
///
/// Override at build time when needed:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000     (emulator)
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.42:8000 (LAN)
const _override = String.fromEnvironment('API_BASE_URL');
const _releaseBaseUrl =
    'http://ec2-3-25-176-36.ap-southeast-2.compute.amazonaws.com:8000';
const _devBaseUrl = 'http://localhost:8000';

String get apiBaseUrl {
  if (_override.isNotEmpty) return _override;
  return kDebugMode ? _devBaseUrl : _releaseBaseUrl;
}

const supabaseUrl = 'https://uphpkgzkwqsivlreodfm.supabase.co';
const supabaseAnonKey = 'sb_publishable_4jsFY15R7sEMb2zQfjzHhQ_NuDAACHd';
const oauthRedirectUrl = 'com.vietcalorie.app://login-callback';
