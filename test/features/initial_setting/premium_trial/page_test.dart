import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/components/atoms/button.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_type.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/entity/user.codegen.dart';
import 'package:pilll/features/initial_setting/initial_setting_state_notifier.dart';
import 'package:pilll/features/initial_setting/premium_trial/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/batch.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/pill_sheet_group.dart';
import 'package:pilll/provider/pill_sheet_modified_history.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/provider/setting.dart';
import 'package:pilll/provider/shared_preferences.dart';
import 'package:pilll/provider/user.dart';
import 'package:pilll/provider/yaz_flex_initial_setting_attribute.dart';
import 'package:pilll/utils/analytics.dart';
import 'package:pilll/utils/datetime/day.dart';
import 'package:pilll/utils/error_log.dart';
import 'package:pilll/utils/local_notification.dart';
import 'package:pilll/utils/shared_preference/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart';

import '../../../helper/mock.mocks.dart';

/// 端末の代わりに、予約中の通知をメモリに持つプラグイン
class _InMemoryNotificationsPlugin extends Fake
    implements FlutterLocalNotificationsPlugin {
  /// 通知の ID ごとの、予約中の通知
  final Map<int, PendingNotificationRequest> pendingNotificationRequestsByID =
      {};

  @override
  Future<void> zonedSchedule(
    int id,
    String? title,
    String? body,
    TZDateTime scheduledDate,
    NotificationDetails notificationDetails, {
    required AndroidScheduleMode androidScheduleMode,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    pendingNotificationRequestsByID[id] =
        PendingNotificationRequest(id, title, body, payload);
  }

  @override
  Future<void> cancel(int id, {String? tag}) async {
    pendingNotificationRequestsByID.remove(id);
  }

  @override
  Future<List<PendingNotificationRequest>>
      pendingNotificationRequests() async =>
          pendingNotificationRequestsByID.values.toList();

  /// メモリに持つだけで、OS ごとの実装は無い
  @override
  T? resolvePlatformSpecificImplementation<
      T extends FlutterLocalNotificationsPlatform>() => null;
}

/// 通知の予約先を [_InMemoryNotificationsPlugin] に差し替えた LocalNotificationService
class _InMemoryLocalNotificationService extends LocalNotificationService {
  @override
  final FlutterLocalNotificationsPlugin plugin = _InMemoryNotificationsPlugin();
}

void main() {
  group('#IntiialSettingPremiumTrialStartPage', () {
    /// 表示言語を [languageCode] にして、初期設定の最後の画面を [size] の画面に描く。変えた表示言語はテストの後に戻す。
    Future<void> pumpPage(WidgetTester tester,
        {required String languageCode, required Size size}) async {
      await initializeDateFormatting();
      L = lookupAppLocalizations(Locale(languageCode));
      Intl.defaultLocale = languageCode;
      addTearDown(() {
        L = lookupAppLocalizations(const Locale('ja'));
        Intl.defaultLocale = null;
      });
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      // overrideWith の引数は同期の関数で await できないため、先に取得しておく
      final sharedPreferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((ref) => DatabaseConnection('user_id')),
            sharedPreferencesProvider.overrideWith((ref) => sharedPreferences),
            remoteConfigParameterProvider
                .overrideWithValue(RemoteConfigParameter()),
            userProvider.overrideWith((ref) => Stream.value(const User())),
          ],
          child: MaterialApp(
            // 画面は user の取得後にだけ表示される前提で userProvider の値を読む
            home: Consumer(
              builder: (context, ref, _) => ref.watch(userProvider).hasValue
                  ? const IntiialSettingPremiumTrialStartPage()
                  : const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    /// 画面に出ている画像のアセットのパスを、出ている順に返す。
    Iterable<String> assetNames(WidgetTester tester) => tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName);

    testWidgets('英語では画面に日本語の文字が無く、通知の見本が英語で出て、日本語の写った GIF は出ない',
        (tester) async {
      await pumpPage(tester, languageCode: 'en', size: const Size(390, 844));

      expect(
          tester
              .widgetList<Text>(find.byType(Text))
              .map((text) => text.data!)
              .where((text) => text.contains(RegExp('[ぁ-んァ-ヶ一-龠]'))),
          isEmpty);
      expect(
          assetNames(tester), isNot(contains(endsWith('-quick-record.gif'))));
      expect(find.text('Taken'), findsOneWidget);
    });

    testWidgets('日本語では端末を録画した GIF が、角を切り抜かれずに出る', (tester) async {
      await pumpPage(tester, languageCode: 'ja', size: const Size(390, 844));

      expect(assetNames(tester), contains(endsWith('-quick-record.gif')));
      expect(find.byType(ClipRRect), findsNothing);
    });

    testWidgets('説明が収まらない低い画面 (iPhone SE 第 1 世代) のドイツ語でも、はみ出さず、開始のボタンが画面の中に出る',
        (tester) async {
      await pumpPage(tester, languageCode: 'de', size: const Size(320, 568));

      expect(tester.takeException(), isNull);
      expect(
          tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .maxScrollExtent,
          greaterThan(0));
      expect(tester.getRect(find.byType(AppOutlinedButton)).bottom,
          lessThanOrEqualTo(568));
    });

    group('「アプリをはじめる」を押した時の服用の通知', () {
      const previousReminderTitle = '前の設定で予約した通知';

      /// 28錠のピルシートの [todayPillNumber] 番目を今日飲む番号に選び (null なら選ばない)、「アプリをはじめる」を押した後の、予約中の服用の通知を返す。
      /// 押す前から、前の設定で予約した服用の通知が 1 件残っている。保存済みの最新のピルシートグループは [latestPillSheetGroup] にする。
      /// ピルシート・設定の Provider は、入れ直した直後と同じく値を読み終えていない状態にする
      Future<List<PendingNotificationRequest>> startApp(WidgetTester tester,
          {required User user,
          int? todayPillNumber = 1,
          PillSheetGroup? latestPillSheetGroup}) async {
        await initializeDateFormatting();
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            const MethodChannel('flutter_timezone'), (_) async => 'Asia/Tokyo');
        await LocalNotificationService.setupTimeZone();
        final originalLocalNotificationService = localNotificationService;
        final originalAnalytics = analytics;
        final originalErrorLogger = errorLogger;
        localNotificationService = _InMemoryLocalNotificationService();
        await localNotificationService.plugin.zonedSchedule(
          reminderNotificationIdentifierOffset + 1,
          previousReminderTitle,
          null,
          TZDateTime.now(local),
          const NotificationDetails(),
          androidScheduleMode: AndroidScheduleMode.exact,
        );
        analytics = MockAnalytics();
        errorLogger = MockErrorLogger();
        addTearDown(() {
          localNotificationService = originalLocalNotificationService;
          analytics = originalAnalytics;
          errorLogger = originalErrorLogger;
        });
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final batchFactory = MockBatchFactory();
        when(batchFactory.batch()).thenReturn(MockWriteBatch());
        final batchSetPillSheetGroup = MockBatchSetPillSheetGroup();
        when(batchSetPillSheetGroup(any, any)).thenAnswer((invocation) =>
            invocation.positionalArguments[1] as PillSheetGroup);
        final endInitialSetting = MockEndInitialSetting();
        when(endInitialSetting(any)).thenAnswer((_) async {});

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => DatabaseConnection('user_id')),
              sharedPreferencesProvider
                  .overrideWith((ref) => sharedPreferences),
              remoteConfigParameterProvider
                  .overrideWithValue(RemoteConfigParameter()),
              userProvider.overrideWith((ref) => Stream.value(user)),
              latestPillSheetGroupProvider.overrideWith((ref) =>
                  Stream.fromFuture(Completer<PillSheetGroup?>().future)),
              fetchLatestPillSheetGroupProvider
                  .overrideWithValue(() async => latestPillSheetGroup),
              settingProvider.overrideWith(
                  (ref) => Stream.fromFuture(Completer<Never>().future)),
              endInitialSettingProvider
                  .overrideWith((ref) => endInitialSetting),
              batchFactoryProvider.overrideWithValue(batchFactory),
              batchSetSettingProvider
                  .overrideWith((ref) => MockBatchSetSetting()),
              batchSetPillSheetModifiedHistoryProvider.overrideWith(
                  (ref) => MockBatchSetPillSheetModifiedHistory()),
              batchSetPillSheetGroupProvider
                  .overrideWith((ref) => batchSetPillSheetGroup),
              setYazFlexInitialSettingAttributeProvider
                  .overrideWithValue(({required bool isYazFlex}) async {}),
            ],
            child: MaterialApp(
              home: Consumer(
                builder: (context, ref, _) => ref.watch(userProvider).hasValue
                    ? const IntiialSettingPremiumTrialStartPage()
                    : const SizedBox(),
              ),
            ),
          ),
        );
        await tester.pump();
        final store = ProviderScope.containerOf(tester
                .element(find.byType(IntiialSettingPremiumTrialStartPage)))
            .read(initialSettingStateNotifierProvider.notifier);
        store.selectedFirstPillSheetType(PillSheetType.pillsheet_28_0);
        if (todayPillNumber != null) {
          store.setTodayPillNumber(
              pageIndex: 0, pillNumberInPillSheet: todayPillNumber);
        }

        // このリポジトリの Widget Test はタップを書かない決まりだが、直した不具合がボタンの処理の中の登録し直しで起きていたため、ここだけは押して確かめる (https://github.com/bannzai/Pilll/issues/2355)
        await tester.tap(find.byType(AppOutlinedButton));
        // 通知の登録は Future の Timer の中で行われるため、時間を進めて終わらせる
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));

        expect(sharedPreferences.getBool(BoolKey.didEndInitialSetting), isTrue);
        return localNotificationService.pendingReminderNotifications();
      }

      // 通知は 10 日分 × 初期設定の時刻 2 つで、今日の分だけは実行した時刻によって過ぎている
      final isRemindersForAllDays = inInclusiveRange(18, 20);

      testWidgets('トライアルを開始していない利用者は、ピル番号の入ったトライアル中の文面で予約される', (tester) async {
        final pendingReminders = await startApp(tester, user: const User());

        expect(pendingReminders.length, isRemindersForAllDays);
        expect(pendingReminders.map((reminder) => reminder.title),
            everyElement(contains('番')));
      });

      testWidgets('トライアル中の利用者がやり直した時は、ピル番号の入ったトライアル中の文面で予約される', (tester) async {
        final pendingReminders = await startApp(
          tester,
          user: User(
            beginTrialDate: now().subtract(const Duration(days: 1)),
            trialDeadlineDate: now().add(const Duration(days: 1)),
          ),
        );

        expect(pendingReminders.length, isRemindersForAllDays);
        expect(pendingReminders.map((reminder) => reminder.title),
            everyElement(contains('番')));
      });

      final endedPillSheet = PillSheet.v1(
        id: 'ended_pill_sheet_id',
        groupIndex: 0,
        typeInfo: PillSheetType.pillsheet_28_0.typeInfo,
        beginDate: today().subtract(const Duration(days: 28)),
        lastTakenDate: null,
        createdAt: now(),
      );
      for (final (savedState, latestPillSheetGroup) in [
        ('ピルシートが保存されていない', null),
        (
          '保存されたピルシートの期間が昨日で終わった',
          PillSheetGroup(
            pillSheetIDs: [endedPillSheet.id!],
            pillSheets: [endedPillSheet],
            createdAt: now(),
          ),
        ),
      ]) {
        testWidgets('$savedState利用者が番号を選ばずにやり直した時は、前の設定で予約した通知が残らない',
            (tester) async {
          expect(
            await startApp(
              tester,
              user: User(
                beginTrialDate: now().subtract(const Duration(days: 46)),
                trialDeadlineDate: now().subtract(const Duration(days: 1)),
              ),
              todayPillNumber: null,
              latestPillSheetGroup: latestPillSheetGroup,
            ),
            isEmpty,
          );
        });
      }

      testWidgets('トライアルが終わった無料の利用者がやり直した時は、無料の文面で予約される', (tester) async {
        final pendingReminders = await startApp(
          tester,
          user: User(
            beginTrialDate: now().subtract(const Duration(days: 46)),
            trialDeadlineDate: now().subtract(const Duration(days: 1)),
          ),
        );

        expect(pendingReminders.length, isRemindersForAllDays);
        expect(pendingReminders.map((reminder) => reminder.title),
            everyElement('💊の時間です'));
      });
    });
  });
}
