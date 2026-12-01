import 'package:flutter/material.dart';

import '../view_models/profile_view_model.dart';
import '../theme/app_theme.dart';
import 'profile_photo_view.dart';

class ProfilePhotoControl extends StatefulWidget {
  const ProfilePhotoControl({super.key, required this.viewModel});
  final ProfileViewModel viewModel;

  @override
  State<ProfilePhotoControl> createState() => _ProfilePhotoControlState();
}

class _ProfilePhotoControlState extends State<ProfilePhotoControl> {
  final _focusTracker = FocusNode(canRequestFocus: false, skipTraversal: true);
  bool _showFocus = false;
  ProfileViewModel get viewModel => widget.viewModel;

  @override
  void dispose() {
    _focusTracker.dispose();
    super.dispose();
  }

  Widget _trackFocus(Widget child) => FocusableActionDetector(
    focusNode: _focusTracker,
    onShowFocusHighlight: (value) {
      if (_showFocus != value) setState(() => _showFocus = value);
    },
    child: child,
  );

  Future<void> _remove(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить фото?'),
        content: const Text('Имя, город и записи сохранятся'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await viewModel.removePhoto();
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = viewModel.photoBytes != null;
    final label = hasPhoto ? 'Изменить фото' : 'Добавить фото';
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          key: const Key('avatar_focus_ring'),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              width: 2,
              color: _showFocus && !viewModel.isBusy
                  ? AppTheme.amber
                  : Colors.transparent,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.surface,
                      border: Border.all(color: AppTheme.amber, width: 2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: ProfilePhotoView(bytes: viewModel.photoBytes),
                    ),
                  ),
                  if (hasPhoto)
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: AppTheme.amber,
                        child: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: AppTheme.background,
                        ),
                      ),
                    ),
                  if (viewModel.isChangingPhoto || viewModel.isLoading)
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xCC101923),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label),
        Text(
          'До 500 КБ',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
    if (!hasPhoto) {
      return _trackFocus(
        TextButton(
          key: const Key('avatar_action'),
          onPressed: viewModel.isBusy ? null : viewModel.choosePhoto,
          style: ButtonStyle(
            side: const WidgetStatePropertyAll(BorderSide.none),
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? Colors.transparent
                  : null,
            ),
          ),
          child: Tooltip(
            message: 'Добавить фотографию с устройства',
            child: content,
          ),
        ),
      );
    }
    return _trackFocus(
      Theme(
        data: Theme.of(context).copyWith(focusColor: Colors.transparent),
        child: PopupMenuButton<String>(
          key: const Key('avatar_action'),
          enabled: !viewModel.isBusy,
          tooltip: 'Изменить фотографию профиля',
          padding: const EdgeInsets.all(8),
          onSelected: (action) {
            if (action == 'replace') {
              viewModel.choosePhoto();
            } else {
              _remove(context);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'replace', child: Text('Заменить фото')),
            PopupMenuItem(value: 'remove', child: Text('Удалить фото')),
          ],
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Semantics(
              button: true,
              enabled: !viewModel.isBusy,
              label: 'Изменить фотографию профиля',
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
