import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

/// 端末の本人確認の代わり。[onAuthenticate] の結果を返し、呼ばれた回数と渡された値を覚える
class FakeLocalAuthentication extends Fake implements LocalAuthentication {
  FakeLocalAuthentication(this.onAuthenticate);

  /// 本人確認の結果を作る処理。途中で結果を変えるテストのために差し替えられる
  Future<bool> Function() onAuthenticate;

  /// 本人確認を求められた回数
  int authenticateCallCount = 0;

  /// 最後に渡された、本人確認の理由の文
  String? localizedReason;

  /// 最後に渡された、生体認証だけに限るかどうか
  bool? biometricOnly;

  /// 最後に渡された、Android のダイアログの文言
  AndroidAuthMessages? androidAuthMessages;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<AuthMessages> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) {
    authenticateCallCount += 1;
    this.localizedReason = localizedReason;
    this.biometricOnly = biometricOnly;
    androidAuthMessages = authMessages.whereType<AndroidAuthMessages>().single;
    return onAuthenticate();
  }
}
