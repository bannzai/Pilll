import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/features/menstruation_edit/components/edit/menstruation_date_time_range_picker.dart';
import 'package:pilll/utils/datetime/day.dart';

import '../../../../helper/iphone_duo.dart';
import '../../../../helper/mock.mocks.dart';

void main() {
  group('#showCreateMenstruationDateRangePicker', () {
    testWidgets('iPhone Duo の外側の画面で、カレンダーは時刻・電波の列の手前で止まる', (tester) async {
      await initializeDateFormatting('ja_JP');
      final originalTodayRepository = todayRepository;
      final mockTodayRepository = MockTodayService();
      when(mockTodayRepository.now()).thenReturn(DateTime(2022, 3, 2));
      todayRepository = mockTodayRepository;
      addTearDown(() => todayRepository = originalTodayRepository);
      bindIPhoneDuoOuterView(tester);
      late WidgetRef widgetRef;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Consumer(builder: (_, ref, __) {
              widgetRef = ref;
              return const Scaffold();
            }),
          ),
        ),
      );
      showCreateMenstruationDateRangePicker(
          tester.element(find.byType(Scaffold)), widgetRef);
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(CustomScrollView)).right,
          iPhoneDuoOuterSafeAreaRight);
    });
  });
}
