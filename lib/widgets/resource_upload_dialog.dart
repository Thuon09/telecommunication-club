import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/resource.dart';
import '../services/academic_service.dart';
import '../services/resource_service.dart';
import '../theme.dart';
import '../utils/navigation.dart';

/// Opens a dialog that lets an engineer/admin upload a PDF, PPTX, etc. to the
/// Supabase `resources` bucket and link it to a subject, chapter or lesson.
Future<void> showResourceUploadDialog(
  BuildContext context, {
  String? subjectId,
  String? chapterId,
  String? lessonId,
  String? contextLabel,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => ResourceUploadDialog(
      subjectId: subjectId,
      chapterId: chapterId,
      lessonId: lessonId,
      contextLabel: contextLabel,
    ),
  );
}

class ResourceUploadDialog extends StatefulWidget {
  const ResourceUploadDialog({
    super.key,
    this.subjectId,
    this.chapterId,
    this.lessonId,
    this.contextLabel,
  });

  final String? subjectId;
  final String? chapterId;
  final String? lessonId;
  final String? contextLabel;

  @override
  State<ResourceUploadDialog> createState() => _ResourceUploadDialogState();
}

class _ResourceUploadDialogState extends State<ResourceUploadDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  ResourceType _type = ResourceType.presentation;
  String? _subjectId;
  String? _validationError;
  bool _busy = false;

  static const _uploadTypes = <ResourceType>[
    ResourceType.presentation,
    ResourceType.pdf,
    ResourceType.lectureNotes,
    ResourceType.exercise,
    ResourceType.solution,
    ResourceType.image,
    ResourceType.diagram,
    ResourceType.video,
    ResourceType.codeExample,
    ResourceType.projectDocument,
  ];

  @override
  void initState() {
    super.initState();
    if (widget.subjectId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final academic = context.read<AcademicService>();
        if (academic.catalogue.isEmpty && !academic.isLoading) {
          academic.loadCatalogue();
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _validationError = 'Please enter a title.');
      return;
    }

    final subjectId = widget.subjectId ?? _subjectId;
    if (widget.subjectId == null && (subjectId == null || subjectId.isEmpty)) {
      setState(
        () => _validationError = 'Please choose a subject for this resource.',
      );
      return;
    }

    setState(() {
      _busy = true;
      _validationError = null;
    });

    final service = context.read<ResourceService>();
    final resource = await service.uploadResource(
      title: title,
      description: _descriptionController.text.trim(),
      resourceType: _type,
      subjectId: subjectId,
      chapterId: widget.chapterId,
      lessonId: widget.lessonId,
    );

    if (!mounted) return;
    setState(() => _busy = false);

    if (resource != null) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(successSnackBar('Uploaded "${resource.title}"'));
    } else if (service.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(errorSnackBar(service.errorMessage!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.contextLabel?.trim();
    final target = label == null || label.isEmpty
        ? 'the resource library'
        : label;
    final needsSubjectPicker = widget.subjectId == null;
    final academic = needsSubjectPicker
        ? context.watch<AcademicService>()
        : null;
    final subjects = academic?.catalogue ?? const [];

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Upload slides or PDF'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                needsSubjectPicker
                    ? 'Choose the subject this resource belongs to. The file is uploaded to the Supabase "resources" bucket.'
                    : 'The file is uploaded to the Supabase "resources" bucket and linked automatically to $target.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _titleController,
                enabled: !_busy,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g. Chapter 1 - Logic (slides)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (needsSubjectPicker) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _subjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    border: OutlineInputBorder(),
                  ),
                  hint: Text(
                    subjects.isEmpty
                        ? (academic?.isLoading == true
                              ? 'Loading subjects...'
                              : 'No subjects available')
                        : 'Select a subject',
                  ),
                  items: [
                    for (final listing in subjects)
                      DropdownMenuItem<String>(
                        value: listing.subject.id,
                        child: Text(
                          listing.subject.code?.isNotEmpty == true
                              ? '${listing.subject.code} · ${listing.subject.title}'
                              : listing.subject.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) {
                          setState(() {
                            _subjectId = value;
                            if (_validationError != null) {
                              _validationError = null;
                            }
                          });
                        },
                ),
              ],
              const SizedBox(height: 14),
              DropdownButtonFormField<ResourceType>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Resource type',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final type in _uploadTypes)
                    DropdownMenuItem(
                      value: type,
                      child: Row(
                        children: [
                          Icon(type.icon, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(type.displayName),
                        ],
                      ),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null) setState(() => _type = value);
                      },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _descriptionController,
                enabled: !_busy,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Supported files: PDF, PPT/PPTX, lecture notes (PDF/DOC/TXT), images and ZIP. PDF and Office files can be selected from your computer after you press Upload.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
              if (_validationError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _validationError!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _submit,
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.upload_file_rounded, size: 18),
          label: Text(_busy ? 'Uploading...' : 'Choose file & upload'),
        ),
      ],
    );
  }
}
