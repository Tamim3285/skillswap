/// Supabase connection settings.
///
/// The publishable key is meant to ship inside the app: what it can do is
/// limited by the row-level security policies in `supabase/schema.sql`.
/// Both values can be overridden at build time, e.g.
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...
class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://nzudfkphasjofamdzlkf.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_KEY',
    defaultValue: 'sb_publishable_by4-c3T-E1HZC9TIRojTTg_wRbLz5ng',
  );
}
