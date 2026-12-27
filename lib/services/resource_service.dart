import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;
import 'package:url_launcher/url_launcher.dart';

import '../models/resource.dart';
import '../config/supabase_config.dart';
import '../utils/postgrest_filter.dart';
import 'auth_service.dart';
import 'supabase_service.dart';

/// Service for managing learning resources
class ResourceService extends ChangeNotifier {
  ResourceService._();

  static final ResourceService instance = ResourceService._();

  List<Resource> _resources = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isUploading = false;
  double _uploadProgress = 0.0;

  List<Resource> get resources => List.unmodifiable(_resources);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isUploading => _isUploading;
  double get uploadProgress => _uploadProgress;

  /// Load resources for a subject
  Future<void> loadResourcesForSubject(String subjectId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('resources')
          .select('*, profiles!uploaded_by(username, full_name, avatar_url)')
          .eq('subject_id', subjectId)
          .eq('is_approved', true)
          .eq('is_active', true)
          .order('created_at', ascending: false);

      _resources = (response as List)
          .map((json) => Resource.fromJson(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load resources';
      debugPrint('Error loading resources: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Load resources for a chapter
  Future<void> loadResourcesForChapter(String chapterId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('resources')
          .select('*, profiles!uploaded_by(username, full_name, avatar_url)')
          .eq('chapter_id', chapterId)
          .eq('is_approved', true)
          .eq('is_active', true)
          .order('created_at', ascending: false);

      _resources = (response as List)
          .map((json) => Resource.fromJson(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load resources';
      debugPrint('Error loading resources: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch resources attached to a single lesson without replacing the
  /// chapter-level list held by the service.
  Future<List<Resource>> fetchResourcesForLesson(String lessonId) async {
    try {
      final response = await SupabaseService.instance.db
          .from('resources')
          .select('*, profiles!uploaded_by(username, full_name, avatar_url)')
          .eq('lesson_id', lessonId)
          .eq('is_approved', true)
          .eq('is_active', true)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => Resource.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error loading lesson resources: $e');
      return const [];
    }
  }

  /// Load resources for a lesson
  Future<void> loadResourcesForLesson(String lessonId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('resources')
          .select('*, profiles!uploaded_by(username, full_name, avatar_url)')
          .eq('lesson_id', lessonId)
          .eq('is_approved', true)
          .eq('is_active', true)
          .order('created_at', ascending: false);

      _resources = (response as List)
          .map((json) => Resource.fromJson(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load resources';
      debugPrint('Error loading resources: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Search and filter resources
  Future<void> searchResources({
    String? query,
    String? subjectId,
    String? chapterId,
    String? lessonId,
    ResourceType? resourceType,
    int limit = 20,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      var queryBuilder = SupabaseService.instance.db
          .from('resources')
          .select('*, profiles!uploaded_by(username, full_name, avatar_url)')
          .eq('is_approved', true)
          .eq('is_active', true);

      final trimmedQuery = query?.trim();
      if (trimmedQuery != null && trimmedQuery.isNotEmpty) {
        queryBuilder = queryBuilder.or(
          orIlikeFilter(['title', 'description'], trimmedQuery),
        );
      }
      if (subjectId != null) {
        queryBuilder = queryBuilder.eq('subject_id', subjectId);
      }
      if (chapterId != null) {
        queryBuilder = queryBuilder.eq('chapter_id', chapterId);
      }
      if (lessonId != null) {
        queryBuilder = queryBuilder.eq('lesson_id', lessonId);
      }
      if (resourceType != null) {
        queryBuilder = queryBuilder.eq('resource_type', resourceType.value);
      }

      final response = await queryBuilder
          .order('created_at', ascending: false)
          .limit(limit);

      _resources = (response as List)
          .map((json) => Resource.fromJson(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to search resources';
      debugPrint('Error searching resources: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Upload a resource file
  Future<Resource?> uploadResource({
    required String title,
    required String description,
    required ResourceType resourceType,
    String? subjectId,
    String? chapterId,
    String? lessonId,
    List<String> tags = const [],
  }) async {
    if (!AuthService.instance.isAuthenticated) {
      _errorMessage = 'Please log in to upload resources';
      notifyListeners();
      return null;
    }

    final user = AuthService.instance.currentUser;
    if (user == null || !user.canUploadResources) {
      _errorMessage = 'Only engineers and admins can upload resources';
      notifyListeners();
      return null;
    }

    _clearError();
    _setUploading(true);
    _uploadProgress = 0.0;
    notifyListeners();

    try {
      // Pick file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _getAllowedExtensions(resourceType),
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        _setUploading(false);
        return null;
      }

      final file = result.files.first;
      if (file.bytes == null) {
        _errorMessage = 'Could not read the selected file.';
        return null;
      }

      final extension = file.extension ?? file.name.split('.').last;
      final mimeType = _mimeTypeFor(extension);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      final storagePath = 'resources/$fileName';

      // Upload to Supabase Storage with the right content type so browsers
      // can open PDFs/images directly in a new tab.
      await SupabaseService.instance.storage
          .from(SupabaseConfig.resourcesBucket)
          .uploadBinary(
            storagePath,
            file.bytes!,
            fileOptions: FileOptions(contentType: mimeType),
          );

      // Create resource record, linked to its subject/chapter/lesson so it
      // appears on the right page. Uploads are restricted to engineers/admins
      // by RLS, so they are approved immediately.
      final resource = Resource(
        subjectId: subjectId,
        chapterId: chapterId,
        lessonId: lessonId,
        uploadedBy: user.id,
        title: title,
        description: description,
        resourceType: resourceType,
        filePath: storagePath,
        fileSize: file.size,
        mimeType: mimeType,
        isApproved: true,
        tags: tags,
      );

      final response = await SupabaseService.instance.db
          .from('resources')
          .insert(resource.toJson())
          .select()
          .single();

      final newResource = Resource.fromJson(response);
      _resources.insert(0, newResource);
      notifyListeners();

      return newResource;
    } catch (e) {
      _errorMessage = 'Failed to upload resource: $e';
      debugPrint('Error uploading resource: $e');
      return null;
    } finally {
      _setUploading(false);
    }
  }

  /// Resolve a resource to a downloadable URL (increments the download count
  /// best-effort; anonymous visitors cannot update the row because of RLS).
  Future<String?> downloadResource(String resourceId) async {
    final index = _resources.indexWhere((r) => r.id == resourceId);
    if (index == -1) return null;
    final resource = _resources[index];

    try {
      await SupabaseService.instance.db
          .from('resources')
          .update({'download_count': resource.downloadCount + 1})
          .eq('id', resourceId);
      _resources[index] = resource.copyWith(
        downloadCount: resource.downloadCount + 1,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Could not increment download count: $e');
    }

    try {
      return await SupabaseService.instance.storage
          .from(SupabaseConfig.resourcesBucket)
          .createSignedUrl(resource.filePath, 3600); // 1 hour
    } catch (e) {
      debugPrint('Signed URL failed, falling back to public URL: $e');
      return SupabaseService.instance.storage
          .from(SupabaseConfig.resourcesBucket)
          .getPublicUrl(resource.filePath);
    }
  }

  /// Open a resource (PDF, PPTX, image, etc.) in a new browser tab or the
  /// system's default viewer. Returns true when the URL was opened.
  Future<bool> openResource(String resourceId) async {
    final url = await downloadResource(resourceId);
    if (url == null || url.isEmpty) return false;
    try {
      return await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');
    } catch (e) {
      debugPrint('Error opening resource: $e');
      return false;
    }
  }

  /// Maps an allowed file extension to the MIME type stored with the upload.
  /// Keep this in sync with the "resources" bucket allowed_mime_types list in
  /// supabase/migrations/009_security_hardening.sql.
  String _mimeTypeFor(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'txt':
      case 'dart':
      case 'py':
      case 'js':
      case 'ts':
      case 'java':
      case 'cpp':
      case 'c':
      case 'cs':
        return 'text/plain';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'mp4':
        return 'video/mp4';
      case 'webm':
        return 'video/webm';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'zip':
        return 'application/zip';
      case 'rar':
        return 'application/vnd.rar';
      default:
        return 'application/octet-stream';
    }
  }

  /// Load all resources (used by resources screen)
  Future<void> loadResources({
    String? searchQuery,
    ResourceType? type,
    String? subjectId,
    bool approvedOnly = true,
    int limit = 50,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      var queryBuilder = SupabaseService.instance.db
          .from('resources')
          .select('*, profiles!uploaded_by(username, full_name, avatar_url)')
          .eq('is_active', true);

      // Note: approvedOnly is ignored as we trust data; add .eq('is_approved', true) if needed
      if (approvedOnly) {
        queryBuilder = queryBuilder.eq('is_approved', true);
      }

      final trimmedSearch = searchQuery?.trim();
      if (trimmedSearch != null && trimmedSearch.isNotEmpty) {
        queryBuilder = queryBuilder.or(
          orIlikeFilter(['title', 'description'], trimmedSearch),
        );
      }
      if (subjectId != null) {
        queryBuilder = queryBuilder.eq('subject_id', subjectId);
      }
      if (type != null) {
        queryBuilder = queryBuilder.eq('resource_type', type.value);
      }

      final response = await queryBuilder
          .order('created_at', ascending: false)
          .range(0, limit - 1);

      _resources = (response as List)
          .map((json) => Resource.fromJson(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load resources';
      debugPrint('Error loading resources: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Admin: Approve/reject resource
  Future<bool> moderateResource(String resourceId, bool approve) async {
    if (!AuthService.instance.isAdmin) return false;

    try {
      await SupabaseService.instance.db
          .from('resources')
          .update({'is_approved': approve})
          .eq('id', resourceId);

      final index = _resources.indexWhere((r) => r.id == resourceId);
      if (index != -1) {
        _resources[index] = _resources[index].copyWith(isApproved: approve);
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error moderating resource: $e');
      return false;
    }
  }

  /// Admin: Delete resource
  Future<bool> deleteResource(String resourceId) async {
    if (!AuthService.instance.isAdmin) return false;

    try {
      final resource = _resources.firstWhere((r) => r.id == resourceId);

      // Delete from storage
      await SupabaseService.instance.storage
          .from(SupabaseConfig.resourcesBucket)
          .remove([resource.filePath]);

      // Delete from database
      await SupabaseService.instance.db
          .from('resources')
          .delete()
          .eq('id', resourceId);

      _resources.removeWhere((r) => r.id == resourceId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting resource: $e');
      return false;
    }
  }

  List<String> _getAllowedExtensions(ResourceType type) {
    switch (type) {
      case ResourceType.pdf:
        return ['pdf'];
      case ResourceType.lectureNotes:
        return ['pdf', 'doc', 'docx', 'txt'];
      case ResourceType.presentation:
        return ['ppt', 'pptx', 'pdf'];
      case ResourceType.image:
      case ResourceType.diagram:
        // SVG is intentionally excluded: uploaded SVGs can carry scripts.
        return ['jpg', 'jpeg', 'png', 'gif', 'webp'];
      case ResourceType.video:
        return ['mp4', 'webm', 'mov', 'avi'];
      case ResourceType.exercise:
      case ResourceType.solution:
        return ['pdf', 'doc', 'docx', 'txt', 'zip'];
      case ResourceType.codeExample:
        return ['dart', 'py', 'js', 'ts', 'java', 'cpp', 'c', 'cs', 'zip'];
      case ResourceType.projectDocument:
        return ['pdf', 'doc', 'docx', 'zip', 'rar'];
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setUploading(bool uploading) {
    _isUploading = uploading;
    if (!uploading) _uploadProgress = 0.0;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }
}
