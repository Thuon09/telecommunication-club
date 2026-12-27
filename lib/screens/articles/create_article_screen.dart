import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/community.dart';
import '../../../services/community_service.dart';
import '../../../services/auth_service.dart';
import '../../../theme.dart';
import '../../../utils/attachment_mime.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';

class _PendingAttachment {
  final String name;
  final Uint8List bytes;
  final int size;

  const _PendingAttachment({
    required this.name,
    required this.bytes,
    required this.size,
  });

  String get extension {
    final dot = name.lastIndexOf('.');
    if (dot == -1 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    }
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class CreateArticleScreen extends StatefulWidget {
  const CreateArticleScreen({super.key});

  @override
  State<CreateArticleScreen> createState() => _CreateArticleScreenState();
}

class _CreateArticleScreenState extends State<CreateArticleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  PostCategory _selectedCategory = PostCategory.telecommunications;
  String? _coverImageUrl;
  XFile? _coverImageFile;
  Uint8List? _coverImageBytes;
  final List<_PendingAttachment> _attachments = [];
  bool _isLoading = false;
  String? _uploadStatus;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_onFormChanged);
    _contentController.addListener(_onFormChanged);
  }

  @override
  void dispose() {
    _titleController.removeListener(_onFormChanged);
    _contentController.removeListener(_onFormChanged);
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        if (!authService.isAuthenticated) {
          return SiteScaffold(
            currentPath: '/create-article',
            sections: [
              Section(
                top: 100,
                bottom: 100,
                child: ContentWidth(
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 64,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Please sign in to write an article',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: () =>
                                  Navigator.of(context).pushNamed('/login'),
                              child: const Text('Sign In'),
                            ),
                            const SizedBox(width: 12),
                            GradientButton(
                              label: 'Join Club',
                              onPressed: () =>
                                  Navigator.of(context).pushNamed('/join'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        final user = authService.currentUser!;
        if (!user.canPublishArticles) {
          return SiteScaffold(
            currentPath: '/create-article',
            sections: [
              Section(
                top: 100,
                bottom: 100,
                child: ContentWidth(
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.block_rounded,
                          size: 64,
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Only Engineers and Admins can publish articles',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Upgrade your role or contact an admin for access.',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 24),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return SiteScaffold(
          currentPath: '/create-article',
          sections: [
            Section(
              top: 40,
              bottom: 80,
              child: ContentWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Icon(
                          Icons.article_rounded,
                          size: 32,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Write Article',
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Share your knowledge with the telecom community',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildGuideBanner(context),
                    const SizedBox(height: 24),

                    // Form
                    Form(
                      key: _formKey,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isMobile = constraints.maxWidth < 1024;

                          if (isMobile) {
                            return _buildMobileForm(context);
                          }
                          return _buildDesktopForm(context);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGuideBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.tips_and_updates_outlined,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'How to publish an article (4 easy steps)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 10,
            children: const [
              _GuideStep(number: '1', text: 'Add an optional cover image'),
              _GuideStep(number: '2', text: 'Enter a clear title and category'),
              _GuideStep(
                number: '3',
                text: 'Write at least 100 characters (Markdown supported)',
              ),
              _GuideStep(
                number: '4',
                text:
                    'Attach PDFs, slides, images or supported files — then save or publish',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'You can save a draft at any time and publish later. Your article will appear on the Articles page immediately after publishing.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMainForm(context),
        const SizedBox(height: 24),
        _buildSidebar(context),
      ],
    );
  }

  Widget _buildDesktopForm(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: _buildMainForm(context)),
        const SizedBox(width: 32),
        SizedBox(width: 340, child: _buildSidebar(context)),
      ],
    );
  }

  Widget _buildStepHeader(
    BuildContext context,
    String step,
    String title, {
    String? hint,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            step,
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (hint != null)
          Text(
            hint,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
          ),
      ],
    );
  }

  Widget _buildMainForm(BuildContext context) {
    final wordCount = _contentController.text.trim().isEmpty
        ? 0
        : _contentController.text
              .trim()
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .length;
    final readMinutes = wordCount == 0
        ? 0
        : (wordCount / 200).ceil().clamp(1, 999);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step 1: Cover image
          _buildStepHeader(context, '1', 'Cover image', hint: 'Optional'),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _isLoading ? null : _pickCoverImage,
            child: Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _coverImageUrl != null || _coverImageBytes != null
                    ? Colors.transparent
                    : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _coverImageUrl != null || _coverImageBytes != null
                      ? Colors.transparent
                      : AppColors.border,
                ),
              ),
              child: _coverImageBytes != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _coverImageBytes!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    )
                  : _coverImageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        _coverImageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorBuilder: (_, _, _) => _buildCoverPlaceholder(),
                      ),
                    )
                  : _buildCoverPlaceholder(),
            ),
          ),
          if (_coverImageUrl != null || _coverImageBytes != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Remove cover image'),
              onPressed: _isLoading
                  ? null
                  : () => setState(() {
                      _coverImageUrl = null;
                      _coverImageFile = null;
                      _coverImageBytes = null;
                    }),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            ),
          ],
          const SizedBox(height: 24),

          // Step 2: Title & category
          _buildStepHeader(context, '2', 'Title & category'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _titleController,
            enabled: !_isLoading,
            decoration: InputDecoration(
              labelText: 'Article Title',
              hintText: 'e.g. How 5G Network Slicing Works',
              helperText: 'Keep it specific: 5–120 characters',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a title';
              }
              if (value.trim().length < 5) {
                return 'Title must be at least 5 characters';
              }
              return null;
            },
            maxLength: 120,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<PostCategory>(
            initialValue: _selectedCategory,
            decoration: InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
            ),
            items: PostCategory.values.map((cat) {
              return DropdownMenuItem(
                value: cat,
                child: Row(
                  children: [
                    Icon(cat.icon, size: 20, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Flexible(child: Text(cat.displayName)),
                  ],
                ),
              );
            }).toList(),
            onChanged: _isLoading
                ? null
                : (value) => setState(() => _selectedCategory = value!),
          ),
          const SizedBox(height: 24),

          // Step 3: Content
          _buildStepHeader(context, '3', 'Article content'),
          const SizedBox(height: 12),
          _buildEditorToolbar(context),
          const SizedBox(height: 8),
          TextFormField(
            controller: _contentController,
            enabled: !_isLoading,
            decoration: InputDecoration(
              labelText: 'Content (Markdown supported)',
              hintText:
                  'Write your article content here...\n\n'
                  'Tip: use the toolbar above to add headings, bold text, lists, quotes, code blocks and links.\n\n'
                  'Example:\n## Introduction\nExplain the topic in simple terms...\n\n- Key point 1\n- Key point 2',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
              alignLabelWithHint: true,
            ),
            maxLines: 25,
            minLines: 15,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter article content';
              }
              if (value.trim().length < 100) {
                return 'Article must be at least 100 characters '
                    '(currently ${value.trim().length})';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$wordCount word${wordCount == 1 ? '' : 's'} • '
                  '${_contentController.text.trim().length} characters • '
                  '~$readMinutes min read',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
                ),
              ),
              Text(
                'Minimum 100 characters',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildMarkdownHelp(context),
          const SizedBox(height: 24),

          // Step 4: Attachments
          _buildStepHeader(context, '4', 'Attachments', hint: 'Optional'),
          const SizedBox(height: 12),
          _buildAttachmentsSection(context),
          const SizedBox(height: 28),

          if (_uploadStatus != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _uploadStatus!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Action buttons
          LayoutBuilder(
            builder: (context, constraints) {
              final cancel = OutlinedButton(
                onPressed: _isLoading
                    ? null
                    : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(color: AppColors.border),
                ),
                child: const Text('Cancel'),
              );
              final draft = GradientButton(
                label: 'Save as Draft',
                icon: Icons.save_rounded,
                onPressed: _isLoading
                    ? null
                    : () => _saveArticle(publish: false),
              );
              final publish = FilledButton(
                onPressed: _isLoading
                    ? null
                    : () => _saveArticle(publish: true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.publish_rounded, size: 20),
                          SizedBox(width: 8),
                          Text('Publish'),
                        ],
                      ),
              );

              if (constraints.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    publish,
                    const SizedBox(height: 12),
                    draft,
                    const SizedBox(height: 12),
                    cancel,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: cancel),
                  const SizedBox(width: 12),
                  Expanded(child: draft),
                  const SizedBox(width: 12),
                  Expanded(child: publish),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEditorToolbar(BuildContext context) {
    final tools = <_EditorTool>[
      _EditorTool(
        icon: Icons.title_rounded,
        tooltip: 'Heading',
        onTap: () => _insertMarkdown('\n## ', '', placeholder: 'Heading'),
      ),
      _EditorTool(
        icon: Icons.format_bold_rounded,
        tooltip: 'Bold',
        onTap: () => _insertMarkdown('**', '**', placeholder: 'bold text'),
      ),
      _EditorTool(
        icon: Icons.format_italic_rounded,
        tooltip: 'Italic',
        onTap: () => _insertMarkdown('*', '*', placeholder: 'italic text'),
      ),
      _EditorTool(
        icon: Icons.format_list_bulleted_rounded,
        tooltip: 'Bullet list',
        onTap: () => _insertMarkdown('\n- ', '', placeholder: 'List item'),
      ),
      _EditorTool(
        icon: Icons.format_list_numbered_rounded,
        tooltip: 'Numbered list',
        onTap: () => _insertMarkdown('\n1. ', '', placeholder: 'List item'),
      ),
      _EditorTool(
        icon: Icons.code_rounded,
        tooltip: 'Code block',
        onTap: () => _insertMarkdown('\n```\n', '\n```\n', placeholder: 'code'),
      ),
      _EditorTool(
        icon: Icons.format_quote_rounded,
        tooltip: 'Quote',
        onTap: () => _insertMarkdown('\n> ', '', placeholder: 'Quote'),
      ),
      _EditorTool(
        icon: Icons.link_rounded,
        tooltip: 'Link',
        onTap: () => _insertMarkdown(
          '[',
          '](https://example.com)',
          placeholder: 'link text',
        ),
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 2,
        runSpacing: 2,
        children: tools.map((tool) {
          return IconButton(
            onPressed: _isLoading ? null : tool.onTap,
            icon: Icon(tool.icon, size: 20),
            tooltip: tool.tooltip,
            color: AppColors.primary,
            visualDensity: VisualDensity.compact,
          );
        }).toList(),
      ),
    );
  }

  void _insertMarkdown(
    String before,
    String after, {
    String placeholder = 'text',
  }) {
    final controller = _contentController;
    final text = controller.text;
    final selection = controller.selection;
    final start = selection.isValid
        ? selection.start.clamp(0, text.length)
        : text.length;
    final end = selection.isValid
        ? selection.end.clamp(start, text.length)
        : text.length;
    final selected = text.substring(start, end);
    final insertText = selected.isEmpty ? placeholder : selected;
    final replacement = '$before$insertText$after';
    final newText = text.replaceRange(start, end, replacement);
    controller.value = TextEditingValue(
      text: newText,
      selection: selected.isEmpty
          ? TextSelection(
              baseOffset: start + before.length,
              extentOffset: start + before.length + insertText.length,
            )
          : TextSelection.collapsed(offset: start + replacement.length),
    );
  }

  Widget _buildAttachmentsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Attach PDFs, Office documents, text/code files, images (no SVG), '
          'audio/video, or ZIP/RAR/7Z archives up to 50 MB each. Attachments '
          'are shown on the article page for everyone to open.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isLoading ? null : _pickAttachments,
          icon: const Icon(Icons.attach_file_rounded, size: 18),
          label: Text(
            _attachments.isEmpty
                ? 'Add attachments (PDF, Office, image, ZIP, ...)'
                : 'Add more attachments',
          ),
        ),
        if (_attachments.isNotEmpty) ...[
          const SizedBox(height: 12),
          ..._attachments.asMap().entries.map((entry) {
            final index = entry.key;
            final file = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    _attachmentIcon(file.extension),
                    color: AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          file.formattedSize,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isLoading
                        ? null
                        : () => setState(() => _attachments.removeAt(index)),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.danger,
                    tooltip: 'Remove attachment',
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  IconData _attachmentIcon(String extension) {
    switch (extension) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_rounded;
      case 'doc':
      case 'docx':
        return Icons.description_rounded;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return Icons.table_chart_rounded;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
      case 'webp':
      case 'svg':
        return Icons.image_rounded;
      case 'zip':
      case 'rar':
      case '7z':
        return Icons.folder_zip_rounded;
      case 'mp4':
      case 'webm':
      case 'mov':
      case 'avi':
        return Icons.video_library_rounded;
      case 'mp3':
      case 'wav':
        return Icons.audio_file_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Widget _buildCoverPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_rounded,
            size: 48,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 8),
          Text(
            'Add cover image (optional)',
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap to choose • Recommended: 1200x675px',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkdownHelp(BuildContext context) {
    return ExpansionTile(
      title: Text(
        'Markdown Guide',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
      leading: Icon(
        Icons.help_outline_rounded,
        color: AppColors.primary,
        size: 20,
      ),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      children: [
        _MarkdownExample(
          syntax: '# Heading 1\n## Heading 2\n### Heading 3',
          preview: '# Heading 1\n## Heading 2\n### Heading 3',
        ),
        _MarkdownExample(
          syntax: '**Bold text**\n*Italic text*',
          preview: 'Bold text / Italic text',
        ),
        _MarkdownExample(
          syntax: '- Item 1\n- Item 2\n  - Nested item',
          preview: '• Item 1\n• Item 2\n  • Nested item',
        ),
        _MarkdownExample(
          syntax: '1. First\n2. Second\n3. Third',
          preview: '1. First\n2. Second\n3. Third',
        ),
        _MarkdownExample(
          syntax: '```dart\ncode block\n```',
          preview: 'code block',
        ),
        _MarkdownExample(
          syntax: '> This is a quote',
          preview: 'This is a quote',
        ),
        _MarkdownExample(
          syntax: '[Link text](https://example.com)',
          preview: 'Link text',
        ),
      ],
    );
  }

  Widget _buildSidebar(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preview
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Live Preview',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                constraints: const BoxConstraints(maxHeight: 400),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _ArticlePreview(
                    title: _titleController.text.trim().isEmpty
                        ? 'Your Article Title'
                        : _titleController.text,
                    content: _contentController.text.trim().isEmpty
                        ? 'Start writing your article content here...'
                        : _contentController.text,
                    coverImageUrl: _coverImageUrl,
                    coverImageBytes: _coverImageBytes,
                    category: _selectedCategory,
                    attachmentCount: _attachments.length,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Guidelines
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: Colors.amber[700],
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Guidelines for a great article',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _TipItem(
                icon: Icons.title_rounded,
                text:
                    'Write a clear, descriptive title (5–120 characters) that includes keywords',
              ),
              _TipItem(
                icon: Icons.format_list_numbered_rounded,
                text:
                    'Use headings, lists and short paragraphs to structure your content logically',
              ),
              _TipItem(
                icon: Icons.attach_file_rounded,
                text:
                    'Attach PDFs, slides, images or supported files (up to 50 MB each) to support your article',
              ),
              _TipItem(
                icon: Icons.psychology_rounded,
                text: 'Explain complex concepts with examples and analogies',
              ),
              _TipItem(
                icon: Icons.verified_outlined,
                text:
                    'Be original and respectful. No spam, offensive content or unverified claims — cite your sources',
              ),
              const _TipItem(
                icon: Icons.save_rounded,
                text:
                    'Save as draft to finish later, or publish immediately to share with the community',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickCoverImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _coverImageFile = picked;
        _coverImageBytes = bytes;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not pick image: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _pickAttachments() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: true,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final added = <_PendingAttachment>[];
      final rejected = <String>[];
      for (final file in result.files) {
        final bytes = file.bytes;
        if (bytes == null) {
          rejected.add('${file.name} (could not read file)');
          continue;
        }
        if (bytes.length > CommunityService.maxArticleAttachmentBytes) {
          rejected.add('${file.name} (larger than 50 MB)');
          continue;
        }
        if (resolveArticleAttachmentMimeType(file.name) == null) {
          rejected.add('${file.name} (unsupported file type)');
          continue;
        }
        added.add(
          _PendingAttachment(name: file.name, bytes: bytes, size: bytes.length),
        );
      }
      if (!mounted) return;
      if (added.isNotEmpty) {
        setState(() => _attachments.addAll(added));
      }
      if (rejected.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Skipped: ${rejected.join(', ')}'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not pick attachments: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _saveArticle({required bool publish}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _uploadStatus = null;
    });

    final communityService = context.read<CommunityService>();
    try {
      var coverImageUrl = _coverImageUrl;
      if (_coverImageFile != null) {
        if (mounted) setState(() => _uploadStatus = 'Uploading cover image...');
        coverImageUrl = await communityService.uploadArticleCover(
          _coverImageFile!,
        );
        if (coverImageUrl == null) {
          if (mounted) {
            _showError(
              communityService.errorMessage ?? 'Failed to upload cover image',
            );
          }
          return;
        }
      }

      final uploadedAttachments = <ArticleAttachment>[];
      for (var i = 0; i < _attachments.length; i++) {
        final pending = _attachments[i];
        if (mounted) {
          setState(
            () => _uploadStatus =
                'Uploading attachment ${i + 1} of ${_attachments.length}: ${pending.name}',
          );
        }
        final uploaded = await communityService.uploadArticleAttachment(
          fileName: pending.name,
          bytes: pending.bytes,
        );
        if (uploaded == null) {
          if (mounted) {
            _showError(
              communityService.errorMessage ??
                  'Failed to upload "${pending.name}"',
            );
          }
          return;
        }
        uploadedAttachments.add(uploaded);
      }

      if (mounted) {
        setState(
          () => _uploadStatus = publish
              ? 'Publishing your article...'
              : 'Saving your draft...',
        );
      }

      final article = await communityService.createArticle(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        category: _selectedCategory,
        coverImageUrl: coverImageUrl,
        attachments: uploadedAttachments,
        isPublished: publish,
      );

      if (article == null) {
        if (mounted) {
          _showError(communityService.errorMessage ?? 'Failed to save article');
        }
        return;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            publish
                ? 'Article published! Share it from the article page.'
                : 'Article saved as draft',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pushNamed('/article/${article.slug}');
    } catch (e) {
      if (mounted) _showError('Error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _uploadStatus = null;
        });
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }
}

class _GuideStep extends StatelessWidget {
  final String number;
  final String text;

  const _GuideStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _EditorTool {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _EditorTool({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
}

class _MarkdownExample extends StatelessWidget {
  final String syntax;
  final String preview;

  const _MarkdownExample({required this.syntax, required this.preview});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                syntax,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Icon(
            Icons.arrow_forward_rounded,
            color: AppColors.textMuted,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                preview,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TipItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArticlePreview extends StatelessWidget {
  final String title;
  final String content;
  final String? coverImageUrl;
  final Uint8List? coverImageBytes;
  final PostCategory category;
  final int attachmentCount;

  const _ArticlePreview({
    required this.title,
    required this.content,
    this.coverImageUrl,
    this.coverImageBytes,
    required this.category,
    this.attachmentCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (coverImageBytes != null || coverImageUrl != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: coverImageBytes != null
                  ? Image.memory(coverImageBytes!, fit: BoxFit.cover)
                  : Image.network(
                      coverImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _placeholder(),
                    ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(category.icon, size: 12, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(
                category.displayName,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        Text(
          content.length > 300 ? '${content.substring(0, 300)}...' : content,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.6,
          ),
          maxLines: 8,
          overflow: TextOverflow.ellipsis,
        ),
        if (attachmentCount > 0) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.attach_file_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 4),
              Text(
                '$attachmentCount attachment${attachmentCount == 1 ? '' : 's'}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.1),
      child: Center(
        child: Icon(
          category.icon,
          size: 48,
          color: AppColors.primary.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
