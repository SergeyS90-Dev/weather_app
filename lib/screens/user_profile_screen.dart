import 'atmospheric_list.dart';

import 'package:flutter/material.dart';

import '../models/user_profile.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key, required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Профиль пользователя')),
      body: AtmosphericList(
        children: [
          const Text('Демонстрационный пользователь'),
          const SizedBox(height: 16),
          Text('Имя: ${profile.name}'),
          const SizedBox(height: 12),
          Text('Город: ${profile.city}'),
          const SizedBox(height: 12),
          Text('О себе: ${profile.about}'),
        ],
      ),
    );
  }
}
