import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../models/weather.dart';
import '../view_models/posts_view_model.dart';

class CreatePostDialog extends StatefulWidget {
  const CreatePostDialog({
    super.key,
    required this.weather,
    required this.author,
    required this.viewModel,
  });
  final Weather weather;
  final UserProfile author;
  final PostsViewModel viewModel;

  @override
  State<CreatePostDialog> createState() => _CreatePostDialogState();
}

class _CreatePostDialogState extends State<CreatePostDialog> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await widget.viewModel.createPost(
      weather: widget.weather,
      author: widget.author,
      comment: _comment.text,
    );
    if (success && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, child) {
        final model = widget.viewModel;
        final weather = widget.weather;
        return PopScope(
          canPop: !model.isSaving,
          child: AlertDialog(
            title: const Text('Поделиться погодой'),
            content: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${weather.city} • ${weather.temperature.toStringAsFixed(1)} °C • ${weather.description}',
                    ),
                    Text('Ветер: ${weather.windSpeed.toStringAsFixed(1)} м/с'),
                    Text(
                      'Данные на ${weather.time.replaceFirst('T', ' ')} (Москва)',
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Запись сохранится только в этом браузере. Другие пользователи её не получат.',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('post_comment'),
                      controller: _comment,
                      enabled: !model.isSaving,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Комментарий',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.all(16),
                        errorMaxLines: 3,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Введите комментарий'
                          : null,
                    ),
                    if (model.loadError != null) ...[
                      Text(model.loadError!),
                      TextButton(
                        onPressed: model.isLoading ? null : model.loadPosts,
                        child: const Text('Повторить загрузку записей'),
                      ),
                    ],
                    if (model.saveError != null) Text(model.saveError!),
                    if (model.isSaving || model.isLoading)
                      const LinearProgressIndicator(),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: model.isSaving
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: model.canCreate ? _save : null,
                child: const Text('Сохранить запись'),
              ),
            ],
          ),
        );
      },
    );
  }
}
