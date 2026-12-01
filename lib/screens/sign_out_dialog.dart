import 'package:flutter/material.dart';

import '../view_models/auth_view_model.dart';

Future<void> showSignOutDialog(BuildContext context, AuthViewModel auth) {
  auth.clearError();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ListenableBuilder(
      listenable: auth,
      builder: (context, _) => PopScope(
        canPop: !auth.busy,
        child: AlertDialog(
          title: const Text('Выйти из аккаунта?'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Локальные данные сохранятся'),
              if (auth.busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
              if (auth.error != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    auth.error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: auth.busy ? null : () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: auth.busy ? null : auth.signOut,
              child: const Text('Выйти'),
            ),
          ],
        ),
      ),
    ),
  );
}
