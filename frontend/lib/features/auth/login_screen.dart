import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'auth_editorial_shell.dart';

/// Architectural split-screen sign-in page for boarding house owners and
/// platform admins. Preserves 401 session-expired alerts and safe `?from=`
/// deep-link redirects.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.from});

  final String? from;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _hasSubmitted = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearServerErrorIfAny() {
    final auth = ref.read(authProvider);
    if (auth.error != null || auth.fieldErrors.isNotEmpty) {
      ref.read(authProvider.notifier).clearError();
    }
  }

  Future<void> _handleSignIn() async {
    setState(() => _hasSubmitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await ref.read(authProvider.notifier).login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

    if (!mounted || !success) return;

    final auth = ref.read(authProvider);
    final fromParam = widget.from ??
        GoRouter.maybeOf(context)
            ?.routerDelegate
            .currentConfiguration
            .uri
            .queryParameters['from'];
    final target =
        sanitizePostAuthTarget(fromParam, auth) ?? auth.dashboardRoute;
    context.go(target);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);

    final emailServerError = auth.fieldErrors['email']?.firstOrNull;
    final passwordServerError = auth.fieldErrors['password']?.firstOrNull;

    return AuthEditorialShell(
      eyebrow: 'OWNER & ADMIN ACCESS',
      brandStatement: 'Welcome back to smarter boarding house discovery.',
      brandSubtitle:
          'Manage properties, benchmark room rates with AI models, and keep seeker availability accurate in real time.',
      onBackToHome: () => context.go('/'),
      formMaxWidth: 440,
      formContent: Form(
        key: _formKey,
        autovalidateMode: _hasSubmitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Form Eyebrow + Fraunces Heading
              Text(
                'ACCOUNT SIGN-IN',
                style: AppTypography.eyebrow(
                  color: AppColors.secondary,
                  size: 11,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Welcome Back',
                style: AppTypography.display(
                  30,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sign in to manage your BH FINDER properties, rooms, and pricing insights.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),

              // Server / 401 session-expired error banner (preserved verbatim)
              if (auth.error != null &&
                  auth.error!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 18),
                AuthErrorBanner(
                  message: auth.error!,
                  fieldErrors: auth.fieldErrors,
                ),
              ],

              const SizedBox(height: 26),

              // Email field
              Text(
                'Email Address',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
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
                  errorText: emailServerError,
                ),
                validator: (value) {
                  final trimmed = (value ?? '').trim();
                  if (trimmed.isEmpty) {
                    return 'Email address is required.';
                  }
                  if (!_emailRegex.hasMatch(trimmed)) {
                    return 'Please enter a valid email address.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 18),

              // Password field
              Text(
                'Password',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                enabled: !auth.isLoading,
                onChanged: (_) => _clearServerErrorIfAny(),
                onFieldSubmitted: (_) => _handleSignIn(),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  hintText: 'Enter your password',
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.primary,
                    size: 19,
                  ),
                  suffixIcon: IconButton(
                    tooltip:
                        _obscurePassword ? 'Show password' : 'Hide password',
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
                  errorText: passwordServerError,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Password is required.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 26),

              // Deep Pine Full-Width Primary CTA
              GradientButton(
                label: 'Sign In',
                icon: Icons.login_rounded,
                gradient: AppGradients.brandGradient,
                isLoading: auth.isLoading,
                fullWidth: true,
                height: 50,
                borderRadius: 10,
                onPressed: _handleSignIn,
              ),

              const SizedBox(height: 22),
              const Divider(color: AppColors.divider, height: 1),
              const SizedBox(height: 16),

              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    "Don't have an owner account? ",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: auth.isLoading
                        ? null
                        : () => context.go('/register'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                    ),
                    child: const Text('Create Account'),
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
