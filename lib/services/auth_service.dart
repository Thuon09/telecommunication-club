import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import 'supabase_service.dart';

/// Authentication service using Supabase Auth
class AuthService extends ChangeNotifier {
  AuthService._();

  static final AuthService instance = AuthService._();

  UserProfile? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  UserProfile? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isEngineer => _currentUser?.isEngineer ?? false;

  /// Initialize auth state listener
  void initialize() {
    // Set initial user if already logged in
    final session = SupabaseService.instance.currentSession;
    if (session != null) {
      _loadUserProfile(session.user.id);
    }

    // Listen for auth state changes
    SupabaseService.instance.authStateChanges.listen((state) {
      if (state.event == AuthChangeEvent.signedIn && state.session != null) {
        _loadUserProfile(state.session!.user.id);
      } else if (state.event == AuthChangeEvent.passwordRecovery &&
          state.session != null) {
        // A recovery link only gives a session for setting a new password.
        _loadUserProfile(state.session!.user.id);
      } else if (state.event == AuthChangeEvent.signedOut) {
        _currentUser = null;
        notifyListeners();
      } else if (state.event == AuthChangeEvent.tokenRefreshed &&
          state.session != null) {
        _loadUserProfile(state.session!.user.id);
      }
    });
  }

  /// Columns on `profiles` that the public API is allowed to read. `email` is
  /// intentionally excluded by migration 010 and sourced from the Supabase Auth
  /// session for the signed-in user.
  static const _profileColumns =
      'id, username, full_name, avatar_url, bio, role, academic_year, '
      'professional_status, created_at, updated_at';

  /// Load user profile from database
  Future<void> _loadUserProfile(String userId) async {
    try {
      final response = await SupabaseService.instance.db
          .from('profiles')
          .select(_profileColumns)
          .eq('id', userId)
          .single();

      final profileJson = Map<String, dynamic>.from(response as Map);
      profileJson['email'] =
          SupabaseService.instance.currentUser?.email ?? '';

      _currentUser = UserProfile.fromJson(profileJson);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user profile: $e');
      _currentUser = null;
      notifyListeners();
    }
  }

  /// Get user profile for a specific user (can be used when current user is different)
  Future<UserProfile?> getUserProfile(String userId) async {
    try {
      final response = await SupabaseService.instance.db
          .from('profiles')
          .select(_profileColumns)
          .eq('id', userId)
          .single();

      final profileJson = Map<String, dynamic>.from(response as Map);
      final currentUser = SupabaseService.instance.currentUser;
      profileJson['email'] = currentUser != null && currentUser.id == userId
          ? currentUser.email ?? ''
          : '';

      return UserProfile.fromJson(profileJson);
    } catch (e) {
      debugPrint('Error getting user profile: $e');
      return null;
    }
  }

