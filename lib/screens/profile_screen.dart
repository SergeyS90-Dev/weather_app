import 'package:flutter/material.dart';

import '../view_models/profile_view_model.dart';
import '../view_models/posts_view_model.dart';
import '../view_models/auth_view_model.dart';
import '../theme/app_theme.dart';
import 'atmospheric_list.dart';
import 'profile_edit_dialog.dart';
import 'profile_cover.dart';
import 'profile_photo_control.dart';
import 'settings_screen.dart';
import 'sign_out_dialog.dart';
import 'weather_post_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.viewModel,
    this.postsViewModel,
    this.onOwnAuthorTap,
    this.scrollController,
    this.authViewModel,
    this.onWeatherTap,
  });
  final ProfileViewModel viewModel;
  final AuthViewModel? authViewModel;
  final PostsViewModel? postsViewModel;
  final VoidCallback? onOwnAuthorTap;
  final VoidCallback? onWeatherTap;
  final ScrollController? scrollController;

  void _edit(BuildContext context) {
    viewModel.clearSaveError();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProfileEditDialog(viewModel: viewModel),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([viewModel, postsViewModel]),
    builder: (context, child) {
      final profile = viewModel.profile;
      final posts = postsViewModel;
      final theme = Theme.of(context);
      final secondary = theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      );
      final missing = profile.name.trim().isEmpty && profile.city.trim().isEmpty
          ? 'Имя и город пока не указаны'
          : profile.name.trim().isEmpty
          ? 'Имя пока не указано'
          : 'Город пока не указан';
      return AtmosphericList(
        controller: scrollController,
        children: [
          Card(
            key: const Key('profile_card'),
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 48),
                      child: ProfileCover(),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 72,
                        left: 8,
                        right: 8,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ProfilePhotoControl(viewModel: viewModel),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (viewModel.photoError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              viewModel.photoError!,
                              key: const Key('photo_error'),
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                        ),
                      if (viewModel.loadError != null) ...[
                        Text(viewModel.loadError!),
                        TextButton(
                          onPressed: viewModel.isBusy
                              ? null
                              : viewModel.loadProfile,
                          child: const Text('Повторить загрузку профиля'),
                        ),
                      ],
                      Text(
                        profile.isComplete ? profile.name : 'Мой профиль',
                        style: theme.textTheme.headlineMedium,
                      ),
                      if (!profile.isComplete && profile.name.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(profile.name),
                        ),
                      if (profile.city.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                color: AppTheme.amber,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  profile.city,
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (profile.about.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(profile.about),
                        ),
                      const SizedBox(height: 16),
                      if (!profile.isComplete)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: Color(0xFF263747),
                            border: Border(
                              left: BorderSide(color: AppTheme.amber, width: 3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(missing),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: viewModel.isBusy
                                    ? null
                                    : () => _edit(context),
                                child: const Text('Заполнить профиль'),
                              ),
                            ],
                          ),
                        )
                      else
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: viewModel.isBusy
                                ? null
                                : () => _edit(context),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Редактировать профиль'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Настройки'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(authViewModel: authViewModel),
              ),
            ),
          ),
          if (authViewModel != null)
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Выйти из аккаунта'),
              onTap: () => showSignOutDialog(context, authViewModel!),
            ),
          if (posts != null) ...[
            const SizedBox(height: 24),
            Text('Мои записи', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            if (posts.isLoading) const LinearProgressIndicator(),
            if (posts.loadError != null) ...[
              Text(posts.loadError!),
              TextButton(
                onPressed: posts.isLoading ? null : posts.loadPosts,
                child: const Text('Повторить загрузку записей'),
              ),
            ],
            if (posts.hasLoaded &&
                posts.posts.isEmpty &&
                !posts.isLoading &&
                posts.loadError == null)
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.note_alt_outlined,
                        color: AppTheme.amber,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Записей пока нет',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Сохраните погоду и свой комментарий — первая запись появится здесь',
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: onWeatherTap,
                        child: const Text('Перейти к погоде'),
                      ),
                    ],
                  ),
                ),
              ),
            for (final post in posts.posts)
              WeatherPostCard(
                post: post,
                isOwn: post.isOwn(posts.uid),
                onAuthorTap: onOwnAuthorTap ?? () {},
              ),
          ],
          const SizedBox(height: 20),
          Text(
            'Фото и записи хранятся только в этом браузере',
            style: secondary,
          ),
        ],
      );
    },
  );
}
