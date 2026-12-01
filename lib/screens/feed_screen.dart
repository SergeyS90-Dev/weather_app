import 'atmospheric_list.dart';

import 'package:flutter/material.dart';

import '../models/demo_weather_posts.dart';
import '../models/weather_post.dart';
import '../view_models/posts_view_model.dart';
import 'posts_status.dart';
import 'user_profile_screen.dart';
import 'weather_post_card.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({
    super.key,
    required this.postsViewModel,
    required this.onOwnAuthorTap,
  });
  final PostsViewModel postsViewModel;
  final VoidCallback onOwnAuthorTap;

  void _openAuthor(BuildContext context, WeatherPost post) {
    if (post.isOwn(postsViewModel.uid)) {
      onOwnAuthorTap();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => UserProfileScreen(profile: post.author.profile),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: postsViewModel,
      builder: (context, child) => AtmosphericList(
        children: [
          PostsStatus(viewModel: postsViewModel),
          for (final post in postsViewModel.posts)
            WeatherPostCard(
              post: post,
              isOwn: post.isOwn(postsViewModel.uid),
              onAuthorTap: () => _openAuthor(context, post),
            ),
          for (var i = 0; i < demoWeatherPosts.length; i++)
            WeatherPostCard(
              post: demoWeatherPosts[i],
              isOwn: false,
              demoTitle: i == 0
                  ? 'Демонстрационная запись'
                  : 'Демонстрационная запись • пример ${i + 1}',
              onAuthorTap: () => _openAuthor(context, demoWeatherPosts[i]),
            ),
        ],
      ),
    );
  }
}
