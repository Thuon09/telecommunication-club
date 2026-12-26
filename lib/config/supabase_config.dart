/// Supabase configuration for Telecom Club
///
/// Replace these values with your actual Supabase project credentials
/// Get them from: https://supabase.com/dashboard/project/_/settings/api
/// For local development, create a .env file or use --dart-define flags
abstract final class SupabaseConfig {
  // Replace with your Supabase project URL (e.g., https://xyz.supabase.co)
  // In production, this is injected from GitHub Secret: SUPABASE_URL
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://your-project.supabase.co',
  );

  // Replace with your Supabase anon/public key
  // In production, this is injected from GitHub Secret: SUPABASE_ANON_KEY
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'your-anon-key',
  );

  // Storage bucket names
  static const String avatarsBucket = 'avatars';
  static const String resourcesBucket = 'resources';
  static const String articleCoversBucket = 'article-covers';
  static const String articleAttachmentsBucket = 'article-attachments';
}