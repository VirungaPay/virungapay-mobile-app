import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/mark.dart';
import '../../widgets/vp_panel.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;
  bool _pending = false;
  String _notice = '';

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  void _goHome(Session session) {
    if (session.user.isMobileUser) {
      context.go('/wallets');
    } else {
      context.go('/unsupported');
    }
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _notice = 'Enter a valid email.');
      return;
    }
    setState(() {
      _pending = true;
      _notice = '';
    });
    try {
      final api = ref.read(apiClientProvider);
      if (!_sent) {
        final message = await api.requestLoginCode(email);
        setState(() {
          _sent = true;
          _notice = message;
        });
      } else {
        if (_code.text.trim().length != 6) {
          setState(() => _notice = 'Enter the 6-digit code from your email.');
          return;
        }
        final session = await api.confirmLoginCode(email, _code.text.trim());
        await ref.read(sessionProvider.notifier).save(session);
        if (!mounted) return;
        _goHome(session);
      }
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
                Text('VirungaPay', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Sign in with a code emailed to you.'),
                const SizedBox(height: 32),
                VpPanel(
                  shadowColor: VpColors.gold,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VpField(
                        label: 'Email',
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      if (_sent) ...[
                        const SizedBox(height: 16),
                        VpField(
                          label: 'Code',
                          controller: _code,
                          keyboardType: TextInputType.number,
                          mono: true,
                          maxLength: 6,
                          onChanged: (value) {
                            final digits = value.replaceAll(RegExp(r'\D'), '');
                            final clipped = digits.length > 6 ? digits.substring(0, 6) : digits;
                            if (clipped != value) {
                              _code.value = TextEditingValue(
                                text: clipped,
                                selection: TextSelection.collapsed(offset: clipped.length),
                              );
                            }
                          },
                        ),
                      ],
                      if (_notice.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(_notice),
                      ],
                      const SizedBox(height: 16),
                      VpButton(
                        label: _sent ? 'Login' : 'Email me a code',
                        pending: _pending,
                        onPressed: _submit,
                      ),
                      if (_sent) ...[
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => setState(() {
                            _sent = false;
                            _code.clear();
                            _notice = '';
                          }),
                          child: const Text(
                            'Use a different email',
                            style: TextStyle(color: VpColors.forest, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      TextButton(
                        onPressed: () => context.push('/signup'),
                        child: const Text(
                          'Sign up',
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
