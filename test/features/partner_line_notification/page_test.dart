import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/components/molecules/indicator.dart';
import 'package:pilll/entity/setting.codegen.dart';
import 'package:pilll/features/partner_line_notification/components/partner_notification_time_row.dart';
import 'package:pilll/features/partner_line_notification/page.dart';
import 'package:pilll/provider/partner_line_link.dart';
import 'package:pilll/provider/setting.dart';

import '../../helper/mock.mocks.dart';

void main() {
  /// 連携の状態 partnerLineLinkedDateTime と文面 partnerNotificationMessage で PartnerLineNotificationPage を表示する Widget を返す
  Widget subject({
    required Future<DateTime?> Function() partnerLineLinkedDateTime,
    required String? partnerNotificationMessage,
  }) {
    return ProviderScope(
      overrides: [
        settingProvider.overrideWith(
          (ref) => Stream.value(
            Setting(
              pillNumberForFromMenstruation: 22,
              durationMenstruation: 4,
              isOnReminder: true,
              timezoneDatabaseName: null,
              reminderTimes: const [ReminderTime(hour: 21, minute: 0)],
              partnerNotificationTime: null,
              partnerNotificationMessage: partnerNotificationMessage,
            ),
          ),
        ),
        setSettingProvider.overrideWith((ref) => MockSetSetting()),
        partnerLineLinkedDateTimeProvider
            .overrideWith((ref) => partnerLineLinkedDateTime()),
        issuePartnerLineLinkCodeProvider.overrideWith((ref) =>
            IssuePartnerLineLinkCode(
                firebaseFunctions: MockFirebaseFunctions())),
        unlinkPartnerLineProvider.overrideWith((ref) =>
            UnlinkPartnerLine(firebaseFunctions: MockFirebaseFunctions())),
      ],
      child: Consumer(
        // 画面は settingProvider の値がある前提で開かれるため、値が届いてから表示する
        builder: (context, ref, _) => MaterialApp(
          home: ref.watch(settingProvider).hasValue
              ? const PartnerLineNotificationPage()
              : const SizedBox(),
        ),
      ),
    );
  }

  group('#PrimaryButton', () {
    testWidgets('連携していない時は、招待するボタンを表示する', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => null,
        partnerNotificationMessage: null,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(PrimaryButton), findsOneWidget);
    });

    testWidgets('連携中は、招待するボタンを表示しない', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => DateTime.utc(2026, 12, 5),
        partnerNotificationMessage: null,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(PrimaryButton), findsNothing);
    });
  });

  group('#RedTextButton', () {
    testWidgets('連携中は、連携をやめるボタンを表示する', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => DateTime.utc(2026, 12, 5),
        partnerNotificationMessage: null,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(RedTextButton), findsOneWidget);
    });

    testWidgets('連携していない時は、連携をやめるボタンを表示しない', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => null,
        partnerNotificationMessage: null,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(RedTextButton), findsNothing);
    });
  });

  group('#Indicator', () {
    testWidgets('連携の状態を読み込んでいる間は、読み込み中の表示だけを出す', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () =>
            Future.delayed(const Duration(seconds: 5), () => null),
        partnerNotificationMessage: null,
      ));
      await tester.pump();
      await tester.pump();

      expect(find.byType(Indicator), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.byType(RedTextButton), findsNothing);

      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('#Text', () {
    testWidgets('連携の状態の読み込みに失敗したら、エラーの内容を表示し、招待と解除のボタンを出さない', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => throw Exception('連携を読み込めませんでした'),
        partnerNotificationMessage: null,
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('連携を読み込めませんでした'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.byType(RedTextButton), findsNothing);
    });
  });

  group('#Text FirebaseFunctionsException', () {
    testWidgets('サーバーの関数がエラーを返したら、サーバーの文だけを表示し、スタックトレースを表示しない', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => throw FirebaseFunctionsException(
          code: 'internal',
          message: 'パートナーとの連携を読み込めませんでした',
          stackTrace: StackTrace.fromString('#0 stackTraceLine'),
        ),
        partnerNotificationMessage: null,
      ));
      await tester.pumpAndSettle();

      expect(find.text('パートナーとの連携を読み込めませんでした'), findsOneWidget);
      expect(find.textContaining('stackTraceLine'), findsNothing);
    });
  });

  group('#TextField', () {
    testWidgets('保存済みの文面があれば、入力欄にその文面を表示する', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => null,
        partnerNotificationMessage: 'お薬のんだ？',
      ));
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
          'お薬のんだ？');
    });

    testWidgets('文面が未保存なら、入力欄に初期の文面 (空でない) を表示する', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => null,
        partnerNotificationMessage: null,
      ));
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
          isNotEmpty);
    });
  });

  group('#PartnerNotificationTimeRow', () {
    testWidgets('連携の状態に関わらず、知らせる時刻の行を表示する', (tester) async {
      await tester.pumpWidget(subject(
        partnerLineLinkedDateTime: () async => null,
        partnerNotificationMessage: null,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(PartnerNotificationTimeRow), findsOneWidget);
    });
  });
}
