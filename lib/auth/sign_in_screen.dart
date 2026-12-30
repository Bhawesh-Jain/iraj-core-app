import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(24),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    Lang.choose(Lang.code.value == 'hi' ? 'en' : 'hi'),
                child: Text(Lang.code.value == 'hi' ? 'English' : 'हिंदी'),
              ),
            ),
            SizedBox(height: 32),
            Text(t('Iraj Core'), style: Theme.of(context).textTheme.headlineMedium),
            SizedBox(height: 8),
            Text(t('Sign in with the account you use on the web.')),
            SizedBox(height: 24),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: t('Email or mobile number'),
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            if (askSecret)
              TextField(
                controller: _secret,
                obscureText: !_byCode,
                keyboardType:
                    _byCode ? TextInputType.number : TextInputType.visiblePassword,
                decoration: InputDecoration(
                  labelText: _byCode ? t('The 6-digit code') : t('Password'),
                  border: OutlineInputBorder(),
                ),
              ),
            SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : (askSecret ? _signIn : _sendCode),
              child: Text(askSecret ? t('Sign in') : t('Email me a code')),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _byCode = !_byCode;
                        _codeSent = false;
                        _secret.clear();
                      }),
              child: Text(_byCode ? t('Use my password') : t('Sign in with a code instead')),
            ),
          ],
        ),
      ),
    );
  }
}
