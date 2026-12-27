import 'package:flutter_test/flutter_test.dart';
import 'package:telecommunication_web/utils/attachment_mime.dart';

void main() {
  group('resolveArticleAttachmentMimeType', () {
    test('maps supported document, media and archive types', () {
      expect(resolveArticleAttachmentMimeType('notes.pdf'), 'application/pdf');
      expect(
        resolveArticleAttachmentMimeType('slides.PPTX'),
        'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      );
      expect(
        resolveArticleAttachmentMimeType('sheet.xlsx'),
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      expect(resolveArticleAttachmentMimeType('code.dart'), 'text/plain');
      expect(resolveArticleAttachmentMimeType('photo.jpeg'), 'image/jpeg');
      expect(resolveArticleAttachmentMimeType('clip.mp4'), 'video/mp4');
      expect(resolveArticleAttachmentMimeType('song.mp3'), 'audio/mpeg');
      expect(
        resolveArticleAttachmentMimeType('archive.zip'),
        'application/zip',
      );
    });

    test('rejects active and unknown file types', () {
      expect(resolveArticleAttachmentMimeType('page.html'), isNull);
      expect(resolveArticleAttachmentMimeType('page.htm'), isNull);
      expect(resolveArticleAttachmentMimeType('icon.svg'), isNull);
      expect(resolveArticleAttachmentMimeType('script.exe'), isNull);
      expect(resolveArticleAttachmentMimeType('no-extension'), isNull);
    });

    test('every resolved type is in the shared allowlist', () {
      const files = [
        'a.pdf',
        'a.doc',
        'a.docx',
        'a.ppt',
        'a.pptx',
        'a.xls',
        'a.xlsx',
        'a.txt',
        'a.png',
        'a.jpg',
        'a.gif',
        'a.webp',
        'a.mp4',
        'a.webm',
        'a.mov',
        'a.mp3',
        'a.zip',
        'a.rar',
        'a.7z',
      ];
      for (final file in files) {
        final mime = resolveArticleAttachmentMimeType(file);
        expect(mime, isNotNull, reason: file);
        expect(allowedArticleAttachmentMimeTypes, contains(mime), reason: file);
      }
    });
  });
}
