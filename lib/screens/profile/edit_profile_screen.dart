import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/user_profile.dart';
import '../../../services/auth_service.dart';
import '../../../theme.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/buttons.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final _professionalStatusController = TextEditingController();
  int? _selectedAcademicYear;
  XFile? _avatarFile;
  String? _avatarUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    _professionalStatusController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final authService = context.read<AuthService>();
    if (authService.currentUser != null) {
      final profile = await authService.getUserProfile(
        authService.currentUser!.id,
      );
      if (profile != null && mounted) {
        setState(() {
          _fullNameController.text = profile.fullName ?? '';
          _usernameController.text = profile.username ?? '';
          _bioController.text = profile.bio ?? '';
          _professionalStatusController.text = profile.professionalStatus ?? '';
          _selectedAcademicYear = profile.academicYear;
          _avatarUrl = profile.avatarUrl;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        if (!authService.isAuthenticated) {
          return SiteScaffold(
            currentPath: '/edit-profile',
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
                          'Please sign in to edit your profile',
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

        return SiteScaffold(
          currentPath: '/edit-profile',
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
                          Icons.person_outline_rounded,
                          size: 32,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Edit Profile',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Update your profile information and preferences',
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 32),

                    // Form
                    Form(
                      key: _formKey,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isMobile = constraints.maxWidth < 1024;

                          if (isMobile) {
                            return _buildMobileForm(context, user);
                          }
                          return _buildDesktopForm(context, user);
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

  Widget _buildMobileForm(BuildContext context, UserProfile user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildAvatarSection(context, user),
        const SizedBox(height: 24),
        _buildMainFields(context, user),
        const SizedBox(height: 24),
        _buildActionButtons(context),
      ],
    );
  }

  Widget _buildDesktopForm(BuildContext context, UserProfile user) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: _buildAvatarSection(context, user)),
        const SizedBox(width: 32),
        Expanded(
          flex: 3,
          child: Column(
            children: [
              _buildMainFields(context, user),
              const SizedBox(height: 24),
              _buildActionButtons(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarSection(BuildContext context, UserProfile user) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Text(
            'Profile Photo',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),

          Stack(
            children: [
              CircleAvatar(
                radius: 70,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: _avatarFile != null
                    ? FileImage(File(_avatarFile!.path))
                    : _avatarUrl != null
                    ? NetworkImage(_avatarUrl!)
                    : null,
                child: _avatarFile == null && _avatarUrl == null
                    ? Text(
                        user.initials,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 42,
                        ),
                      )
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _pickAvatar,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Text(
            'Click to change photo',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            'JPG, PNG up to 5MB. Recommended: 400x400px',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textMuted),
          ),

          if (_avatarFile != null ||
              (_avatarUrl != null && _avatarUrl != user.avatarUrl)) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Remove photo'),
              onPressed: () => setState(() {
                _avatarFile = null;
                _avatarUrl = null;
              }),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            ),
          ],

          const SizedBox(height: 32),
          Divider(color: AppColors.border),
          const SizedBox(height: 24),

          // Role display
          Text(
            'Account Type',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _RoleDisplayCard(role: user.role),
        ],
      ),
    );
  }

  Widget _RoleDisplayCard({required UserRole role}) {
    Color color;
    IconData icon;
    String label;
    String description;

    switch (role) {
      case UserRole.admin:
        color = Colors.red;
        icon = Icons.shield_rounded;
        label = 'Administrator';
        description = 'Full access to all features and admin panel';
        break;
      case UserRole.engineer:
        color = Colors.green;
        icon = Icons.engineering_rounded;
        label = 'Engineer';
        description = 'Can publish articles and upload resources';
        break;
      case UserRole.student:
        color = AppColors.primary;
        icon = Icons.school_rounded;
        label = 'Student';
        description = 'Access to learning materials and community';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainFields(BuildContext context, UserProfile user) {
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
          // Basic Info
          Text(
            'Basic Information',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),

          // Full Name
          TextFormField(
            controller: _fullNameController,
            decoration: InputDecoration(
              labelText: 'Full Name',
              hintText: 'Enter your full name',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
              prefixIcon: Icon(
                Icons.person_outline_rounded,
                color: AppColors.textMuted,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your full name';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),

          // Username
          TextFormField(
            controller: _usernameController,
            decoration: InputDecoration(
              labelText: 'Username',
              hintText: 'Choose a unique username',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
              prefixIcon: Icon(
                Icons.alternate_email_rounded,
                color: AppColors.textMuted,
              ),
              helperText: '3-30 characters, letters, numbers, underscores only',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a username';
              }
              if (value.trim().length < 3) {
                return 'Username must be at least 3 characters';
              }
              if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
                return 'Username can only contain letters, numbers, and underscores';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),

          // Bio
          TextFormField(
            controller: _bioController,
            decoration: InputDecoration(
              labelText: 'Bio',
              hintText: 'Tell the community about yourself...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
              alignLabelWithHint: true,
              prefixIcon: Padding(
                padding: const EdgeInsets.only(bottom: 60),
                child: Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.textMuted,
                ),
              ),
              helperText: 'Max 500 characters',
            ),
            maxLines: 5,
            minLines: 3,
            maxLength: 500,
            validator: (value) {
              if (value != null && value.length > 500) {
                return 'Bio must be 500 characters or less';
              }
              return null;
            },
          ),
          const SizedBox(height: 32),

          // Academic/Professional Info
          Text(
            user.isStudent
                ? 'Academic Information'
                : 'Professional Information',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),

          if (user.isStudent) ...[
            // Academic Year
            DropdownButtonFormField<int?>(
              initialValue: _selectedAcademicYear,
              decoration: InputDecoration(
                labelText: 'Academic Year',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.primary, width: 2),
                ),
                prefixIcon: Icon(
                  Icons.school_rounded,
                  color: AppColors.textMuted,
                ),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Not specified'),
                ),
                ...List.generate(5, (index) => index + 1).map((year) {
                  return DropdownMenuItem<int?>(
                    value: year,
                    child: Text('Year $year'),
                  );
                }),
              ],
              onChanged: (value) =>
                  setState(() => _selectedAcademicYear = value),
            ),
            const SizedBox(height: 20),
          ] else ...[
            // Professional Status
            TextFormField(
              controller: _professionalStatusController,
              decoration: InputDecoration(
                labelText: 'Professional Status',
                hintText: 'e.g., RF Engineer at Company, PhD Student, etc.',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.primary, width: 2),
                ),
                prefixIcon: Icon(
                  Icons.work_outline_rounded,
                  color: AppColors.textMuted,
                ),
              ),
              maxLength: 200,
            ),
            const SizedBox(height: 20),
          ],

          // Email (read-only)
          Text(
            'Email (cannot be changed here)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.email_outlined, color: AppColors.textMuted),
                const SizedBox(width: 12),
                Text(
                  user.email,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'To change your email, go to Account Settings',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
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
          child: FilledButton(
            onPressed: _isLoading ? null : _saveProfile,
            style: FilledButton.styleFrom(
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
                : const Text('Save Changes'),
          ),
        ),
      ],
    );
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (picked != null) {
      setState(() => _avatarFile = picked);
      // TODO: Upload to Supabase Storage
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authService = context.read<AuthService>();
      final success = await authService.updateProfile(
        fullName: _fullNameController.text.trim(),
        username: _usernameController.text.trim(),
        bio: _bioController.text.trim().isEmpty
            ? null
            : _bioController.text.trim(),
        academicYear: _selectedAcademicYear,
        professionalStatus: _professionalStatusController.text.trim().isEmpty
            ? null
            : _professionalStatusController.text.trim(),
        avatarFile: _avatarFile,
      );

      if (success.success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile updated successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authService.errorMessage ?? 'Failed to update profile',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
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
