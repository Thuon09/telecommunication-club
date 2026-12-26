import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/community.dart';
import '../../../services/community_service.dart';
import '../../../services/auth_service.dart';
import '../../../theme.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';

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
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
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
                        Icon(Icons.lock_outline, size: 64, color: AppColors.textMuted),
                        const SizedBox(height: 16),
                        Text(
                          'Please sign in to write an article',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pushNamed('/login'),
                              child: const Text('Sign In'),
                            ),
                            const SizedBox(width: 12),
                            GradientButton(
                              label: 'Join Club',
                              onPressed: () => Navigator.of(context).pushNamed('/join'),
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
                        Icon(Icons.block_rounded, size: 64, color: AppColors.danger),
                        const SizedBox(height: 16),
                        Text(
                          'Only Engineers and Admins can publish articles',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Upgrade your role or contact an admin for access.',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: AppColors.textMuted,
                              ),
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
                        Icon(Icons.article_rounded, size: 32, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Text(
                          'Write Article',
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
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
                    const SizedBox(height: 32),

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
        SizedBox(width: 320, child: _buildSidebar(context)),
      ],
    );
  }

  Widget _buildMainForm(BuildContext context) {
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
          // Cover image
          GestureDetector(
            onTap: _pickCoverImage,
            child: Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _coverImageUrl != null || _coverImageFile != null
                    ? Colors.transparent
                    : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _coverImageUrl != null || _coverImageFile != null
                      ? Colors.transparent
                      : AppColors.border,
                ),
              ),
              child: _coverImageFile != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: kIsWeb
                          ? Image.network(
                              _coverImageFile!.path,
                              fit: BoxFit.cover,
                              width: double.infinity,
                            )
                          : Image.file(
                              File(_coverImageFile!.path),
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
          if (_coverImageUrl != null || _coverImageFile != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Remove cover image'),
              onPressed: () => setState(() {
                _coverImageUrl = null;
                _coverImageFile = null;
              }),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            ),
          ],
          const SizedBox(height: 24),

          // Title
          TextFormField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: 'Article Title',
              hintText: 'Enter a compelling title...',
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
          const SizedBox(height: 20),

          // Category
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
                    Text(cat.displayName),
                  ],
                ),
              );
            }).toList(),
            onChanged: (value) => setState(() => _selectedCategory = value!),
          ),
          const SizedBox(height: 20),

          // Content
          TextFormField(
            controller: _contentController,
            decoration: InputDecoration(
              labelText: 'Content (Markdown supported)',
              hintText: 'Write your article content here...\n\nUse markdown for formatting:\n# Heading\n## Subheading\n**Bold** *Italic*\n- List item\n```code```\n> Quote',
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
                return 'Article must be at least 100 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          _buildMarkdownHelp(context),
          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: AppColors.border),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: GradientButton(
                  label: 'Save as Draft',
                  icon: Icons.save_rounded,
                  onPressed: _isLoading ? null : () => _saveArticle(publish: false),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  onPressed: _isLoading ? null : () => _saveArticle(publish: true),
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
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.publish_rounded, size: 20),
                            const SizedBox(width: 8),
                            const Text('Publish'),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCoverPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_rounded, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 8),
          Text(
            'Add cover image (optional)',
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Recommended: 1200x675px',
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
      leading: Icon(Icons.help_outline_rounded, color: AppColors.primary, size: 20),
      childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                    title: _titleController.text.isEmpty ? 'Your Article Title' : _titleController.text,
                    content: _contentController.text.isEmpty
                        ? 'Start writing your article content here...'
                        : _contentController.text,
                    coverImageUrl: _coverImageUrl,
                    coverImageFile: _coverImageFile,
                    category: _selectedCategory,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

                // Tips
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
                  Icon(Icons.lightbulb_outline_rounded, color: Colors.amber[700], size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'Tips for Great Articles',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _TipItem(
                    icon: Icons.title_rounded,
                    text: 'Write a clear, descriptive title that includes keywords',
                  ),
                  _TipItem(
                    icon: Icons.format_list_numbered_rounded,
                    text: 'Use headings to structure your content logically',
                  ),
                  _TipItem(
                    icon: Icons.image_rounded,
                    text: 'Add relevant images, diagrams, or code snippets',
                  ),
                  _TipItem(
                    icon: Icons.psychology_rounded,
                    text: 'Explain complex concepts with examples and analogies',
                  ),
                  _TipItem(
                    icon: Icons.link_rounded,
                    text: 'Reference sources and link to related resources',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickCoverImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 85,
    );

    if (picked != null) {
      setState(() => _coverImageFile = picked);
    }
  }

  Future<void> _saveArticle({required bool publish}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final communityService = context.read<CommunityService>();
      var coverImageUrl = _coverImageUrl;
      if (_coverImageFile != null) {
        coverImageUrl = await communityService.uploadArticleCover(
          _coverImageFile!,
        );
        if (coverImageUrl == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  communityService.errorMessage ?? 'Failed to upload cover image',
                ),
                backgroundColor: AppColors.danger,
              ),
            );
          }
          return;
        }
      }

      final article = await communityService.createArticle(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        category: _selectedCategory,
        coverImageUrl: coverImageUrl,
        isPublished: publish,
      );

      if (article != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(publish ? 'Article published!' : 'Article saved as draft'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pushNamed('/article/${article.slug}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class _MarkdownExample extends StatelessWidget {
  final String syntax;
  final String preview;

  const _MarkdownExample({
    required this.syntax,
    required this.preview,
  });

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
          Icon(Icons.arrow_forward_rounded, color: AppColors.textMuted, size: 20),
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
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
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
  final XFile? coverImageFile;
  final PostCategory category;

  const _ArticlePreview({
    required this.title,
    required this.content,
    this.coverImageUrl,
    this.coverImageFile,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (coverImageFile != null || coverImageUrl != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: coverImageFile != null
                  ? Image.file(
                      File(coverImageFile!.path),
                      fit: BoxFit.cover,
                    )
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
      ],
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.1),
      child: Center(
        child: Icon(category.icon, size: 48, color: AppColors.primary.withValues(alpha: 0.5)),
      ),
    );
  }
}