import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Singleton wrapper for Supabase client initialization
class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  late final SupabaseClient client;

  Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
    );
    client = Supabase.instance.client;
  }

  /// Get current authenticated user
  User? get currentUser => client.auth.currentUser;

  /// Check if user is authenticated
  bool get isAuthenticated => client.auth.currentUser != null;

  /// Get current session
  Session? get currentSession => client.auth.currentSession;

  /// Auth state changes stream
  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  /// Sign out
  Future<void> signOut() async {
    await client.auth.signOut();
  }
}

/// Extension for easy access to Supabase client
extension SupabaseClientX on SupabaseService {
  SupabaseClient get db => client;

  GoTrueClient get auth => client.auth;

  SupabaseStorageClient get storage => client.storage;

  RealtimeClient get realtime => client.realtime;
}