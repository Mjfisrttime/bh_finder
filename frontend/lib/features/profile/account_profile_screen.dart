import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/models/user_model.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';

/// Shared Account Profile & Security screen for authenticated Owner and Admin
/// portal users (`/owner/profile` and `/admin/profile`).
class AccountProfileScreen extends ConsumerStatefulWidget {
  const AccountProfileScreen({super.key});

  @override
  ConsumerState<AccountProfileScreen> createState() =>
      _AccountProfileScreenState();
}

class _AccountProfileScreenState extends ConsumerState<AccountProfileScreen> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phoneRegex = RegExp(
    r'^(?=(?:.*\d){7,})[0-9+\- ()]{7,20}$',
  );

  // Card 01: Personal Information state
  final GlobalKey<FormState> _profileFormKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  UserModel? _syncedUser;
  bool _profileHasSubmitted = false;
  bool _isSavingProfile = false;
  String? _profileError;
  String? _profileSuccessMessage;
  Map<String, List<String>> _profileFieldErrors =
      const <String, List<String>>{};

  // Card 02: Change Password state
  final GlobalKey<FormState> _passwordFormKey = GlobalKey<FormState>();
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  bool _passwordHasSubmitted = false;
  bool _isSavingPassword = false;
  String? _passwordError;
  String? _passwordSuccessMessage;
  Map<String, List<String>> _passwordFieldErrors =
      const <String, List<String>>{};

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    if (user != null) {
      _applyUserToControllers(user);
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _applyUserToControllers(UserModel user) {
    _fullNameController.text = user.fullName;
    _emailController.text = user.email;
    _phoneController.text = user.phone ?? '';
    _syncedUser = user;
  }

  bool _hasProfileChangesAgainst(UserModel baseline) {
    final currentName = _fullNameController.text.trim();
    final currentEmail = _emailController.text.trim();
    final currentPhone = _phoneController.text.trim();
    final savedPhone = (baseline.phone ?? '').trim();

    return currentName != baseline.fullName.trim() ||
        currentEmail != baseline.email.trim() ||
        currentPhone != savedPhone;
  }

  void _syncControllersIfSafe(UserModel? incomingUser) {
    if (incomingUser == null) return;
    final previousSynced = _syncedUser;

    if (previousSynced == null) {
      _applyUserToControllers(incomingUser);
      return;
    }

    if (previousSynced == incomingUser) return;

    final isDifferentAccount = previousSynced.id != incomingUser.id;
    final userIsEditing = _hasProfileChangesAgainst(previousSynced);

    if (isDifferentAccount || !userIsEditing) {
      _applyUserToControllers(incomingUser);
      if (isDifferentAccount) {
        _profileHasSubmitted = false;
        _profileError = null;
        _profileSuccessMessage = null;
        _profileFieldErrors = const <String, List<String>>{};
      }
    }
  }

  String? _profileServerError(String field) {
    final list = _profileFieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  String? _passwordServerError(String field) {
    final list = _passwordFieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  void _clearProfileFieldError(String field) {
    setState(() {
      if (_profileFieldErrors.containsKey(field)) {
        final next = Map<String, List<String>>.from(_profileFieldErrors);
        next.remove(field);
        _profileFieldErrors = next;
      }
      _profileSuccessMessage = null;
      if (_profileFieldErrors.isEmpty) {
        _profileError = null;
      }
    });
  }

  void _clearPasswordFieldError(String field, {List<String> alsoClear = const <String>[]}) {
    final keysToClear = <String>[field, ...alsoClear];
    final hasAnyFieldError = keysToClear.any(_passwordFieldErrors.containsKey);
    if (hasAnyFieldError ||
        _passwordSuccessMessage != null ||
        _passwordError != null) {
      setState(() {
        if (hasAnyFieldError) {
          final next = Map<String, List<String>>.from(_passwordFieldErrors);
          for (final key in keysToClear) {
            next.remove(key);
          }
          _passwordFieldErrors = next;
        }
        _passwordSuccessMessage = null;
        if (_passwordFieldErrors.isEmpty) {
          _passwordError = null;
        }
      });
    }
  }

  void _resetProfileForm(UserModel user) {
    _profileFormKey.currentState?.reset();
    _fullNameController.text = user.fullName;
    _emailController.text = user.email;
    _phoneController.text = user.phone ?? '';
    setState(() {
      _profileHasSubmitted = false;
      _profileError = null;
      _profileSuccessMessage = null;
      _profileFieldErrors = const <String, List<String>>{};
      _syncedUser = user;
    });
  }

  Future<void> _handleSaveProfile() async {
    setState(() {
      _profileHasSubmitted = true;
      _profileError = null;
      _profileSuccessMessage = null;
      _profileFieldErrors = const <String, List<String>>{};
    });

    if (!(_profileFormKey.currentState?.validate() ?? false)) return;

    final phone = _phoneController.text.trim();
    setState(() => _isSavingProfile = true);

    try {
      final updatedUser = await ref.read(authProvider.notifier).updateProfile(
            fullName: _fullNameController.text.trim(),
            email: _emailController.text.trim(),
            phone: phone.isEmpty ? null : phone,
          );

      if (!mounted) return;
      _fullNameController.text = updatedUser.fullName;
      _emailController.text = updatedUser.email;
      _phoneController.text = updatedUser.phone ?? '';

      setState(() {
        _syncedUser = updatedUser;
        _isSavingProfile = false;
        _profileHasSubmitted = false;
        _profileSuccessMessage = 'Your profile details have been saved.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.successDark,
          content: Text('Profile updated successfully.'),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSavingProfile = false;
        _profileFieldErrors = error.fieldErrors;
        _profileError = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSavingProfile = false;
        _profileError = 'Unable to update profile: $error';
      });
    }
  }

  Future<void> _handleUpdatePassword() async {
    setState(() {
      _passwordHasSubmitted = true;
      _passwordError = null;
      _passwordSuccessMessage = null;
      _passwordFieldErrors = const <String, List<String>>{};
    });

    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isSavingPassword = true);

    try {
      await ref.read(authProvider.notifier).updatePassword(
            currentPassword: _currentPasswordController.text,
            password: _newPasswordController.text,
            passwordConfirmation: _confirmPasswordController.text,
          );

      if (!mounted) return;
      _passwordFormKey.currentState?.reset();
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() {
        _isSavingPassword = false;
        _passwordHasSubmitted = false;
        _obscureCurrentPassword = true;
        _obscureNewPassword = true;
        _obscureConfirmPassword = true;
        _passwordFieldErrors = const <String, List<String>>{};
        _passwordError = null;
        _passwordSuccessMessage =
            'Password updated successfully. Other active sessions have been signed out.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.successDark,
          content: Text('Password updated successfully.'),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSavingPassword = false;
        _passwordFieldErrors = error.fieldErrors;
        _passwordError = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSavingPassword = false;
        _passwordError = 'Unable to update password: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (mounted && next.user != null && next.user != _syncedUser) {
        setState(() {
          _syncControllersIfSafe(next.user);
        });
      }
    });

    final auth = ref.watch(authProvider);
    final user = auth.user;

    if (user == null) {
      return const LoadingView(message: 'Loading account profile...');
    }

    if (_syncedUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _syncedUser == null) {
          setState(() {
            _applyUserToControllers(user);
          });
        }
      });
    }

    final compact = isMobile(context);
    final hasProfileChanges = _hasProfileChangesAgainst(user);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 28,
        vertical: 24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.maxContentWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _AccountIdentityCard(user: user, compact: compact),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, constraints) {
                  final sideBySide = constraints.maxWidth >= 920;

                  final profileCard = _buildProfileDetailsCard(
                    context: context,
                    user: user,
                    compact: compact,
                    hasChanges: hasProfileChanges,
                  );

                  final securityCard = _buildSecurityCard(
                    context: context,
                    compact: compact,
                  );

                  if (sideBySide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: profileCard),
                        const SizedBox(width: 22),
                        Expanded(child: securityCard),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      profileCard,
                      const SizedBox(height: 20),
                      securityCard,
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileDetailsCard({
    required BuildContext context,
    required UserModel user,
    required bool compact,
    required bool hasChanges,
  }) {
    return Container(
      padding: EdgeInsets.all(compact ? 18 : 26),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: AutofillGroup(
        child: Form(
          key: _profileFormKey,
        autovalidateMode: _profileHasSubmitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _IndexedSectionHeader(
              index: '01',
              badgeColor: AppColors.darkSurface,
              badgeTextColor: AppColors.scaffoldBackground,
              title: 'Personal Information',
              subtitle:
                  'Keep your account name, login email, and contact number accurate across the platform.',
            ),
            const SizedBox(height: 18),
            const Divider(),
            const SizedBox(height: 18),
            if (_profileSuccessMessage != null) ...<Widget>[
              _FeedbackCalloutBanner.success(message: _profileSuccessMessage!),
              const SizedBox(height: 16),
            ],
            if (_profileError != null) ...<Widget>[
              _FeedbackCalloutBanner.error(message: _profileError!),
              const SizedBox(height: 16),
            ],
            TextFormField(
              key: const ValueKey<String>('profile_full_name_field'),
              controller: _fullNameController,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.name],
              enabled: !_isSavingProfile,
              onChanged: (_) => _clearProfileFieldError('full_name'),
              decoration: InputDecoration(
                labelText: 'Full Name *',
                hintText: 'e.g. Juan Dela Cruz',
                prefixIcon: const Icon(
                  Icons.badge_outlined,
                  color: AppColors.primary,
                  size: 19,
                ),
                counterText: '',
                errorText: _profileServerError('full_name'),
              ),
              validator: (value) {
                final trimmed = (value ?? '').trim();
                if (trimmed.isEmpty) {
                  return 'Full name is required.';
                }
                if (trimmed.length < 2) {
                  return 'Full name must be at least 2 characters.';
                }
                if (trimmed.length > 100) {
                  return 'Full name must be 100 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey<String>('profile_email_field'),
              controller: _emailController,
              maxLength: 100,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.email],
              enabled: !_isSavingProfile,
              onChanged: (_) => _clearProfileFieldError('email'),
              decoration: InputDecoration(
                labelText: 'Email Address *',
                hintText: 'you@example.com',
                prefixIcon: const Icon(
                  Icons.email_outlined,
                  color: AppColors.primary,
                  size: 19,
                ),
                counterText: '',
                errorText: _profileServerError('email'),
              ),
              validator: (value) {
                final trimmed = (value ?? '').trim();
                if (trimmed.isEmpty) {
                  return 'Email address is required.';
                }
                if (trimmed.length > 100) {
                  return 'Email address must be 100 characters or fewer.';
                }
                if (!_emailRegex.hasMatch(trimmed)) {
                  return 'Please enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey<String>('profile_phone_field'),
              controller: _phoneController,
              maxLength: 20,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.telephoneNumber],
              enabled: !_isSavingProfile,
              onChanged: (_) => _clearProfileFieldError('phone'),
              onFieldSubmitted: (_) {
                if (!_isSavingProfile && hasChanges) {
                  _handleSaveProfile();
                }
              },
              decoration: InputDecoration(
                labelText: 'Phone Number (Optional)',
                hintText: 'e.g. 09171234567 or +63 917 123 4567',
                prefixIcon: const Icon(
                  Icons.phone_outlined,
                  color: AppColors.primary,
                  size: 19,
                ),
                counterText: '',
                errorText: _profileServerError('phone'),
              ),
              validator: (value) {
                final trimmed = (value ?? '').trim();
                if (trimmed.isEmpty) return null;
                if (!_phoneRegex.hasMatch(trimmed)) {
                  return 'Enter a valid phone number (7–20 characters).';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: (!_isSavingProfile && hasChanges)
                      ? () => _resetProfileForm(user)
                      : null,
                  icon: const Icon(Icons.restart_alt_rounded, size: 17),
                  label: const Text('Reset'),
                ),
                GradientButton(
                  label: 'Save Changes',
                  icon: Icons.check_rounded,
                  isLoading: _isSavingProfile,
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  onPressed: (!_isSavingProfile && hasChanges)
                      ? _handleSaveProfile
                      : null,
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildSecurityCard({
    required BuildContext context,
    required bool compact,
  }) {
    return Container(
      padding: EdgeInsets.all(compact ? 18 : 26),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: AutofillGroup(
        child: Form(
          key: _passwordFormKey,
        autovalidateMode: _passwordHasSubmitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const _IndexedSectionHeader(
              index: '02',
              badgeColor: AppColors.secondaryDark,
              badgeTextColor: Colors.white,
              title: 'Change Password',
              subtitle:
                  'Strengthen account access with a unique password of at least 6 characters.',
            ),
            const SizedBox(height: 18),
            const Divider(),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.shield_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Updating your password signs out other active devices while keeping this session signed in.',
                      style: TextStyle(
                        fontFamily: AppTypography.bodyFamily,
                        fontSize: 12.5,
                        height: 1.45,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_passwordSuccessMessage != null) ...<Widget>[
              _FeedbackCalloutBanner.success(message: _passwordSuccessMessage!),
              const SizedBox(height: 16),
            ],
            if (_passwordError != null) ...<Widget>[
              _FeedbackCalloutBanner.error(message: _passwordError!),
              const SizedBox(height: 16),
            ],
            TextFormField(
              key: const ValueKey<String>('profile_current_password_field'),
              controller: _currentPasswordController,
              maxLength: 72,
              obscureText: _obscureCurrentPassword,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.password],
              enabled: !_isSavingPassword,
              onChanged: (_) => _clearPasswordFieldError(
                'current_password',
                alsoClear: const <String>['password'],
              ),
              decoration: InputDecoration(
                labelText: 'Current Password *',
                hintText: 'Enter your current password',
                prefixIcon: const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.primary,
                  size: 19,
                ),
                suffixIcon: IconButton(
                  tooltip: _obscureCurrentPassword
                      ? 'Show current password'
                      : 'Hide current password',
                  icon: Icon(
                    _obscureCurrentPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    setState(
                      () => _obscureCurrentPassword = !_obscureCurrentPassword,
                    );
                  },
                ),
                counterText: '',
                errorText: _passwordServerError('current_password'),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Current password is required.';
                }
                if (value.length > 72) {
                  return 'Password must be 72 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey<String>('profile_new_password_field'),
              controller: _newPasswordController,
              maxLength: 72,
              obscureText: _obscureNewPassword,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.newPassword],
              enabled: !_isSavingPassword,
              onChanged: (_) => _clearPasswordFieldError('password'),
              decoration: InputDecoration(
                labelText: 'New Password *',
                hintText: 'Minimum 6 characters',
                prefixIcon: const Icon(
                  Icons.vpn_key_outlined,
                  color: AppColors.primary,
                  size: 19,
                ),
                suffixIcon: IconButton(
                  tooltip: _obscureNewPassword
                      ? 'Show new password'
                      : 'Hide new password',
                  icon: Icon(
                    _obscureNewPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    setState(() => _obscureNewPassword = !_obscureNewPassword);
                  },
                ),
                counterText: '',
                errorText: _passwordServerError('password'),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'New password is required.';
                }
                if (value.length < 6) {
                  return 'New password must be at least 6 characters.';
                }
                if (value.length > 72) {
                  return 'Password must be 72 characters or fewer.';
                }
                if (value == _currentPasswordController.text) {
                  return 'New password must differ from your current password.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey<String>('profile_confirm_password_field'),
              controller: _confirmPasswordController,
              maxLength: 72,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.newPassword],
              enabled: !_isSavingPassword,
              onChanged: (_) => _clearPasswordFieldError(
                'password_confirmation',
                alsoClear: const <String>['password'],
              ),
              onFieldSubmitted: (_) {
                if (!_isSavingPassword) {
                  _handleUpdatePassword();
                }
              },
              decoration: InputDecoration(
                labelText: 'Confirm New Password *',
                hintText: 'Re-enter your new password',
                prefixIcon: const Icon(
                  Icons.lock_reset_rounded,
                  color: AppColors.primary,
                  size: 19,
                ),
                suffixIcon: IconButton(
                  tooltip: _obscureConfirmPassword
                      ? 'Show confirm password'
                      : 'Hide confirm password',
                  icon: Icon(
                    _obscureConfirmPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    setState(
                      () =>
                          _obscureConfirmPassword = !_obscureConfirmPassword,
                    );
                  },
                ),
                counterText: '',
                errorText: _passwordServerError('password_confirmation'),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please confirm your new password.';
                }
                if (value != _newPasswordController.text) {
                  return 'Passwords do not match.';
                }
                if (value.length > 72) {
                  return 'Password must be 72 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            Align(
              alignment: compact ? Alignment.center : Alignment.centerRight,
              child: GradientButton(
                label: 'Update Password',
                icon: Icons.lock_reset_rounded,
                isLoading: _isSavingPassword,
                fullWidth: compact,
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                onPressed: _isSavingPassword ? null : _handleUpdatePassword,
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _AccountIdentityCard extends StatelessWidget {
  const _AccountIdentityCard({
    required this.user,
    required this.compact,
  });

  final UserModel user;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isAdmin = user.isAdmin;
    final phoneDisplay = (user.phone != null && user.phone!.trim().isNotEmpty)
        ? user.phone!.trim()
        : 'Not provided';
    final memberSince = formatDate(user.createdAt);

    final roleBg = isAdmin ? AppColors.primaryLight : AppColors.secondaryLight;
    final roleFg = isAdmin ? AppColors.primary : AppColors.secondaryDark;
    final roleBorder = isAdmin
        ? AppColors.primary.withValues(alpha: 0.28)
        : AppColors.secondary.withValues(alpha: 0.30);
    final roleLabel = isAdmin ? 'ADMINISTRATOR' : 'BOARDING HOUSE OWNER';
    final roleIcon = isAdmin
        ? Icons.admin_panel_settings_outlined
        : Icons.home_work_outlined;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: AppColors.primary, width: 4),
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 18 : 26,
            vertical: compact ? 18 : 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // 56x56 deep pine monogram circle with terracotta ring
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.secondary,
                        width: 2.2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      user.initials,
                      style: AppTypography.display(
                        20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.scaffoldBackground,
                        height: 1.0,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 14,
                              height: 2,
                              decoration: BoxDecoration(
                                color: AppColors.secondaryDark,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'ACCOUNT IDENTITY',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.eyebrow(
                                  color: AppColors.secondaryDark,
                                  size: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          user.fullName,
                          style: AppTypography.display(
                            compact ? 21 : 25,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9.5,
                                vertical: 4.5,
                              ),
                              decoration: BoxDecoration(
                                color: roleBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: roleBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(roleIcon, size: 13.5, color: roleFg),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      roleLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: AppTypography.bodyFamily,
                                        color: roleFg,
                                        fontSize: 10.8,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.65,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                'ID #${user.id}',
                                style: AppTypography.mono(
                                  11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 14),
              Wrap(
                spacing: 18,
                runSpacing: 10,
                children: <Widget>[
                  _IdentityMetaItem(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: user.email,
                  ),
                  _IdentityMetaItem(
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: phoneDisplay,
                  ),
                  _IdentityMetaItem(
                    icon: Icons.calendar_today_outlined,
                    label: 'Member Since',
                    value: memberSince,
                    isMonoValue: true,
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

class _IdentityMetaItem extends StatelessWidget {
  const _IdentityMetaItem({
    required this.icon,
    required this.label,
    required this.value,
    this.isMonoValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isMonoValue;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 15, color: AppColors.primary),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: isMonoValue
                    ? AppTypography.mono(
                        12.8,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      )
                    : const TextStyle(
                        fontFamily: AppTypography.bodyFamily,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IndexedSectionHeader extends StatelessWidget {
  const _IndexedSectionHeader({
    required this.index,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.title,
    required this.subtitle,
  });

  final String index;
  final Color badgeColor;
  final Color badgeTextColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            index,
            style: AppTypography.mono(
              12,
              fontWeight: FontWeight.w700,
              color: badgeTextColor,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: AppTypography.display(
                  20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 12.8,
                  height: 1.45,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeedbackCalloutBanner extends StatelessWidget {
  const _FeedbackCalloutBanner.success({required this.message})
      : isSuccess = true;

  const _FeedbackCalloutBanner.error({required this.message})
      : isSuccess = false;

  final String message;
  final bool isSuccess;

  @override
  Widget build(BuildContext context) {
    final bg = isSuccess ? AppColors.successLight : AppColors.dangerLight;
    final fg = isSuccess ? AppColors.successDark : AppColors.dangerDark;
    final borderColor = isSuccess
        ? AppColors.success.withValues(alpha: 0.34)
        : AppColors.danger.withValues(alpha: 0.35);
    final icon = isSuccess
        ? Icons.check_circle_outline_rounded
        : Icons.error_outline_rounded;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: fg, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: AppTypography.bodyFamily,
                color: fg,
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
