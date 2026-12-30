import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_error.dart';
import '../auth/session.dart';
import '../l10n/lang.dart';

/// Shows what went wrong in the server's own words; a lapsed sign-in goes
/// back to the sign-in screen.
void showError(BuildContext context, WidgetRef ref, Object error) {
  final e = ApiError.from(error);
  if (e.signedOut) {
    ref.read(sessionProvider.notifier).signedOutElsewhere();
    return;
  }
  final message = e.needsUpdate
      ? t('Please update Iraj Core from the Play Store to keep using it.')
      : e.message;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void showDone(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// A whole screen that couldn't load, with a way to try again.
class LoadFailed extends StatelessWidget {
  const LoadFailed({super.key, required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ApiError.from(error).message, textAlign: TextAlign.center),
            SizedBox(height: 16),
            FilledButton(onPressed: retry, child: Text(t('Try again'))),
          ],
        ),
      ),
    );
  }
}
