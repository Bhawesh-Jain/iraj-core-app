import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ui/kit.dart';
import '../ui/tokens.dart';
import '../widgets/errors.dart';
import 'session.dart';
import '../l10n/lang.dart';

/// Email or mobile with a password, or an emailed six-digit code, as the web.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _secret = TextEditingController();
  bool _byCode = false;
  bool _codeSent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _secret.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).sendCode(_email.text.trim());
      setState(() => _codeSent = true);
      if (mounted) showDone(context, t('If that account exists, a code is on its way.'));
    } catch (e) {
      if (mounted) showError(context, ref, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signIn() async {
    setState(() => _busy = true);
    try {
      final api = ref.read(apiProvider);
      final result = await api.signIn(
        email: _email.text.trim(),
        password: _byCode ? null : _secret.text,
        code: _byCode ? _secret.text.trim() : null,
        deviceName: 'Android phone',
      );
      await ref.read(sessionProvider.notifier).signedIn(result.token);
    } catch (e) {
      if (mounted) showError(context, ref, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final askSecret = !_byCode || _codeSent;
    final c = context.iraj;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: c.ink,
      body: Stack(
        children: [
          // A soft orange glow behind the mark, as on the website's sign-in.
          Positioned(
            top: -120,
            right: -80,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  c.brandTo.withValues(alpha: 0.45),
                  c.brandTo.withValues(alpha: 0),
                ]),
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white70),
                    onPressed: () =>
                        Lang.choose(Lang.code.value == 'hi' ? 'en' : 'hi'),
                    icon: const Icon(Icons.translate_rounded, size: 18),
                    label:
                        Text(Lang.code.value == 'hi' ? 'English' : 'हिंदी'),
                  ),
                ),
                const SizedBox(height: 28),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BrandMark(size: 56),
                ),
                const SizedBox(height: 20),
                const Wordmark(size: 30, color: Colors.white),
                const SizedBox(height: 8),
                Text(
                  t('Your field sales day, in your pocket.'),
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(color: c.inkForeground),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(Radii.xl),
                    boxShadow: Shadows.md,
                  ),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(t('Sign in'), style: theme.textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          t('Sign in with the account you use on the web.'),
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: t('Email or mobile number'),
                            prefixIcon: const Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (askSecret) ...[
                          TextField(
                            controller: _secret,
                            obscureText: !_byCode,
                            autofillHints: _byCode
                                ? const [AutofillHints.oneTimeCode]
                                : const [AutofillHints.password],
                            keyboardType: _byCode
                                ? TextInputType.number
                                : TextInputType.visiblePassword,
                            decoration: InputDecoration(
                              labelText: _byCode
                                  ? t('The 6-digit code')
                                  : t('Password'),
                              prefixIcon: Icon(_byCode
                                  ? Icons.pin_outlined
                                  : Icons.lock_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ] else
                          const SizedBox(height: 6),
                        BrandButton(
                          label: askSecret ? t('Sign in') : t('Email me a code'),
                          icon: askSecret
                              ? Icons.arrow_forward_rounded
                              : Icons.mail_outline_rounded,
                          busy: _busy,
                          onPressed: askSecret ? _signIn : _sendCode,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    _byCode = !_byCode;
                                    _codeSent = false;
                                    _secret.clear();
                                  }),
                          child: Text(_byCode
                              ? t('Use my password')
                              : t('Sign in with a code instead')),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  t('by Iraj Technologies'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: c.inkForeground.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
