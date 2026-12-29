import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pilll/entity/remote_config_parameter.codegen.dart';
import 'package:pilll/features/initial_setting/reminder_times/page.dart';
import 'package:pilll/features/localizations/l.dart';
import 'package:pilll/l10n/app_localizations.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/remote_config_parameter.dart';
import 'package:pilll/utils/analytics.dart';

import '../../../helper/fake.dart';
import '../../../helper/mock.mocks.dart';

void main() {
  setUp(() {
    analytics = FakeAnalytics();
  });

  group('#InitialSettingReminderTimesPage', () {
    // ru・kk は「通知」にあたる語が長い。ja は 3 つの欄がもともと収まる言語
    for (final (lang, labelPrefix) in [('ja', '通知'), ('ru', 'Уведомление '), ('kk', 'Хабарландыру ')]) {
      testWidgets('表示言語が $lang の場合、幅 402 の画面で 3 つの通知時間が画面の中に収まる', (tester) async {
        final originalL = L;
        addTearDown(() => L = originalL);
        L = lookupAppLocalizations(Locale(lang));
        tester.view.physicalSize = const Size(402, 874);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) => MockDatabaseConnection()),
              remoteConfigParameterProvider.overrideWithValue(RemoteConfigParameter()),
            ],
            child: const MaterialApp(home: InitialSettingReminderTimesPage()),
          ),
        );

        expect(tester.takeException(), isNull);
        for (var number = 1; number <= 3; number++) {
          final label = tester.getRect(find.text('$labelPrefix$number'));
          expect(label.left, greaterThanOrEqualTo(0));
          expect(label.right, lessThanOrEqualTo(402));
          // 見出しが折り返さず 1 行に収まっている (文字の大きさは 14)
          expect(label.height, lessThan(28));
        }
      });
    }
  });
}
