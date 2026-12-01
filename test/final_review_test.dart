import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/screens/auth_screen.dart';
import 'package:weather_app/screens/settings_screen.dart';
import 'package:weather_app/screens/user_profile_screen.dart';
import 'package:weather_app/screens/profile_edit_dialog.dart';
import 'package:weather_app/screens/create_post_dialog.dart';
import 'package:weather_app/theme/app_theme.dart';
import 'package:weather_app/view_models/auth_view_model.dart';
import 'package:weather_app/view_models/profile_view_model.dart';
import 'package:weather_app/view_models/posts_view_model.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_profile_storage.dart';
import 'helpers/fake_post_storage.dart';
import 'helpers/fake_weather_service.dart';

void main() {
  testWidgets(
    'Дополнительные экраны и формы читаемы и прокручиваются на 320x400',
    (tester) async {
      tester.view.physicalSize = const Size(320, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = AuthViewModel(FakeAuthService());
      final profile = ProfileViewModel(FakeProfileStorage());
      final posts = PostsViewModel(FakePostStorage());
      addTearDown(auth.dispose);
      addTearDown(profile.dispose);
      addTearDown(posts.dispose);
      await posts.loadPosts();
      for (final screen in <Widget>[
        SettingsScreen(authViewModel: auth),
        UserProfileScreen(
          profile: UserProfile(
            name: 'Длинное имя пользователя',
            city: 'Москва',
            about: List.filled(30, 'Подробное описание.').join(' '),
          ),
        ),
        AuthScreen(viewModel: auth),
        Scaffold(
          body: Center(child: ProfileEditDialog(viewModel: profile)),
        ),
        Scaffold(
          body: Center(
            child: CreatePostDialog(
              weather: sampleWeather,
              author: const UserProfile.empty(),
              viewModel: posts,
            ),
          ),
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.atmospheric, home: screen),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (screen is AuthScreen) {
          await tester.tap(find.text('Создать аккаунт'));
          await tester.pumpAndSettle();
        }
        if (find.byType(Form).evaluate().isNotEmpty) {
          tester.state<FormState>(find.byType(Form)).validate();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(find.byType(Scrollable), findsWidgets);
      }
    },
  );

  test('AuthViewModel игнорирует обращения после dispose', () {
    final model = AuthViewModel(FakeAuthService());
    model.dispose();
    expect(model.restore, returnsNormally);
    expect(model.clearError, returnsNormally);
  });
}
