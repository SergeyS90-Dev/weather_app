import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/screens/feed_screen.dart';
import 'package:weather_app/screens/profile_screen.dart';
import 'package:weather_app/screens/weather_post_card.dart';
import 'package:weather_app/theme/app_theme.dart';
import 'package:weather_app/view_models/posts_view_model.dart';
import 'package:weather_app/view_models/profile_view_model.dart';

import 'helpers/fake_post_storage.dart';
import 'helpers/fake_profile_storage.dart';
import 'helpers/fake_weather_service.dart';

void main() {
  for (final width in [320.0, 1440.0]) {
    testWidgets('Лента и профиль: ширина $width, длинный комментарий', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final profile = ProfileViewModel(
        FakeProfileStorage()
          ..value = const UserProfile(
            name: 'Пользователь с длинным именем',
            city: 'Москва',
            about: 'Люблю долгие прогулки и наблюдения за погодой.',
          ),
      );
      final posts = PostsViewModel(FakePostStorage());
      addTearDown(profile.dispose);
      addTearDown(posts.dispose);
      await profile.loadProfile();
      await posts.loadPosts();
      final comment = List.filled(
        35,
        'Длинный комментарий о погоде и прогулке.',
      ).join(' ');
      await posts.createPost(
        weather: sampleWeather,
        author: profile.profile,
        comment: comment,
      );
      for (final screen in [
        FeedScreen(postsViewModel: posts, onOwnAuthorTap: () {}),
        ProfileScreen(
          viewModel: profile,
          postsViewModel: posts,
          onOwnAuthorTap: () {},
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.atmospheric,
            home: Scaffold(body: screen),
          ),
        );
        await tester.pumpAndSettle();
        if (screen is ProfileScreen) {
          final card = tester.getRect(find.byKey(const Key('profile_card')));
          expect(card.width, lessThanOrEqualTo(760));
          expect(card.center.dx, closeTo(width / 2, 1));
          final edit = tester.getRect(
            find.widgetWithText(OutlinedButton, 'Редактировать профиль'),
          );
          expect(edit.width, lessThan(card.width));
          await tester.scrollUntilVisible(
            find.text(comment),
            200,
            scrollable: find.byType(Scrollable).first,
          );
        }
        expect(tester.takeException(), isNull);
        final card = tester.getRect(find.byType(WeatherPostCard).first);
        expect(card.width, lessThanOrEqualTo(760));
        expect(card.left, closeTo(width == 320 ? 16 : 340, 1));
        final text = tester.widget<Text>(find.text(comment));
        expect(text.maxLines, isNull);
        expect(text.overflow, isNot(TextOverflow.ellipsis));
        expect(tester.getSize(find.text(comment)).height, greaterThan(100));
      }
    });
  }
}
