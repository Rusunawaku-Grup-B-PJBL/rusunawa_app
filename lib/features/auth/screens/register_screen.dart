import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/widgets/auth_page.dart';
import '../session_controller.dart';
import '../widgets/password_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.session});

  final SessionController session;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nimController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final Map<String, String> _fieldErrors = {};
  bool _submitting = false;
  String? _generalError;

  @override
  void dispose() {
    _nameController.dispose();
    _nimController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _submitting = true;
      _generalError = null;
      _fieldErrors.clear();
    });

    try {
      await widget.session.register(
        name: _nameController.text.trim(),
        nim: _nimController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmationController.text,
      );
      if (mounted) {
        context.go('/masuk');
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _generalError = error.message;
        for (final field in [
          'name',
          'nim',
          'email',
          'phone',
          'password',
          'password_confirmation',
        ]) {
          final message = error.firstErrorFor(field);
          if (message != null) _fieldErrors[field] = message;
        }
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _generalError =
            error.message ?? 'Sesi tidak dapat disimpan di perangkat ini.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'Rusunawa UBBG',
      description:
          'Masuk untuk booking kamar, lapor kerusakan, dan serah terima.',
      form: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              validator: (value) => _required(value, 'Nama lengkap'),
              decoration: InputDecoration(
                labelText: 'Nama lengkap',
                errorText: _fieldErrors['name'],
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nimController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'NIM',
                errorText: _fieldErrors['nim'],
                prefixIcon: const Icon(Icons.badge_outlined),
              ),
              validator: (value) => _required(value, 'NIM'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Email wajib diisi.';
                if (!email.contains('@') || !email.contains('.')) {
                  return 'Masukkan alamat email yang valid.';
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'nama@ubbg.ac.id',
                errorText: _fieldErrors['email'],
                prefixIcon: const Icon(Icons.mail_outline_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              validator: (value) {
                final phone = value?.trim() ?? '';
                if (phone.isEmpty) return 'Nomor HP wajib diisi.';
                if (!RegExp(r'^08[0-9]{8,12}$').hasMatch(phone)) {
                  return 'Gunakan format 08xxxxxxxxxx.';
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: 'Nomor HP',
                hintText: '08xxxxxxxxxx',
                errorText: _fieldErrors['phone'],
                prefixIcon: const Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: _passwordController,
              label: 'Kata sandi',
              errorText: _fieldErrors['password'],
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Kata sandi wajib diisi.';
                }
                if (value.length < 8) {
                  return 'Kata sandi minimal 8 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: _confirmationController,
              label: 'Konfirmasi kata sandi',
              errorText: _fieldErrors['password_confirmation'],
              textInputAction: TextInputAction.done,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Konfirmasi kata sandi wajib diisi.';
                }
                if (value != _passwordController.text) {
                  return 'Konfirmasi kata sandi tidak cocok.';
                }
                return null;
              },
            ),
            if (_generalError != null) ...[
              const SizedBox(height: 16),
              _ErrorMessage(message: _generalError!),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Daftar'),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Flexible(child: Text('Sudah punya akun?')),
                TextButton(
                  onPressed: () => context.go('/masuk'),
                  child: const Text('Masuk'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3F2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: const Color(0xFFB42318)),
      ),
    );
  }
}
