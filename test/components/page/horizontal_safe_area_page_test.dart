import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

void main() {
  group('#horizontalSafeAreaPage', () {
    /// 画面の大きさと左右の inset (論理 px) を与え、AppBar と区切り線の本文を持つ Scaffold を horizontalSafeAreaPage で包んで描く
    Future<void> pumpScreen(WidgetTester tester, {required Size size, required double leftInset, required double rightInset}) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      tester.view.padding = FakeViewPadding(left: leftInset * 3, right: rightInset * 3);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: horizontalSafeAreaPage(
            backgroundColor: Colors.green,
            scaffold: Scaffold(
              appBar: AppBar(title: const Text('設定')),
              body: ListView(children: const [Divider()]),
            ),
          ),
        ),
      );
    }

    testWidgets('iPhone Duo の内側の横向きのように右に inset がある時、AppBar の面と本文の区切り線は右の inset の手前で止まる', (tester) async {
      // iPhone Duo の内側 (横向き) の Simulator の撮影 (2853×2007 px・3x) から求めた論理解像度と、時刻・電波の列の幅
      await pumpScreen(tester, size: const Size(951, 669), leftInset: 0, rightInset: 84);

      expect(tester.getRect(find.byType(AppBar)).left, 0);
      expect(tester.getRect(find.byType(AppBar)).right, 951 - 84);
      expect(tester.getRect(find.byType(Divider)).right, 951 - 84);
    });

    testWidgets('左に inset がある時、AppBar の面と本文の区切り線は左の inset の後ろから始まる', (tester) async {
      await pumpScreen(tester, size: const Size(951, 669), leftInset: 84, rightInset: 0);

      expect(tester.getRect(find.byType(AppBar)).left, 84);
      expect(tester.getRect(find.byType(Divider)).left, 84);
      expect(tester.getRect(find.byType(AppBar)).right, 951);
    });

    testWidgets('右に inset がある時、inset の部分は backgroundColor で塗られる', (tester) async {
      await pumpScreen(tester, size: const Size(951, 669), leftInset: 0, rightInset: 84);

      final coloredBox = find.byWidgetPredicate((widget) => widget is ColoredBox && widget.color == Colors.green);
      expect(tester.getRect(coloredBox).left, 0);
      expect(tester.getRect(coloredBox).right, 951);
    });

    testWidgets('縦向きの iPhone のように左右の inset が無い時、AppBar の面と本文の区切り線は画面の幅いっぱいのまま', (tester) async {
      // iPhone 17 Pro Max の論理解像度
      await pumpScreen(tester, size: const Size(440, 956), leftInset: 0, rightInset: 0);

      expect(tester.getRect(find.byType(AppBar)).left, 0);
      expect(tester.getRect(find.byType(AppBar)).right, 440);
      expect(tester.getRect(find.byType(Divider)).right, 440);
    });
  });
}
