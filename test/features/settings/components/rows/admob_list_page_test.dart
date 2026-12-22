import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/settings/components/rows/admob_list_page.dart';

import '../../../../helper/google_mobile_ads.dart';
import '../../../../helper/iphone_duo.dart';

void main() {
  group('#AdMobListPage', () {
    testWidgets('iPhone Duo の外側の画面で、広告の一覧は時刻・電波の列の手前で止まる', (tester) async {
      bindIPhoneDuoOuterView(tester);
      mockGoogleMobileAdsChannel(tester, adSizeHeight: Future.value(null));

      await tester.pumpWidget(const MaterialApp(home: AdMobListPage()));
      await tester.pump();

      expect(tester.getRect(find.byType(Scaffold)).right,
          iPhoneDuoOuterSafeAreaRight);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  });
}
