import 'package:flutter_test/flutter_test.dart';
import 'package:telecommunication_web/models/resource.dart';

Map<String, dynamic> _row({
  Map<String, dynamic>? profiles,
  String? uploaderName,
  String? status,
  bool isApproved = true,
  bool isActive = true,
}) {
  return {
    'id': 'resource-1',
    'uploaded_by': 'user-1',
    'title': 'TCP/IP notes',
    'description': 'Lecture slides',
    'resource_type': 'pdf',
    'file_path': 'resources/tcp.pdf',
    'is_approved': isApproved,
    'is_active': isActive,
    if (profiles != null) 'profiles': profiles,
    if (uploaderName != null) 'uploader_name': uploaderName,
    if (status != null) 'status': status,
    'created_at': '2026-01-01T00:00:00.000Z',
    'updated_at': '2026-01-01T00:00:00.000Z',
  };
}

void main() {
  group('Resource.fromJson', () {
    test('reads uploader name from the embedded profiles row', () {
      final resource = Resource.fromJson(
        _row(profiles: {'username': 'sithuon', 'full_name': 'phoeurn sithuon'}),
      );

      expect(resource.uploaderName, 'phoeurn sithuon');
    });

    test('falls back to username and then uploader_name', () {
      final fromUsername = Resource.fromJson(
        _row(profiles: {'username': 'sithuon', 'full_name': '  '}),
      );
      final fromFlatField = Resource.fromJson(_row(uploaderName: 'Legacy'));

      expect(fromUsername.uploaderName, 'sithuon');
      expect(fromFlatField.uploaderName, 'Legacy');
    });

    test('derives status from approval flags when status is absent', () {
      final approved = Resource.fromJson(_row());
      final pending = Resource.fromJson(_row(isApproved: false));
      final rejected = Resource.fromJson(
        _row(isApproved: true, isActive: false),
      );

      expect(approved.status, 'approved');
      expect(pending.status, 'pending');
      expect(rejected.status, 'rejected');
    });

    test('keeps an explicit status when present', () {
      final resource = Resource.fromJson(_row(status: 'draft'));

      expect(resource.status, 'draft');
    });
  });
}
