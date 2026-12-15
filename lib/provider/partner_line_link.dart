import 'package:cloud_functions/cloud_functions.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/utils/functions/firebase_functions.dart';

/// パートナーの LINE と連携した日時。連携していなければ null。
/// 連携はパートナーが LINE で操作した時に変わるため、画面を開くたびにサーバーから読み直す。
final partnerLineLinkedDateTimeProvider = FutureProvider.autoDispose<DateTime?>(
  (ref) => functions.fetchPartnerLineLink(),
);

/// IssuePartnerLineLinkCode を提供する。
final issuePartnerLineLinkCodeProvider = Provider(
  (ref) => IssuePartnerLineLinkCode(firebaseFunctions: functions),
);

/// パートナーに送る招待のリンクを発行する。
class IssuePartnerLineLinkCode {
  /// 招待のリンクの発行を頼む先の Cloud Functions
  final FirebaseFunctions firebaseFunctions;

  IssuePartnerLineLinkCode({required this.firebaseFunctions});

  /// 招待のリンクの URL を返す。呼ぶたびに前のリンクは無効になる。
  Future<String> call() => firebaseFunctions.issuePartnerLineLinkCode();
}

/// UnlinkPartnerLine を提供する。
final unlinkPartnerLineProvider = Provider(
  (ref) => UnlinkPartnerLine(firebaseFunctions: functions),
);

/// パートナーの LINE との連携を消す。
class UnlinkPartnerLine {
  /// 連携の削除を頼む先の Cloud Functions
  final FirebaseFunctions firebaseFunctions;

  UnlinkPartnerLine({required this.firebaseFunctions});

  /// 連携を消す。連携していない時は何も起きない。
  Future<void> call() => firebaseFunctions.unlinkPartnerLine();
}
