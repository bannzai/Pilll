import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/provider/auth.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/root.dart';
import 'package:riverpod/riverpod.dart';

import '../helper/fake.dart';

void main() {
  /// 利用者の通知を userChanges から受け取り、FirebaseAuth の currentUser が currentUserID の利用者 (null は未ログイン) を返す ProviderContainer を返す
  ProviderContainer containerWithUserChanges({required StreamController<firebase_auth.User?> userChanges, required String? currentUserID}) {
    final container = ProviderContainer(
      overrides: [
        firebaseUserStateProvider.overrideWith((ref) => userChanges.stream),
        firebaseAuthProvider.overrideWithValue(
          FakeFirebaseAuth(fakeCurrentUser: currentUserID == null ? null : FakeFirebaseAuthUser(fakeUID: currentUserID)),
        ),
      ],
    );
    addTearDown(userChanges.close);
    addTearDown(container.dispose);
    container.listen(databaseProvider, (_, __) {});
    return container;
  }

  group('#databaseProvider', () {
    test('最初の通知が届く前は currentUser の利用者に接続し、同じ ID の利用者の通知が何回届いても接続を作り直さない', () async {
      final userChanges = StreamController<firebase_auth.User?>();
      final container = containerWithUserChanges(userChanges: userChanges, currentUserID: 'user_1');
      final databaseBeforeNotification = container.read(databaseProvider);
      expect(databaseBeforeNotification.userIDOrNull, 'user_1');

      for (final notifiedUser in [FakeFirebaseAuthUser(fakeUID: 'user_1'), FakeFirebaseAuthUser(fakeUID: 'user_1')]) {
        userChanges.add(notifiedUser);
        await container.pump();

        expect(container.read(firebaseUserStateProvider).value, same(notifiedUser));
        expect(container.read(databaseProvider), same(databaseBeforeNotification));
      }
    });

    test('未ログインからログインした時と、別の ID の利用者に変わった時は、新しい利用者に接続する', () async {
      final userChanges = StreamController<firebase_auth.User?>();
      final container = containerWithUserChanges(userChanges: userChanges, currentUserID: null);
      expect(container.read(databaseProvider).userIDOrNull, isNull);

      for (final userID in ['user_1', 'user_2']) {
        userChanges.add(FakeFirebaseAuthUser(fakeUID: userID));
        await container.pump();

        expect(container.read(databaseProvider).userIDOrNull, userID);
      }
    });

    test('ログアウトの通知が届くと、利用者のいない接続になる', () async {
      final userChanges = StreamController<firebase_auth.User?>();
      final container = containerWithUserChanges(userChanges: userChanges, currentUserID: null);
      userChanges.add(FakeFirebaseAuthUser(fakeUID: 'user_1'));
      await container.pump();
      expect(container.read(databaseProvider).userIDOrNull, 'user_1');

      userChanges.add(null);
      await container.pump();

      expect(container.read(databaseProvider).userIDOrNull, isNull);
    });
  });

  group('#refreshAppProvider', () {
    test('エラー画面の再読み込みでは、利用者が同じでも接続を作り直す', () async {
      final container = containerWithUserChanges(userChanges: StreamController(), currentUserID: 'user_1');
      final databaseBeforeRefresh = container.read(databaseProvider);

      container.invalidate(refreshAppProvider);
      await container.pump();

      expect(container.read(databaseProvider), isNot(same(databaseBeforeRefresh)));
      expect(container.read(databaseProvider).userIDOrNull, 'user_1');
    });
  });
}
