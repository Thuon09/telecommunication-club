import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telecommunication_web/models/member.dart';
import 'package:telecommunication_web/services/membership_service.dart';

Member _member({String name = 'Aisha Bello', String email = 'aisha@example.com'}) {
  return Member(
    fullName: name,
    email: email,
    interest: '5G & Wireless',
    experience: 'Student',
    goals: 'Move into RF planning',
    newsletter: true,
    joinedAt: DateTime(2026, 1, 12),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    MembershipService.instance.resetForTesting();
  });

  test('starts on the seeded member total', () async {
    await MembershipService.instance.ensureLoaded();

    expect(MembershipService.instance.totalMembers.value, 1847);
    expect(await MembershipService.instance.members(), isEmpty);
  });

  test('registers a member and bumps the counter', () async {
    final service = MembershipService.instance;
    final result = await service.register(_member());

    expect(result.isSuccess, isTrue);
    expect(result.member?.email, 'aisha@example.com');
    expect(service.totalMembers.value, 1848);
    expect(await service.members(), hasLength(1));
    expect(service.membershipNumberFor(result.member!), 'TC-01848');
  });

  test('rejects a duplicate email regardless of casing', () async {
    final service = MembershipService.instance;
    await service.register(_member());

    final duplicate = await service.register(
      _member(name: 'Someone Else', email: '  AISHA@Example.com '),
    );

    expect(duplicate.status, RegistrationStatus.alreadyMember);
    expect(duplicate.message, isNotNull);
    expect(service.totalMembers.value, 1848);
  });

  test('persists memberships across reloads', () async {
    final service = MembershipService.instance;
    await service.register(_member());

    service.resetForTesting();
    await service.ensureLoaded();

    final members = await service.members();
    expect(members, hasLength(1));
    expect(members.single.fullName, 'Aisha Bello');
    expect(service.totalMembers.value, 1848);
  });

  test('keeps the seeded number for stable membership ids', () async {
    final service = MembershipService.instance;
    final result = await service.register(_member());

    expect(
      service.membershipNumberFor(result.member!),
      matches(RegExp(r'^TC-\d{5}$')),
    );
  });
}
