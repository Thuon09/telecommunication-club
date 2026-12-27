/// Allowed MIME types for article attachments.
///
/// Keep this set in sync with the `article-attachments` bucket
/// `allowed_mime_types` in
/// `supabase/migrations/012_security_hardening.sql`.
///
/// Active browser content (HTML, SVG, etc.) is intentionally excluded so
/// uploaded files cannot run scripts when opened from the public bucket.
const Set<String> allowedArticleAttachmentMimeTypes = {
  'application/pdf',
  'application/msword',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'application/vnd.ms-powerpoint',
  'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'application/vnd.ms-excel',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'text/plain',
  'image/png',
  'image/jpeg',
  'image/gif',
  'image/webp',
  'video/mp4',
  'video/webm',
  'video/quicktime',
  'audio/mpeg',
  'application/zip',
  'application/vnd.rar',
  'application/x-7z-compressed',
};

/// Resolves the MIME type for an article attachment from its file extension.
///
/// Returns `null` when the extension is not allowed. The type is derived from
/// the extension rather than trusting a browser-provided MIME value.
String? resolveArticleAttachmentMimeType(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final ext = dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
  switch (ext) {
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
    case 'xls':
      return 'application/vnd.ms-excel';
    case 'xlsx':
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    case 'txt':
    case 'md':
    case 'csv':
    case 'dart':
    case 'py':
    case 'js':
    case 'ts':
    case 'java':
    case 'c':
    case 'cpp':
    case 'cs':
    case 'json':
    case 'xml':
    case 'yaml':
    case 'yml':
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
    case 'mp3':
      return 'audio/mpeg';
    case 'zip':
      return 'application/zip';
    case 'rar':
      return 'application/vnd.rar';
    case '7z':
      return 'application/x-7z-compressed';
    default:
      return null;
  }
}
