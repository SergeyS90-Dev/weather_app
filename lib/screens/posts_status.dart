import 'package:flutter/material.dart';

import '../view_models/posts_view_model.dart';

class PostsStatus extends StatelessWidget {
  const PostsStatus({super.key, required this.viewModel});
  final PostsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Записи сохраняются только в этом браузере и не отправляются другим пользователям.',
        ),
        if (viewModel.isLoading) const LinearProgressIndicator(),
        if (viewModel.loadError != null) ...[
          Text(viewModel.loadError!),
          TextButton(
            onPressed: viewModel.isLoading ? null : viewModel.loadPosts,
            child: const Text('Повторить загрузку записей'),
          ),
        ],
      ],
    );
  }
}
