/// Switches for the parts that need a server or a store account. Everything is off by default:
/// the app then runs entirely on the phone and hides the league, sign-in and purchases.
///
/// Turn on at build time, for example:
/// flutter build ipa --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=sb_publishable_...
/// Only public keys belong here; row level security on the server protects the data.
abstract final class Config {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
  static const revenueCatIos = String.fromEnvironment('RC_IOS_KEY');
  static const revenueCatAndroid = String.fromEnvironment('RC_ANDROID_KEY');
}
