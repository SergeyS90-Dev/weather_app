import 'atmospheric_list.dart';

import 'package:flutter/material.dart';

import '../view_models/auth_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.authViewModel});
  final AuthViewModel? authViewModel;

  @override
  Widget build(BuildContext context) {
    final auth = authViewModel;
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListenableBuilder(
        listenable: Listenable.merge([auth]),
        builder: (context, child) => AtmosphericList(
          children: [
            const Text('О приложении', style: TextStyle(fontSize: 22)),
            const SizedBox(height: 16),
            const Text('«Погода рядом» — учебное приложение.'),
            const SizedBox(height: 16),
            const Text(
              'Профиль, фото и записи хранятся локально отдельно для каждого аккаунта. Они не синхронизируются между устройствами.',
            ),
            const SizedBox(height: 16),
            const Text(
              'Город в профиле — информация о вас. Экран погоды показывает Москву.',
            ),
            const SizedBox(height: 16),
            const Text(
              'Источник погоды: Open-Meteo. Температура в °C, ветер в м/с.',
            ),
            if (auth != null) ...[
              const SizedBox(height: 24),
              Text('Email: ${auth.user?.email ?? ''}'),
              if (auth.error != null) Text(auth.error!),
              if (auth.busy) const LinearProgressIndicator(),
              FilledButton.icon(
                onPressed: auth.busy ? null : auth.signOut,
                icon: const Icon(Icons.logout),
                label: const Text('Выйти'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
