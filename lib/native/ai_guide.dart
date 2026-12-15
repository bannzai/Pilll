import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/features/error/alert_error.dart';
import 'package:pilll/native/channel.dart';

/// 文章から操作を読み取る端末内の言語モデル (ios/Runner/AIGuide.swift) を、今この端末で使えるか。
/// モデルの準備の完了や Apple Intelligence の有効・無効の切り替えで変わるため、読む画面が閉じたら捨て、次に開いた時に読み直す
final isAIGuideAvailableProvider = FutureProvider.autoDispose(
  (ref) => isAIGuideAvailable(),
);

/// [requestAIGuideAnswer] を画面に渡す。Widget テストで端末内の言語モデルを呼ばずに差し替えるため
final requestAIGuideAnswerProvider = Provider((ref) => requestAIGuideAnswer);

/// 文章から操作を読み取る端末内の言語モデルを、今この端末で使えるかを返す。
/// iOS 以外・Simulator・iOS 26 未満・Apple Intelligence に対応しない端末・Apple Intelligence が無効・モデルの準備中の時は false
Future<bool> isAIGuideAvailable() async {
  // dart:io の Platform.isIOS ではなく defaultTargetPlatform で見る。端末では同じ値になり、テストで debugDefaultTargetPlatformOverride により iOS の経路を通せるため
  if (defaultTargetPlatform != TargetPlatform.iOS) {
    return false;
  }
  return (await methodChannel.invokeMethod<Map<dynamic, dynamic>>(
        'isAIGuideAvailable',
      ))?['isAIGuideAvailable'] ==
      true;
}

/// 利用者が書いた [text] を端末内の言語モデルに渡し、読み取った操作と値を返す。
/// 返す Map のキーと値は ios/Runner/AIGuide.swift の AIGuide.answer が決める。値の検証は aiGuideProposal が行う。
/// モデルの呼び出しに失敗した時は、iOS が返したメッセージを持つ [AlertError] を投げる
Future<Map<String, dynamic>> requestAIGuideAnswer({
  required String text,
}) async {
  final result = await methodChannel.invokeMethod<Map<dynamic, dynamic>>(
    'requestAIGuideAnswer',
    {'text': text},
  );
  if (result?['result'] != 'success') {
    // iOS 側は failure の時に必ず message を返す。null になるのは MethodChannel の応答そのものが無い時だけで、その時に原因を辿れるようメソッド名を出す
    throw AlertError(
      result?['message'].toString() ?? 'requestAIGuideAnswer returned null',
    );
  }
  return Map<String, dynamic>.from(result?['answer']);
}