  /// Register new user
  Future<AuthResult> register({
    required String email,
    required String username,
    required String fullName,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // Sign up with Supabase Auth. If email confirmation is enabled in the
      // Supabase dashboard, redirect the confirmation link back to the base
      // URL of the running app (deployed GitHub Pages path or localhost), not
      // whatever Site URL happens to be configured.
      final authResponse = await SupabaseService.instance.auth.signUp(
        email: email,
        password: password,
        data: {'username': username, 'full_name': fullName},
        emailRedirectTo: kIsWeb ? '${_appBaseUrl()}/' : null,
      );

      if (authResponse.user == null) {
        return AuthResult(
          success: false,
          error: 'Registration failed. Please try again.',
        );
      }

      // Check if email confirmation is required
      if (authResponse.session == null) {
        return AuthResult(
          success: true,
          requiresEmailConfirmation: true,
          message: 'Please check your email to confirm your account.',
        );
      }

      // Profile is created automatically via database trigger
      // Wait a moment and load the profile
      await Future.delayed(const Duration(milliseconds: 500));
      await _loadUserProfile(authResponse.user!.id);

      return AuthResult(success: true);
    } on AuthException catch (e) {
      return AuthResult(success: false, error: _mapAuthError(e.message));
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'An unexpected error occurred. Please try again.',
      );
    } finally {
      _setLoading(false);
    }
  }

  /// Login user
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final authResponse = await SupabaseService.instance.auth
          .signInWithPassword(email: email, password: password);

      if (authResponse.user == null) {
        return AuthResult(success: false, error: 'Invalid email or password');
      }

      await _loadUserProfile(authResponse.user!.id);

      return AuthResult(success: true);
    } on AuthException catch (e) {
      return AuthResult(success: false, error: _mapAuthError(e.message));
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'An unexpected error occurred. Please try again.',
      );
    } finally {
      _setLoading(false);
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await SupabaseService.instance.signOut();
    _currentUser = null;
    notifyListeners();
  }

  /// Send a password-reset email whose link returns to /reset-password.
  Future<AuthResult> resetPassword(String email) async {
    _setLoading(true);
    _clearError();

    try {
      await SupabaseService.instance.auth.resetPasswordForEmail(
        email,
        redirectTo: '${_appBaseUrl()}/reset-password',
      );
      return AuthResult(
        success: true,
        message: 'Password reset email sent. Please check your inbox.',
      );
    } on AuthException catch (e) {
      return AuthResult(success: false, error: _mapAuthError(e.message));
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'Failed to send reset email. Please try again.',
      );
    } finally {
      _setLoading(false);
    }
  }

  /// Set a new password for the user in the current session. Used by the
  /// /reset-password screen after Supabase exchanges the recovery link.
  Future<AuthResult> updatePassword(String newPassword) async {
    _setLoading(true);
    _clearError();

    try {
      await SupabaseService.instance.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      return AuthResult(success: true, message: 'Password updated.');
    } on AuthException catch (e) {
      return AuthResult(success: false, error: _mapAuthError(e.message));
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'Could not update password. Please request a new link.',
      );
    } finally {
      _setLoading(false);
    }
  }

  /// Base URL of the running web app (supports the /telecommunication-club/
  /// base path on GitHub Pages as well as plain localhost URLs).
  String _appBaseUrl() {
    if (!kIsWeb) return '';
    final base = Uri.base;
    final segments = base.pathSegments.where((s) => s.isNotEmpty).toList();
    const routeNames = {
      'login',
      'signin',
      'register',
      'sign-up',
      'reset-password',
      'profile',
      'courses',
      'admin',
      'join',
      'about',
      'resources',
      'community',
      'articles',
      'learning',
      'edit-profile',
    };
    if (segments.isNotEmpty && routeNames.contains(segments.last)) {
      segments.removeLast();
    }
    if (segments.isEmpty) return base.origin;
    return '${base.origin}/${segments.join('/')}';
  }

  /// Update user profile
  Future<AuthResult> updateProfile({
    String? username,
    String? fullName,
    String? bio,
    int? academicYear,
    String? professionalStatus,
    XFile? avatarFile,
  }) async {
    if (_currentUser == null) {
      return AuthResult(success: false, error: 'Not authenticated');
    }

    _setLoading(true);
    _clearError();

    try {
      String? avatarUrl;

      // Upload avatar if provided. The storage policy for the "avatars" bucket
      // requires the object name to start with the user's id ("<uid>/<file>"),
      // so do NOT prefix it with the bucket name.
      if (avatarFile != null) {
        final rawExt = (avatarFile.name.contains('.')
                ? avatarFile.name.split('.').last
                : avatarFile.path.split('.').last)
            .toLowerCase();
        final ext = const ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(rawExt)
            ? rawExt
            : 'jpg';
        final contentType = switch (ext) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          'gif' => 'image/gif',
          _ => 'image/jpeg',
        };
        final fileName =
            '${_currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';
        final fileBytes = await avatarFile.readAsBytes();

        await SupabaseService.instance.client.storage
            .from('avatars')
            .uploadBinary(
              fileName,
              fileBytes,
              fileOptions: FileOptions(
                contentType: contentType,
                cacheControl: '3600',
              ),
            );

        avatarUrl = SupabaseService.instance.client.storage
            .from('avatars')
            .getPublicUrl(fileName);
      }

      final updates = <String, dynamic>{};
      if (username != null) updates['username'] = username;
      if (fullName != null) updates['full_name'] = fullName;
      if (bio != null) updates['bio'] = bio;
      if (academicYear != null) updates['academic_year'] = academicYear;
      if (professionalStatus != null)
        updates['professional_status'] = professionalStatus;
      if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

      await SupabaseService.instance.db
          .from('profiles')
          .update(updates)
          .eq('id', _currentUser!.id);

      // Reload profile
      await _loadUserProfile(_currentUser!.id);

      return AuthResult(success: true, message: 'Profile updated successfully');
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'Failed to update profile. Please try again.',
      );
    } finally {
      _setLoading(false);
    }
  }

  /// Update avatar
  Future<AuthResult> updateAvatar(String avatarUrl) async {
    if (_currentUser == null) {
      return AuthResult(success: false, error: 'Not authenticated');
    }

    try {
      await SupabaseService.instance.db
          .from('profiles')
          .update({'avatar_url': avatarUrl})
          .eq('id', _currentUser!.id);

      _currentUser = _currentUser!.copyWith(avatarUrl: avatarUrl);
      notifyListeners();

      return AuthResult(success: true);
    } catch (e) {
      return AuthResult(success: false, error: 'Failed to update avatar');
    }
  }

  /// Check if username is available
  Future<bool> isUsernameAvailable(String username) async {
    if (username.isEmpty) return false;

    try {
      final response = await SupabaseService.instance.db
          .from('profiles')
          .select('id')
          .eq('username', username)
          .maybeSingle();

      return response == null;
    } catch (e) {
      return false;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  String _mapAuthError(String message) {
    if (message.contains('User already registered') ||
        message.contains('already registered')) {
      return 'An account with this email already exists';
    }
    if (message.contains('Invalid login credentials') ||
        message.contains('Invalid email or password')) {
      return 'Invalid email or password';
    }
    if (message.contains('Email not confirmed')) {
      return 'Please confirm your email before signing in';
    }
    if (message.contains('weak password') ||
        message.contains('Password should be')) {
      return 'Password is too weak. Use at least 8 characters';
    }
    if (message.contains('rate limit') ||
        message.contains('Too many requests')) {
      return 'Too many emails requested. Wait a while before trying again, '
          'or ask an admin to reset the password in the Supabase dashboard.';
    }
    if (message.contains('Email link is invalid or has expired') ||
        message.contains('expired') ||
        message.contains('already been used')) {
      return 'This reset link has expired or was already used. '
          'Please request a new one.';
    }
    return message;
  }
}

/// Result of auth operations
class AuthResult {
  final bool success;
  final String? error;
  final String? message;
  final bool requiresEmailConfirmation;

  AuthResult({
    required this.success,
    this.error,
    this.message,
    this.requiresEmailConfirmation = false,
  });
}
