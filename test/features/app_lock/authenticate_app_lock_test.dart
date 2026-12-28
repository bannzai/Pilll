import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pilll/features/app_lock/authenticate_app_lock.dart';
import 'package:pilll/features/error/alert_error.dart';

import 'fake_local_authentication.dart';

void main() {
  group('#AuthenticateAppLock', () {
    test('本人確認が通ったら true を返す', () async {
      final localAuthentication = FakeLocalAuthentication(() async => true);

      expect(
          await AuthenticateAppLock(localAuthentication: localAuthentication)(),
          isTrue);
      expect(localAuthentication.localizedReason, 'アプリのロックのために、端末の本人確認をします');
      expect(localAuthentication.androidAuthMessages?.signInTitle, '本人確認');
      // 生体認証を設定していない端末でも、端末のパスコードで通れるようにする
      expect(localAuthentication.biometricOnly, isFalse);
    });

    test('本人でないと判定されたら false を返す', () async {
      expect(
          await AuthenticateAppLock(
              localAuthentication:
                  FakeLocalAuthentication(() async => false))(),
          isFalse);
    });

    for (final code in [
      LocalAuthExceptionCode.userCanceled,
      LocalAuthExceptionCode.systemCanceled,
      LocalAuthExceptionCode.timeout,
      LocalAuthExceptionCode.authInProgress,
    ]) {
      test('${code.name} で終わったら例外にせず false を返す', () async {
        expect(
          await AuthenticateAppLock(
            localAuthentication: FakeLocalAuthentication(
                () async => throw LocalAuthException(code: code)),
          )(),
          isFalse,
        );
      });
    }

    test('端末に本人確認の方法が設定されていない時は、設定の仕方を案内する例外を投げる', () async {
      await expectLater(
        AuthenticateAppLock(
          localAuthentication: FakeLocalAuthentication(
            () async => throw const LocalAuthException(
                code: LocalAuthExceptionCode.noCredentialsSet),
          ),
        )(),
        throwsA(isA<AlertError>().having(
          (error) => error.displayedMessage,
          'displayedMessage',
          '端末に画面ロックが設定されていません。端末の設定で顔認証・指紋認証またはパスコードを設定してから、もう一度お試しください',
        )),
      );
    });

    test('ほかの理由で本人確認ができなかった時は、その例外をそのまま投げる', () async {
      await expectLater(
        AuthenticateAppLock(
          localAuthentication: FakeLocalAuthentication(
            () async => throw const LocalAuthException(
                code: LocalAuthExceptionCode.temporaryLockout),
          ),
        )(),
        throwsA(isA<LocalAuthException>()),
      );
    });
  });
}
