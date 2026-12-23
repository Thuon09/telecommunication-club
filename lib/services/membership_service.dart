import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/member.dart';

/// Stores club memberships locally in the browser (or device).
///
/// The class is intentionally small and isolated: when a real backend is
/// available, only this service needs to change.
class MembershipService {
  MembershipService._();

  static final MembershipService instance = MembershipService._();

  static const String _membersKey = 'telecom_club_members_v1';
  static const int _seedMembers = 1847;

  /// Total member count shown across the site. It starts from a realistic
  /// baseline and grows with every local sign-up.
  final ValueNotifier<int> totalMembers = ValueNotifier<int>(_seedMembers);

  bool _loaded = false;
  List<Member>? _cache;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      _cache = await _readMembers();
      totalMembers.value = _seedMembers + (_cache?.length ?? 0);
    } catch (_) {
      _cache = <Member>[];
    }
  }

  Future<List<Member>> members() async {
    await ensureLoaded();
    return List<Member>.unmodifiable(_cache ?? const <Member>[]);
  }

  Future<RegistrationResult> register(Member member) async {
    await ensureLoaded();
    final existing = List<Member>.from(_cache ?? const <Member>[]);
    final normalizedEmail = member.email.trim().toLowerCase();

    if (existing.any((m) => m.email.trim().toLowerCase() == normalizedEmail)) {
      return const RegistrationResult(
        status: RegistrationStatus.alreadyMember,
        message: 'This email is already on the member list. Use another address or contact us and we will find your record.',
      );
    }

    existing.add(member);

    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode(
        existing.map((m) => m.toJson()).toList(growable: false),
      );
      final saved = await prefs.setString(_membersKey, payload);
      if (!saved) {
        return const RegistrationResult(
          status: RegistrationStatus.failed,
          message: 'We could not save your details. Please try again.',
        );
      }
      _cache = existing;
      totalMembers.value = _seedMembers + existing.length;
      return RegistrationResult(
        status: RegistrationStatus.created,
        member: member,
      );
    } catch (_) {
      return const RegistrationResult(
        status: RegistrationStatus.failed,
        message: 'Something went wrong while saving your membership. Please try again in a moment.',
      );
    }
  }

  /// A friendly, stable membership number for the confirmation screen.
  String membershipNumberFor(Member member) {
    final number =
        _seedMembers +
        (_cache?.indexWhere((m) => m.email == member.email) ?? 0) +
        1;
    return 'TC-${number.toString().padLeft(5, '0')}';
  }

  /// Clears the in-memory cache so tests (or a future sign-out flow) can
  /// start from a clean slate. Stored data is left untouched.
  @visibleForTesting
  void resetForTesting() {
    _loaded = false;
    _cache = null;
    totalMembers.value = _seedMembers;
  }

  Future<List<Member>> _readMembers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_membersKey);
    if (raw == null || raw.isEmpty) return <Member>[];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return <Member>[];

    return decoded
        .whereType<Map>()
        .map((item) => Member.fromJson(item.cast<String, Object?>()))
        .toList();
  }
}
