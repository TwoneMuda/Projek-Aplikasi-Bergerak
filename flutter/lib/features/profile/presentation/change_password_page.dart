import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laporin/app/routes.dart';
import 'package:laporin/core/widgets/error_banner.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/auth/domain/auth_exception.dart';
import 'package:laporin/features/auth/presentation/widgets/password_field.dart';
import 'package:laporin/features/profile/presentation/profile_validators.dart';

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmationController = TextEditingController();

  bool _submitted = false;
  bool _loading = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  void _goBack() {
    if (_loading) {
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }

  void _clearFieldError(String field) {
    if (!_fieldErrors.containsKey(field)) {
      return;
    }
    setState(() {
      _fieldErrors = {..._fieldErrors}..remove(field);
    });
    _formKey.currentState?.validate();
  }

  Future<void> _submit() async {
    if (_loading) {
      return;
    }

    setState(() {
      _submitted = true;
      _error = null;
      _fieldErrors = const {};
    });
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    try {
      await ref
          .read(authControllerProvider.notifier)
          .changePassword(
            currentPassword: _currentController.text,
            newPassword: _newController.text,
          );
    } on AuthException catch (error) {
      if (!mounted) {
        return;
      }
      final fields = error.allFieldErrors;
      setState(() {
        _loading = false;
        _fieldErrors = {...fields};
        _error = fields.isEmpty ? error.message : null;
      });
      if (fields.isNotEmpty) {
        _formKey.currentState?.validate();
      }
      return;
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Gagal mengganti password. Coba lagi.';
      });
      return;
    }

    if (!mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
    messenger.showSnackBar(
      const SnackBar(content: Text('Password berhasil diganti')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _goBack,
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: const Text('Ganti password'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          children: [
            Text(
              'Masukkan password saat ini, lalu buat password baru minimal 8 karakter.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Form(
              key: _formKey,
              autovalidateMode: _submitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    ErrorBanner(message: _error!),
                    const SizedBox(height: 16),
                  ],
                  PasswordField(
                    controller: _currentController,
                    label: 'Password saat ini',
                    validator: (value) =>
                        validateCurrentPassword(value) ??
                        _fieldErrors['currentPassword'],
                    onChanged: (_) => _clearFieldError('currentPassword'),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 14),
                  PasswordField(
                    controller: _newController,
                    label: 'Password baru',
                    helperText: 'Minimal 8 karakter',
                    validator: (value) =>
                        validateNewPassword(value, _currentController.text) ??
                        _fieldErrors['newPassword'],
                    onChanged: (_) => _clearFieldError('newPassword'),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 14),
                  PasswordField(
                    controller: _confirmationController,
                    label: 'Konfirmasi password baru',
                    validator: (value) =>
                        validateNewPasswordConfirmation(
                          value,
                          _newController.text,
                        ) ??
                        _fieldErrors['passwordConfirmation'],
                    onChanged: (_) => _clearFieldError('passwordConfirmation'),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Text('Simpan password'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
