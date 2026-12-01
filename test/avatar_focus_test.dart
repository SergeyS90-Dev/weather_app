import 'package:flutter/services.dart';

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/models/user_profile.dart';
import 'package:weather_app/screens/profile_photo_control.dart';
import 'package:weather_app/theme/app_theme.dart';
import 'package:weather_app/view_models/profile_view_model.dart';

import 'helpers/fake_photo_picker.dart';
import 'helpers/fake_profile_storage.dart';

void main() {
  for (final hasPhoto in [false, true]) {
    testWidgets(
      'Круглый фокус, один Tab и Enter/Space/Escape: фото=$hasPhoto',
      (tester) async {
        final nextFocus = FocusNode();
        addTearDown(nextFocus.dispose);
        final picker = FakePhotoPicker();
        final storage = FakeProfileStorage();
        if (hasPhoto) {
          final bytes = await tester.runAsync(
            () => makeTestPhoto(const ui.Color(0xFF336699)),
          );
          storage.value = UserProfile(
            name: '',
            city: '',
            about: '',
            photoBase64: base64Encode(bytes!),
          );
        }
        final model = ProfileViewModel(storage, photoPicker: picker);
        addTearDown(model.dispose);
        await tester.runAsync(model.loadProfile);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.atmospheric,
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ProfilePhotoControl(viewModel: model),
                    TextButton(
                      focusNode: nextFocus,
                      onPressed: () {},
                      child: const Text('Следующий элемент'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final ring = find.byKey(const Key('avatar_focus_ring'));
        final before = tester.getRect(ring);
        void expectAvatarHasPrimaryFocus() {
          final action = tester.element(find.byKey(const Key('avatar_action')));
          final primaryContext = FocusManager.instance.primaryFocus!.context!;
          var insideAction = identical(primaryContext, action);
          primaryContext.visitAncestorElements((element) {
            insideAction = insideAction || identical(element, action);
            return true;
          });
          expect(insideAction, isTrue);
          expect(nextFocus.hasFocus, isFalse);
        }

        BoxDecoration decoration() =>
            tester.widget<DecoratedBox>(ring).decoration as BoxDecoration;
        expect(decoration().shape, BoxShape.circle);
        expect(decoration().border!.top.color, Colors.transparent);
        expect(before.size, const Size(108, 108));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expectAvatarHasPrimaryFocus();
        expect(decoration().border!.top.color, AppTheme.amber);
        expect(decoration().border!.top.width, 2);
        expect(tester.getRect(ring), before);
        if (!hasPhoto) {
          final button = tester.widget<TextButton>(
            find.byKey(const Key('avatar_action')),
          );
          expect(
            button.style!.overlayColor!.resolve({WidgetState.focused}),
            Colors.transparent,
          );
          expect(
            button.style!.side!.resolve({WidgetState.focused}),
            BorderSide.none,
          );
        } else {
          expect(
            Theme.of(tester.element(find.byKey(const Key('avatar_action'))))
                .focusColor,
            Colors.transparent,
          );
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        if (hasPhoto) {
          expect(find.text('Заменить фото'), findsOneWidget);
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(find.text('Заменить фото'), findsNothing);
        } else {
          expect(picker.calls, 1);
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(decoration().border!.top.color, Colors.transparent);
        expect(nextFocus.hasPrimaryFocus, isTrue);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();
        expectAvatarHasPrimaryFocus();
        expect(decoration().border!.top.color, AppTheme.amber);
        expect(tester.getRect(ring), before);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        if (hasPhoto) {
          expect(find.text('Удалить фото'), findsOneWidget);
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        } else {
          expect(picker.calls, 2);
        }
        expect(storage.saves, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
