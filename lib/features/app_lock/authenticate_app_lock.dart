import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';
import 'package:pilll/features/error/alert_error.dart';
import 'package:pilll/features/localizations/l.dart';

/// 端末の本人確認を行うプラグイン。テストで差し替えるために Provider にしている。
final localAuthenticationProvider = Provider<LocalAuthentication>((ref) => LocalAuthentication());

/// アプリのロックのための、端末の本人確認。
final authenticateAppLockProvider = Provider<AuthenticateAppLock>(
  (ref) => AuthenticateAppLock(localAuthentication: ref.watch(localAuthenticationProvider)),
);

/// 端末の本人確認 (生体認証か、端末のパスコード・PIN・パターン) を求める。
class AuthenticateAppLock {
  /// 端末の本人確認を行うプラグイン
  final LocalAuthentication localAuthentication;

  AuthenticateAppLock({required this.localAuthentication});

  /// 本人確認が通ったら true、本人でないと判定されたかキャンセルされたら false を返す。
  /// 端末に本人確認の方法が設定されていない時は、設定の仕方を案内する [AlertError] を投げる。
  /// それ以外で本人確認ができなかった時は [LocalAuthException] を投げる。
  Future<bool> call() async {
    try {
      return await localAuthentication.authenticate(
        localizedReason: L.appLockAuthenticationReason,
        authMessages: [
          const IOSAuthMessages(),
          // signInHint は渡さないと英語の既定の文が出る。題と理由の文だけで足りるため空にする
          AndroidAuthMessages(signInTitle: L.appLockAuthenticationTitle, signInHint: ''),
        ],
      );
    } on LocalAuthException catch (error) {
      switch (error.code) {
        case LocalAuthExceptionCode.userCanceled:
        case LocalAuthExceptionCode.systemCanceled:
        case LocalAuthExceptionCode.timeout:
        case LocalAuthExceptionCode.authInProgress:
          return false;
        case LocalAuthExceptionCode.noCredentialsSet:
          throw AlertError(L.appLockUnavailable);
        default:
          rethrow;
      }
    }
  }
}
