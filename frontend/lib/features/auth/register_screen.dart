import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'auth_editorial_shell.dart';

/// Architectural split-screen owner registration page.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phoneRegex = RegExp(r'^[0-9+\-\s()]{7,20}$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(authProvider.notifier).clearError();
      }
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _clearServerErrorIfAny() {
    final auth = ref.read(authProvider);
    if (auth.error != null || auth.fieldErrors.isNotEmpty) {
      ref.read(authProvider.notifier).clearError();
    }
  }

  Future<void> _handleRegister() async {
    setState(() => _hasSubmitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final phone = _phoneController.text.trim();
    final success = await ref.read(authProvider.notifier).register(
          email: _emailController.text.trim(),
          fullName: _fullNameController.text.trim(),
          phone: phone.isEmpty ? null : phone,
          password: _passwordController.text,
          passwordConfirmation: _confirmPasswordController.text,
        );

    if (!mounted || !success) return;

    context.go('/owner/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);

    final fullNameError = auth.fieldErrors['full_name']?.firstOrNull;
    final emailError = auth.fieldErrors['email']?.firstOrNull;
    final phoneError = auth.fieldErrors['phone']?.firstOrNull;
    final passwordError = auth.fieldErrors['password']?.firstOrNull;
    final confirmError =
        auth.fieldErrors['password_confirmation']?.firstOrNull;

    return AuthEditorialShell(
      eyebrow: 'OWNER ONBOARDING',
      brandStatement: 'List properties with AI-backed pricing clarity.',
      brandSubtitle:
          'Create an owner workspace to publish rooms, inspect local pricing bands, and connect directly with verified seekers.',
      onBackToHome: () => context.go('/'),
      formMaxWidth: 500,
      formContent: Form(
        key: _formKey,
        autovalidateMode: _hasSubmitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Eyebrow + Fraunces Heading
              Text(
                'NEW OWNER ACCOUNT',
                style: AppTypography.eyebrow(
                  size: 11,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Register as Owner',
                style: AppTypography.display(
                  29,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'List your boarding houses, manage rooms, and unlock AI pricing insights.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),

              // Server error banner
              if (auth.error != null &&
                  auth.error!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                AuthErrorBanner(
                  message: auth.error!,
                  fieldErrors: auth.fieldErrors,
                  maxDetails: 4,
                ),
              ],

              const SizedBox(height: 22),

              // Full Name
              const _FieldLabel(label: 'Full Name', required: true),
              const SizedBox(height: 7),
              TextFormField(
                controller: _fullNameController,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.name],
                enabled: !auth.isLoading,
                onChanged: (_) => _clearServerErrorIfAny(),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  hintText: 'e.g. Juan Dela Cruz',
                  prefixIcon: const Icon(
                    Icons.badge_outlined,
                    color: AppColors.primary,
                    size: 19,
                  ),
                  counterText: '',
                  errorText: fullNameError,
                ),
                validator: (value) {
                  final trimmed = (value ?? '').trim();
                  if (trimmed.isEmpty) {
                    return 'Full name is required.';
                  }
                  if (trimmed.length < 2) {
                    return 'Please enter at least 2 characters.';
                  }
                  if (trimmed.length > 100) {
                    return 'Full name must be 100 characters or fewer.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Email Address
              const _FieldLabel(label: 'Email Address', required: true),
              const SizedBox(height: 7),
              TextFormField(
                controller: _emailController,
                maxLength: 100,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                enabled: !auth.isLoading,
                onChanged: (_) => _clearServerErrorIfAny(),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  hintText: 'you@example.com',
                  prefixIcon: const Icon(
                    Icons.email_outlined,
                    color: AppColors.primary,
                    size: 19,
                  ),
                  counterText: '',
                  errorText: emailError,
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

              // Phone Number (Optional)
              const _FieldLabel(label: 'Phone Number', required: false),
              const SizedBox(height: 7),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.telephoneNumber],
                enabled: !auth.isLoading,
                onChanged: (_) => _clearServerErrorIfAny(),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  hintText: 'Optional, e.g. 09171234567',
                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    color: AppColors.primary,
                    size: 19,
                  ),
                  errorText: phoneError,
                ),
                validator: (value) {
                  final trimmed = (value ?? '').trim();
                  if (trimmed.isEmpty) return null;
                  if (!_phoneRegex.hasMatch(trimmed)) {
                    return 'Enter a valid phone number (7–20 digits).';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Password & Confirm Password
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 480) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _buildPasswordField(
                          isLoading: auth.isLoading,
                          serverError: passwordError,
                        ),
                        const SizedBox(height: 16),
                        _buildConfirmPasswordField(
                          isLoading: auth.isLoading,
                          serverError: confirmError,
                        ),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _buildPasswordField(
                          isLoading: auth.isLoading,
                          serverError: passwordError,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildConfirmPasswordField(
                          isLoading: auth.isLoading,
                          serverError: confirmError,
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 24),

              // Deep Pine Full-Width Primary CTA
              GradientButton(
                label: 'Create Owner Account',
                icon: Icons.how_to_reg_rounded,
                gradient: AppGradients.brandGradient,
                isLoading: auth.isLoading,
                fullWidth: true,
                height: 50,
                borderRadius: 10,
                onPressed: _handleRegister,
              ),

              const SizedBox(height: 20),
              const Divider(color: AppColors.divider, height: 1),
              const SizedBox(height: 14),

              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    'Already have an account? ',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: auth.isLoading
                        ? null
                        : () => context.go('/login'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                    ),
                    child: const Text('Sign In'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required bool isLoading,
    required String? serverError,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _FieldLabel(label: 'Password', required: true),
        const SizedBox(height: 7),
        TextFormField(
          controller: _passwordController,
          maxLength: 72,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.newPassword],
          enabled: !isLoading,
          onChanged: (_) => _clearServerErrorIfAny(),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surface,
            hintText: 'Min. 6 chars',
            prefixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 42,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 42,
            ),
            prefixIcon: const Icon(
              Icons.lock_outline_rounded,
              color: AppColors.primary,
              size: 19,
            ),
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
                color: AppColors.textMuted,
              ),
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
            counterText: '',
            errorText: serverError,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Password is required.';
            }
            if (value.length < 6) {
              return 'Minimum 6 characters.';
            }
            if (value.length > 72) {
              return 'Password must be 72 characters or fewer.';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildConfirmPasswordField({
    required bool isLoading,
    required String? serverError,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _FieldLabel(label: 'Confirm Password', required: true),
        const SizedBox(height: 7),
        TextFormField(
          controller: _confirmPasswordController,
          maxLength: 72,
          obscureText: _obscureConfirmPassword,
          textInputAction: TextInputAction.done,
          autofillHints: const <String>[AutofillHints.newPassword],
          enabled: !isLoading,
          onChanged: (_) => _clearServerErrorIfAny(),
          onFieldSubmitted: (_) => _handleRegister(),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surface,
            hintText: 'Repeat password',
            prefixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 42,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 42,
            ),
            prefixIcon: const Icon(
              Icons.lock_reset_rounded,
              color: AppColors.primary,
              size: 19,
            ),
            suffixIcon: IconButton(
              tooltip: _obscureConfirmPassword
                  ? 'Show password'
                  : 'Hide password',
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
                color: AppColors.textMuted,
              ),
              onPressed: () {
                setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                );
              },
            ),
            counterText: '',
            errorText: serverError,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please confirm your password.';
            }
            if (value != _passwordController.text) {
              return 'Passwords do not match.';
            }
            return null;
          },
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.required});

  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              color: AppColors.secondaryDark,
              fontWeight: FontWeight.w700,
            ),
          )
        else
          const Text(
            ' (Optional)',
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              fontSize: 12,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
      ],
    );
  }
}
