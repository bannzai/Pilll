import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

import '../../helper/iphone_duo.dart';

void main() {
  group('#horizontalSafeAreaPage', () {
    /// 画面の大きさと上下左右の inset (論理 px) を与え、AppBar と区切り線の本文を持つ Scaffold を horizontalSafeAreaPage で包んで描く。
    /// scaffoldBackgroundColor は Scaffold の backgroundColor に渡し、null の時は Theme の scaffoldBackgroundColor (Colors.orange) が使われる
    Future<void> pumpScreen(
      WidgetTester tester, {
      required Size size,
      required double leftInset,
      required double rightInset,
      required double topInset,
      required double bottomInset,
      required Color? scaffoldBackgroundColor,
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      tester.view.padding = FakeViewPadding(
          left: leftInset * 3,
          right: rightInset * 3,
          top: topInset * 3,
          bottom: bottomInset * 3);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(scaffoldBackgroundColor: Colors.orange),
          home: horizontalSafeAreaPage(
            scaffold: Scaffold(
              backgroundColor: scaffoldBackgroundColor,
              appBar: AppBar(title: const Text('設定')),
              body: ListView(children: const [Divider()]),
            ),
          ),
        ),
      );
    }

    testWidgets(
        'iPhone Duo の内側の横向きのように右に inset がある時、AppBar の面と本文の区切り線は右の inset の手前で止まる',
        (tester) async {
      // iPhone Duo の内側 (横向き) の Simulator の撮影 (2853×2007 px・3x) から求めた論理解像度と、時刻・電波の列の幅
      await pumpScreen(tester,
          size: const Size(951, 669),
          leftInset: 0,
          rightInset: 84,
          topInset: 0,
          bottomInset: 0,
          scaffoldBackgroundColor: Colors.green);

      expect(tester.getRect(find.byType(AppBar)).left, 0);
      expect(tester.getRect(find.byType(AppBar)).right, 951 - 84);
      expect(tester.getRect(find.byType(Divider)).right, 951 - 84);
    });

    testWidgets('左に inset がある時、AppBar の面と本文の区切り線は左の inset の後ろから始まる',
        (tester) async {
      await pumpScreen(tester,
          size: const Size(951, 669),
          leftInset: 84,
          rightInset: 0,
          topInset: 0,
          bottomInset: 0,
          scaffoldBackgroundColor: Colors.green);

      expect(tester.getRect(find.byType(AppBar)).left, 84);
      expect(tester.getRect(find.byType(Divider)).left, 84);
      expect(tester.getRect(find.byType(AppBar)).right, 951);
    });

    testWidgets('右に inset がある時、inset の部分は Scaffold の backgroundColor で塗られる',
        (tester) async {
      await pumpScreen(tester,
          size: const Size(951, 669),
          leftInset: 0,
          rightInset: 84,
          topInset: 0,
          bottomInset: 0,
          scaffoldBackgroundColor: Colors.green);

      final coloredBox = find.byWidgetPredicate(
          (widget) => widget is ColoredBox && widget.color == Colors.green);
      expect(tester.getRect(coloredBox).left, 0);
      expect(tester.getRect(coloredBox).right, 951);
    });

    testWidgets('縦向きの iPhone のように左右の inset が無い時、AppBar の面と本文の区切り線は画面の幅いっぱいのまま',
        (tester) async {
      // iPhone 17 Pro Max の論理解像度
      await pumpScreen(tester,
          size: const Size(440, 956),
          leftInset: 0,
          rightInset: 0,
          topInset: 0,
          bottomInset: 0,
          scaffoldBackgroundColor: Colors.green);

      expect(tester.getRect(find.byType(AppBar)).left, 0);
      expect(tester.getRect(find.byType(AppBar)).right, 440);
      expect(tester.getRect(find.byType(Divider)).right, 440);
    });

    testWidgets(
        'Scaffold が backgroundColor を指定していない時、右の inset の部分は Theme の scaffoldBackgroundColor で塗られる',
        (tester) async {
      await pumpScreen(tester,
          size: const Size(951, 669),
          leftInset: 0,
          rightInset: 84,
          topInset: 0,
          bottomInset: 0,
          scaffoldBackgroundColor: null);

      final coloredBox = find.byWidgetPredicate(
          (widget) => widget is ColoredBox && widget.color == Colors.orange);
      expect(tester.getRect(coloredBox).left, 0);
      expect(tester.getRect(coloredBox).right, 951);
    });

    testWidgets(
        '縦向きの iPhone のように上下に inset がある時、AppBar の面は画面の上端から始まり、Scaffold は画面の下端まで届く',
        (tester) async {
      // iPhone 17 Pro Max の論理解像度と、ステータスバー・ホームインジケーターの inset
      await pumpScreen(tester,
          size: const Size(440, 956),
          leftInset: 0,
          rightInset: 0,
          topInset: 62,
          bottomInset: 34,
          scaffoldBackgroundColor: Colors.green);

      expect(tester.getRect(find.byType(AppBar)).top, 0);
      expect(tester.getRect(find.byType(Scaffold)).bottom, 956);
    });

    testWidgets(
        '右に inset がある時、はみ出して描く設定 (Clip.none) の PageView の隣のページも右の inset の手前で切り取られる',
        (tester) async {
      bindIPhoneDuoOuterView(tester);
      final pageController = PageController(viewportFraction: 0.8);
      addTearDown(pageController.dispose);
      await tester.pumpWidget(
        RepaintBoundary(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: horizontalSafeAreaPage(
              scaffold: Scaffold(
                backgroundColor: const Color(0xFF00FF00),
                body: PageView(
                  clipBehavior: Clip.none,
                  controller: pageController,
                  children: const [
                    ColoredBox(color: Color(0xFFFF0000)),
                    ColoredBox(color: Color(0xFF0000FF))
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final pixels = (await tester.runAsync(() async {
        final image = await tester
            .renderObject<RenderRepaintBoundary>(
                find.byType(RepaintBoundary).first)
            .toImage();
        final bytes = await image.toByteData(format: ImageByteFormat.rawRgba);
        image.dispose();
        return bytes;
      }))!;
      // 画面の縦の中央の高さで、x 座標の位置に描かれた色
      Color colorAt({required double x}) {
        final offset = ((iPhoneDuoOuterSize.height ~/ 2) *
                    iPhoneDuoOuterSize.width.toInt() +
                x.toInt()) *
            4;
        return Color.fromARGB(
            pixels.getUint8(offset + 3),
            pixels.getUint8(offset),
            pixels.getUint8(offset + 1),
            pixels.getUint8(offset + 2));
      }

      expect(
          colorAt(x: iPhoneDuoOuterSafeAreaRight - 2), const Color(0xFF0000FF));
      expect(
          colorAt(x: iPhoneDuoOuterSafeAreaRight + 2), const Color(0xFF00FF00));
      expect(colorAt(x: iPhoneDuoOuterSize.width - 2), const Color(0xFF00FF00));
    });
  });
}
