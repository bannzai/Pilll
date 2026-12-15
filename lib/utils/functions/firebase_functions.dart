import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:pilll/entity/inquiry.codegen.dart';
import 'package:pilll/utils/environment.dart';

final functions = FirebaseFunctions.instanceFor(region: 'asia-northeast1');

/// お問い合わせの callable に test: true を付けるか。
/// DEBUG ビルドか、dev flavor (pilll-dev に接続する main.dev.dart 起動。TestFlight 等に配る release ビルドを含む) なら true。
/// 本番のお問い合わせチャンネルに開発中のお問い合わせを混ぜず、サーバーにテスト用チャンネル (#test-notification) へ投稿させるため。
/// dev flavor の release ビルドは kDebugMode が false になり、DEBUG ビルドの判定だけでは本番チャンネルに届いていた。
bool inquiryIsTest({required bool debugMode, required Flavor? flavor}) {
  return debugMode || flavor == Flavor.DEVELOP || flavor == Flavor.LOCAL;
}

extension FirebaseFunctionsExt on FirebaseFunctions {
  Future<String> inquiry({
    required InquiryType inquiryType,
    String? otherTypeText,
    required String email,
    required String content,
  }) async {
    final result = await httpsCallable('inquiry').call({
      'inquiryType': inquiryType.name,
      if (otherTypeText != null) 'otherTypeText': otherTypeText,
      'email': email,
      'content': content,
      if (inquiryIsTest(debugMode: kDebugMode, flavor: Environment.flavor)) 'test': true,
    });
    final response = mapToJSON(result.data);
    return response['inquiryId'] as String;
  }

  Future<bool> startPromotion({required int promotionDayCount}) async {
    final result = await httpsCallable(
      'startPromotion',
    ).call({'promotionDayCount': promotionDayCount});
    final response = mapToJSON(result.data);
    if (response['result'] != 'OK') {
      throw Exception(response['error']['message']);
    }
    return response['data']['isAlreadyExist'] as bool;
  }

  /// パートナーに送る招待のリンクを発行して返す。
  /// リンクを開くと、連携コードの文が入力済みの状態で LINE の公式アカウントのトークが開く。
  /// プレミアムでもトライアル中でもないユーザーが呼ぶと FirebaseFunctionsException を投げる。
  Future<String> issuePartnerLineLinkCode() async {
    return mapToJSON((await httpsCallable('issuePartnerLineLinkCode').call()).data)['url'] as String;
  }

  /// パートナーの LINE と連携した日時を返す。連携していなければ null を返す。
  Future<DateTime?> fetchPartnerLineLink() async {
    final linkedDateTime = mapToJSON((await httpsCallable('fetchPartnerLineLink').call()).data)['linkedDateTime'] as String?;
    if (linkedDateTime == null) {
      return null;
    }
    return DateTime.parse(linkedDateTime);
  }

  /// パートナーの LINE との連携を消す。連携していない時は何も起きない。
  Future<void> unlinkPartnerLine() async {
    await httpsCallable('unlinkPartnerLine').call();
  }
}

// Map<String, dynamic>.fromだけだとネストした子要素が_Map<Object? Object?>のままになる
// 以下のエラーを回避する _TypeError (type '_Map<Object?, Object?>' is not a subtype of type 'Map<String, dynamic>' in type cast)
Map<String, dynamic> mapToJSON(Map<dynamic, dynamic> map) {
  final newMap = <String, dynamic>{};
  for (final key in map.keys) {
    final value = map[key];
    final newKey = key.toString();
    if (value is Map) {
      newMap[newKey] = mapToJSON(value);
    } else if (value is List) {
      newMap[newKey] = value.map((e) {
        if (e is Map) {
          return mapToJSON(e);
        }
        return e;
      }).toList();
    } else {
      newMap[newKey] = value;
    }
  }
  return newMap;
}
