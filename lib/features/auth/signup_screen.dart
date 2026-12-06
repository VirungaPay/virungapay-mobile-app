import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/mark.dart';
import '../../widgets/vp_panel.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  bool _pending = false;
  String _notice = '';
  String _createdEmail = '';

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_firstName.text.trim().length < 2 || _lastName.text.trim().length < 2) {
      setState(() => _notice = 'Enter a first name and a last name.');
      return;
    }
    if (!_email.text.trim().contains('@')) {
      setState(() => _notice = 'Enter a valid email.');
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
    });
    try {
      final result = await ref.read(apiClientProvider).registerTourist(
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            email: _email.text.trim(),
          );
      final user = result['user'] as Map<String, dynamic>?;
      setState(() => _createdEmail = user?['email'] as String? ?? _email.text.trim());
    } catch (error) {
      setState(() => _notice = actionNotice(error));
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VpColors.cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
              children: [
                const Mark(),
                const SizedBox(height: 24),
                Text(
                  'Sign Up As A Tourist',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('No password. We email a code when you log in.'),
                const SizedBox(height: 32),
                if (_createdEmail.isNotEmpty)
                  VpPanel(
                    shadowColor: VpColors.gold,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('The account for $_createdEmail is ready. Log in and we will email a code.'),
                        const SizedBox(height: 16),
                        VpButton(label: 'Login', onPressed: () => context.go('/')),
                      ],
                    ),
                  )
                else
                  VpPanel(
                    shadowColor: VpColors.gold,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VpField(label: 'First name', controller: _firstName, textCapitalization: TextCapitalization.words),
                        const SizedBox(height: 12),
                        VpField(label: 'Last name', controller: _lastName, textCapitalization: TextCapitalization.words),
                        const SizedBox(height: 12),
                        VpField(label: 'Email', controller: _email, keyboardType: TextInputType.emailAddress),
                        if (_notice.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(_notice),
                        ],
                        const SizedBox(height: 16),
                        VpButton(label: 'Sign up', pending: _pending, onPressed: _submit),
                        TextButton(
                          onPressed: () => context.go('/'),
                          child: const Text(
                            'Login',
                            style: TextStyle(color: VpColors.forest, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
