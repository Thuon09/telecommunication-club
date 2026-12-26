import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/academic.dart';
import '../services/academic_service.dart';
import '../theme.dart';

/// Shared frame for every curriculum editor dialog: an optional inline error
/// banner, a scrollable body and Cancel / Save actions with a busy spinner.
class _EditorDialogFrame extends StatelessWidget {
  const _EditorDialogFrame({
    required this.title,
    required this.subtitle,
    required this.children,
    required this.saving,
    required this.error,
    required this.onCancel,
    required this.onSave,
    this.saveLabel = 'Save',
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool saving;
  final String? error;
  final VoidCallback onCancel;
  final VoidCallback onSave;
  final String saveLabel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: saving ? null : onCancel,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.danger,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          error!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: saving ? null : onCancel,
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: saving ? null : onSave,
                    icon: saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: Text(saving ? 'Saving...' : saveLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration(
  String label, {
  String? hint,
  String? helper,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    helperMaxLines: 3,
    border: const OutlineInputBorder(),
    alignLabelWithHint: true,
  );
}

List<String> _splitLines(String raw) {
  return raw
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
}

int? _parseOptionalInt(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  return int.tryParse(text);
}

// ============================================================================
// ACADEMIC YEAR
// ============================================================================

Future<AcademicYear?> showYearEditorDialog(
  BuildContext context, {
  AcademicYear? year,
}) {
  return showDialog<AcademicYear>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _YearEditorDialog(year: year),
  );
}

class _YearEditorDialog extends StatefulWidget {
  const _YearEditorDialog({this.year});

  final AcademicYear? year;

  @override
  State<_YearEditorDialog> createState() => _YearEditorDialogState();
}

class _YearEditorDialogState extends State<_YearEditorDialog> {
  late final TextEditingController _numberController;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _orderController;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.year != null;

  @override
  void initState() {
    super.initState();
    final year = widget.year;
    _numberController = TextEditingController(
      text: year?.yearNumber.toString() ?? '',
    );
    _titleController = TextEditingController(text: year?.title ?? '');
    _descriptionController = TextEditingController(
      text: year?.description ?? '',
    );
    _orderController = TextEditingController(
      text: year?.displayOrder.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _numberController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final number = int.tryParse(_numberController.text.trim());
    if (number == null || number < 1 || number > 5) {
      setState(() => _error = 'Year number must be a whole number from 1 to 5.');
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a title for the academic year.');
      return;
    }
    final orderRaw = _orderController.text.trim();
    final order = _parseOptionalInt(orderRaw);
    if (orderRaw.isNotEmpty && order == null) {
      setState(() => _error = 'Display order must be a whole number.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final service = context.read<AcademicService>();
    final existing = widget.year;

    if (existing == null) {
      final created = await service.createYear(
        yearNumber: number,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        displayOrder: order,
      );
      if (!mounted) return;
      if (created != null) {
        Navigator.of(context).pop(created);
      } else {
        setState(() {
          _saving = false;
          _error = service.errorMessage ?? 'Failed to create academic year.';
        });
      }
      return;
    }

    final updated = existing.copyWith(
      yearNumber: number,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      displayOrder: order ?? existing.displayOrder,
    );
    final ok = await service.updateYear(updated);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(updated);
    } else {
      setState(() {
        _saving = false;
        _error = service.errorMessage ?? 'Failed to update academic year.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorDialogFrame(
      title: _isEdit ? 'Edit Academic Year' : 'Add Academic Year',
      subtitle: _isEdit
          ? 'Update this year\'s details. Existing semesters are kept.'
          : 'Years group the curriculum (normally Year 1 to Year 5).',
      saving: _saving,
      error: _error,
      onCancel: () => Navigator.of(context).pop(),
      onSave: _save,
      saveLabel: _isEdit ? 'Save Changes' : 'Create Year',
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _numberController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration('Year number', hint: '1 - 5'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _orderController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(
                  'Display order',
                  hint: 'Optional',
                  helper: 'Defaults to the year number',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _titleController,
          decoration: _fieldDecoration(
            'Title *',
            hint: 'e.g. Year 1 - Foundation Studies',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descriptionController,
          maxLines: 3,
          decoration: _fieldDecoration(
            'Description',
            hint: 'What students focus on during this year',
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SEMESTER
// ============================================================================

Future<Semester?> showSemesterEditorDialog(
  BuildContext context, {
  required String yearId,
  Semester? semester,
}) {
  return showDialog<Semester>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SemesterEditorDialog(yearId: yearId, semester: semester),
  );
}

class _SemesterEditorDialog extends StatefulWidget {
  const _SemesterEditorDialog({required this.yearId, this.semester});

  final String yearId;
  final Semester? semester;

  @override
  State<_SemesterEditorDialog> createState() => _SemesterEditorDialogState();
}

class _SemesterEditorDialogState extends State<_SemesterEditorDialog> {
  late final TextEditingController _numberController;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _orderController;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.semester != null;

  @override
  void initState() {
    super.initState();
    final semester = widget.semester;
    _numberController = TextEditingController(
      text: semester?.semesterNumber.toString() ?? '',
    );
    _titleController = TextEditingController(text: semester?.title ?? '');
    _descriptionController = TextEditingController(
      text: semester?.description ?? '',
    );
    _orderController = TextEditingController(
      text: semester?.displayOrder.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _numberController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final number = int.tryParse(_numberController.text.trim());
    if (number == null || number < 1 || number > 4) {
      setState(() => _error = 'Semester number must be a whole number (1 or 2).');
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a title for the semester.');
      return;
    }
    final orderRaw = _orderController.text.trim();
    final order = _parseOptionalInt(orderRaw);
    if (orderRaw.isNotEmpty && order == null) {
      setState(() => _error = 'Display order must be a whole number.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final service = context.read<AcademicService>();
    final existing = widget.semester;
    final semester = existing == null
        ? Semester(
            academicYearId: widget.yearId,
            semesterNumber: number,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            displayOrder: order ?? number,
          )
        : existing.copyWith(
            semesterNumber: number,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            displayOrder: order ?? existing.displayOrder,
          );

    if (existing == null) {
      final created = await service.createSemester(semester);
      if (!mounted) return;
      if (created != null) {
        Navigator.of(context).pop(created);
      } else {
        setState(() {
          _saving = false;
          _error = service.errorMessage ?? 'Failed to create semester.';
        });
      }
      return;
    }

    final ok = await service.updateSemester(semester);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(semester);
    } else {
      setState(() {
        _saving = false;
        _error = service.errorMessage ?? 'Failed to update semester.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorDialogFrame(
      title: _isEdit ? 'Edit Semester' : 'Add Semester',
      subtitle: _isEdit
          ? 'Update this semester\'s details. Existing subjects are kept.'
          : 'Semesters divide an academic year (usually Semester 1 and 2).',
      saving: _saving,
      error: _error,
      onCancel: () => Navigator.of(context).pop(),
      onSave: _save,
      saveLabel: _isEdit ? 'Save Changes' : 'Create Semester',
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _numberController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration('Semester number', hint: '1 or 2'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _orderController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(
                  'Display order',
                  hint: 'Optional',
                  helper: 'Defaults to the semester number',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _titleController,
          decoration: _fieldDecoration('Title *', hint: 'e.g. Semester 1'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descriptionController,
          maxLines: 3,
          decoration: _fieldDecoration('Description', hint: 'Optional summary'),
        ),
      ],
    );
  }
}

// ============================================================================
// SUBJECT
// ============================================================================

Future<Subject?> showSubjectEditorDialog(
  BuildContext context, {
  required String semesterId,
  Subject? subject,
}) {
  return showDialog<Subject>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SubjectEditorDialog(
      semesterId: semesterId,
      subject: subject,
    ),
  );
}

class _SubjectEditorDialog extends StatefulWidget {
  const _SubjectEditorDialog({required this.semesterId, this.subject});

  final String semesterId;
  final Subject? subject;

  @override
  State<_SubjectEditorDialog> createState() => _SubjectEditorDialogState();
}

class _SubjectEditorDialogState extends State<_SubjectEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _codeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _professorController;
  late final TextEditingController _objectivesController;
  late final TextEditingController _iconController;
  late final TextEditingController _orderController;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.subject != null;

  @override
  void initState() {
    super.initState();
    final subject = widget.subject;
    _titleController = TextEditingController(text: subject?.title ?? '');
    _codeController = TextEditingController(text: subject?.code ?? '');
    _descriptionController = TextEditingController(
      text: subject?.description ?? '',
    );
    _professorController = TextEditingController(
      text: subject?.professorName ?? '',
    );
    _objectivesController = TextEditingController(
      text: (subject?.learningObjectives ?? const []).join('\n'),
    );
    _iconController = TextEditingController(text: subject?.icon ?? '');
    _orderController = TextEditingController(
      text: subject?.displayOrder.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _codeController.dispose();
    _descriptionController.dispose();
    _professorController.dispose();
    _objectivesController.dispose();
    _iconController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  String? _nullable(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a title for the subject.');
      return;
    }
    final orderRaw = _orderController.text.trim();
    final order = _parseOptionalInt(orderRaw);
    if (orderRaw.isNotEmpty && order == null) {
      setState(() => _error = 'Display order must be a whole number.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final service = context.read<AcademicService>();
    final existing = widget.subject;
    final subject = existing == null
        ? Subject(
            semesterId: widget.semesterId,
            code: _nullable(_codeController.text),
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            professorName: _nullable(_professorController.text),
            learningObjectives: _splitLines(_objectivesController.text),
            icon: _nullable(_iconController.text),
            displayOrder: order ?? 0,
          )
        : existing.copyWith(
            code: _nullable(_codeController.text),
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            professorName: _nullable(_professorController.text),
            learningObjectives: _splitLines(_objectivesController.text),
            icon: _nullable(_iconController.text),
            displayOrder: order ?? existing.displayOrder,
          );

    if (existing == null) {
      final created = await service.createSubject(subject);
      if (!mounted) return;
      if (created != null) {
        Navigator.of(context).pop(created);
      } else {
        setState(() {
          _saving = false;
          _error = service.errorMessage ?? 'Failed to create subject.';
        });
      }
      return;
    }

    final ok = await service.updateSubject(subject);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(subject);
    } else {
      setState(() {
        _saving = false;
        _error = service.errorMessage ?? 'Failed to update subject.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorDialogFrame(
      title: _isEdit ? 'Edit Subject' : 'Add Subject',
      subtitle: _isEdit
          ? 'Update subject details. Chapters and lessons are kept.'
          : 'Add a subject to this semester.',
      saving: _saving,
      error: _error,
      onCancel: () => Navigator.of(context).pop(),
      onSave: _save,
      saveLabel: _isEdit ? 'Save Changes' : 'Create Subject',
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: _titleController,
                decoration: _fieldDecoration(
                  'Title *',
                  hint: 'e.g. Engineering Mathematics I',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _codeController,
                decoration: _fieldDecoration('Code', hint: 'e.g. MATH101'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descriptionController,
          maxLines: 3,
          decoration: _fieldDecoration(
            'Description',
            hint: 'Short summary of the subject',
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: _professorController,
                decoration: _fieldDecoration('Professor', hint: 'Optional'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _orderController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(
                  'Display order',
                  hint: 'Optional',
                  helper: 'Lower numbers appear first',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _iconController,
          decoration: _fieldDecoration(
            'Icon name',
            hint: 'wifi, router, satellite, cable, code...',
            helper:
                'One of: wifi, router, satellite, cable, code, science, functions, developer_board, engineering, work',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _objectivesController,
          maxLines: 4,
          decoration: _fieldDecoration(
            'Learning objectives',
            hint: 'One objective per line',
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// CHAPTER
// ============================================================================

Future<Chapter?> showChapterEditorDialog(
  BuildContext context, {
  required String subjectId,
  Chapter? chapter,
}) {
  return showDialog<Chapter>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _ChapterEditorDialog(subjectId: subjectId, chapter: chapter),
  );
}

class _ChapterEditorDialog extends StatefulWidget {
  const _ChapterEditorDialog({required this.subjectId, this.chapter});

  final String subjectId;
  final Chapter? chapter;

  @override
  State<_ChapterEditorDialog> createState() => _ChapterEditorDialogState();
}

class _ChapterEditorDialogState extends State<_ChapterEditorDialog> {
  late final TextEditingController _numberController;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _objectivesController;
  late final TextEditingController _orderController;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.chapter != null;

  @override
  void initState() {
    super.initState();
    final chapter = widget.chapter;
    _numberController = TextEditingController(
      text: chapter?.chapterNumber.toString() ?? '',
    );
    _titleController = TextEditingController(text: chapter?.title ?? '');
    _descriptionController = TextEditingController(
      text: chapter?.description ?? '',
    );
    _objectivesController = TextEditingController(
      text: (chapter?.learningObjectives ?? const []).join('\n'),
    );
    _orderController = TextEditingController(
      text: chapter?.displayOrder.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _numberController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _objectivesController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final number = int.tryParse(_numberController.text.trim());
    if (number == null || number < 1) {
      setState(() => _error = 'Chapter number must be a positive whole number.');
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a title for the chapter.');
      return;
    }
    final orderRaw = _orderController.text.trim();
    final order = _parseOptionalInt(orderRaw);
    if (orderRaw.isNotEmpty && order == null) {
      setState(() => _error = 'Display order must be a whole number.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final service = context.read<AcademicService>();
    final existing = widget.chapter;
    final chapter = existing == null
        ? Chapter(
            subjectId: widget.subjectId,
            chapterNumber: number,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            learningObjectives: _splitLines(_objectivesController.text),
            displayOrder: order ?? number,
          )
        : existing.copyWith(
            chapterNumber: number,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            learningObjectives: _splitLines(_objectivesController.text),
            displayOrder: order ?? existing.displayOrder,
          );

    if (existing == null) {
      final created = await service.createChapter(chapter);
      if (!mounted) return;
      if (created != null) {
        Navigator.of(context).pop(created);
      } else {
        setState(() {
          _saving = false;
          _error = service.errorMessage ?? 'Failed to create chapter.';
        });
      }
      return;
    }

    final ok = await service.updateChapter(chapter);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(chapter);
    } else {
      setState(() {
        _saving = false;
        _error = service.errorMessage ?? 'Failed to update chapter.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorDialogFrame(
      title: _isEdit ? 'Edit Chapter' : 'Add Chapter',
      subtitle: _isEdit
          ? 'Update this chapter. Its lessons are kept.'
          : 'Create a chapter in this subject. You can add lessons next.',
      saving: _saving,
      error: _error,
      onCancel: () => Navigator.of(context).pop(),
      onSave: _save,
      saveLabel: _isEdit ? 'Save Changes' : 'Create Chapter',
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _numberController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration('Chapter number', hint: '1, 2, 3...'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _orderController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(
                  'Display order',
                  hint: 'Optional',
                  helper: 'Defaults to the chapter number',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _titleController,
          decoration: _fieldDecoration(
            'Title *',
            hint: 'e.g. Network Fundamentals',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descriptionController,
          maxLines: 3,
          decoration: _fieldDecoration(
            'Description',
            hint: 'Short summary shown at the top of the chapter',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _objectivesController,
          maxLines: 3,
          decoration: _fieldDecoration(
            'Learning objectives',
            hint: 'One objective per line',
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// LESSON
// ============================================================================

Future<Lesson?> showLessonEditorDialog(
  BuildContext context, {
  required String chapterId,
  Lesson? lesson,
}) {
  return showDialog<Lesson>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _LessonEditorDialog(chapterId: chapterId, lesson: lesson),
  );
}

class _LessonEditorDialog extends StatefulWidget {
  const _LessonEditorDialog({required this.chapterId, this.lesson});

  final String chapterId;
  final Lesson? lesson;

  @override
  State<_LessonEditorDialog> createState() => _LessonEditorDialogState();
}

class _LessonEditorDialogState extends State<_LessonEditorDialog> {
  late final TextEditingController _numberController;
  late final TextEditingController _titleController;
  late final TextEditingController _introductionController;
  late final TextEditingController _contentController;
  late final TextEditingController _practiceController;
  late final TextEditingController _durationController;
  late final TextEditingController _orderController;
  late final TextEditingController _equationsController;
  late final TextEditingController _videoUrlsController;
  late final TextEditingController _referencesController;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.lesson != null;

  @override
  void initState() {
    super.initState();
    final lesson = widget.lesson;
    _numberController = TextEditingController(
      text: lesson?.lessonNumber.toString() ?? '',
    );
    _titleController = TextEditingController(text: lesson?.title ?? '');
    _introductionController = TextEditingController(
      text: lesson?.introduction ?? '',
    );
    _contentController = TextEditingController(text: lesson?.content ?? '');
    _practiceController = TextEditingController(
      text: lesson?.practiceExercises ?? '',
    );
    _durationController = TextEditingController(
      text: lesson?.estimatedDurationMinutes?.toString() ?? '',
    );
    _orderController = TextEditingController(
      text: lesson?.displayOrder.toString() ?? '',
    );
    _equationsController = TextEditingController(
      text: (lesson?.equations ?? const []).join('\n'),
    );
    _videoUrlsController = TextEditingController(
      text: (lesson?.videoUrls ?? const []).join('\n'),
    );
    _referencesController = TextEditingController(
      text: (lesson?.references ?? const []).join('\n'),
    );
  }

  @override
  void dispose() {
    _numberController.dispose();
    _titleController.dispose();
    _introductionController.dispose();
    _contentController.dispose();
    _practiceController.dispose();
    _durationController.dispose();
    _orderController.dispose();
    _equationsController.dispose();
    _videoUrlsController.dispose();
    _referencesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final number = int.tryParse(_numberController.text.trim());
    if (number == null || number < 1) {
      setState(() => _error = 'Lesson number must be a positive whole number.');
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a title for the lesson.');
      return;
    }
    if (_contentController.text.trim().isEmpty) {
      setState(() => _error = 'Please write the lesson content.');
      return;
    }
    final durationRaw = _durationController.text.trim();
    final duration = _parseOptionalInt(durationRaw);
    if (durationRaw.isNotEmpty && (duration == null || duration < 1)) {
      setState(() => _error = 'Estimated duration must be a positive number of minutes.');
      return;
    }
    final orderRaw = _orderController.text.trim();
    final order = _parseOptionalInt(orderRaw);
    if (orderRaw.isNotEmpty && order == null) {
      setState(() => _error = 'Display order must be a whole number.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final service = context.read<AcademicService>();
    final existing = widget.lesson;
    final lesson = existing == null
        ? Lesson(
            chapterId: widget.chapterId,
            lessonNumber: number,
            title: _titleController.text.trim(),
            introduction: _introductionController.text.trim(),
            content: _contentController.text.trim(),
            equations: _splitLines(_equationsController.text),
            videoUrls: _splitLines(_videoUrlsController.text),
            practiceExercises: _practiceController.text.trim(),
            references: _splitLines(_referencesController.text),
            estimatedDurationMinutes: duration,
            displayOrder: order ?? number,
          )
        : existing.copyWith(
            lessonNumber: number,
            title: _titleController.text.trim(),
            introduction: _introductionController.text.trim(),
            content: _contentController.text.trim(),
            equations: _splitLines(_equationsController.text),
            videoUrls: _splitLines(_videoUrlsController.text),
            practiceExercises: _practiceController.text.trim(),
            references: _splitLines(_referencesController.text),
            estimatedDurationMinutes: duration,
            displayOrder: order ?? existing.displayOrder,
          );

    if (existing == null) {
      final created = await service.createLesson(lesson);
      if (!mounted) return;
      if (created != null) {
        Navigator.of(context).pop(created);
      } else {
        setState(() {
          _saving = false;
          _error = service.errorMessage ?? 'Failed to create lesson.';
        });
      }
      return;
    }

    final ok = await service.updateLesson(lesson);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(lesson);
    } else {
      setState(() {
        _saving = false;
        _error = service.errorMessage ?? 'Failed to update lesson.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EditorDialogFrame(
      title: _isEdit ? 'Edit Lesson' : 'Add Lesson',
      subtitle: _isEdit
          ? 'Update this lesson. Attached files and images are kept.'
          : 'Create a lesson in this chapter.',
      saving: _saving,
      error: _error,
      onCancel: () => Navigator.of(context).pop(),
      onSave: _save,
      saveLabel: _isEdit ? 'Save Changes' : 'Create Lesson',
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _numberController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration('Lesson number', hint: '1, 2, 3...'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _orderController,
                keyboardType: TextInputType.number,
                decoration: _fieldDecoration(
                  'Display order',
                  hint: 'Optional',
                  helper: 'Defaults to the lesson number',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _titleController,
          decoration: _fieldDecoration(
            'Title *',
            hint: 'e.g. Introduction to Network Topologies',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _introductionController,
          maxLines: 3,
          decoration: _fieldDecoration(
            'Introduction',
            hint: 'Short overview shown before the main content',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _contentController,
          maxLines: 10,
          minLines: 6,
          decoration: _fieldDecoration(
            'Content *',
            hint: 'Write the lesson explanation, examples and steps...',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _practiceController,
          maxLines: 4,
          decoration: _fieldDecoration(
            'Practice exercises',
            hint: 'Tasks or questions for students to try',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _durationController,
          keyboardType: TextInputType.number,
          decoration: _fieldDecoration(
            'Estimated duration (minutes)',
            hint: 'Optional',
            helper: 'How long students should take on this lesson',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _equationsController,
          maxLines: 3,
          decoration: _fieldDecoration(
            'Equations',
            hint: 'One LaTeX equation per line',
            helper: 'Optional. Example: E = mc^2',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _videoUrlsController,
          maxLines: 3,
          decoration: _fieldDecoration(
            'Video URLs',
            hint: 'https://... (one per line)',
            helper: 'Optional. YouTube or other video links',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _referencesController,
          maxLines: 3,
          decoration: _fieldDecoration(
            'References',
            hint: 'One reference per line',
            helper: 'Optional. Books, standards or websites',
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// DELETE CONFIRMATION
// ============================================================================

Future<bool> showDeleteConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Delete',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          icon: const Icon(Icons.delete_outline_rounded, size: 18),
          label: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
