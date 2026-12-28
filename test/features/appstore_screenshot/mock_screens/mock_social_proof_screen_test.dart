import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_components.dart';
import 'package:pilll/features/appstore_screenshot/mock_screens/mock_social_proof_screen.dart';

import '../../../helper/pump_ignoring_overflow.dart';

void main() {
  group("#socialProofUserCountText", () {
    // テストを実行するマシンの言語 (Platform.localeName) に依らず、撮影する言語の書式になることを確かめる
    test("lang が ja の時は日本語の短縮表記になる", () {
      expect(socialProofUserCountText(lang: 'ja'), '14万');
    });

    test("lang が en の時は英語の短縮表記になる", () {
      expect(socialProofUserCountText(lang: 'en'), '140K');
    });

    // CLDR の de の短縮表記は千の位に略語を持たない (パターンが "0") ため、略さず桁区切りも無い数になる
    test("lang が de の時はドイツ語の書式になる", () {
      expect(socialProofUserCountText(lang: 'de'), '140000');
    });
  });

  group("#NotificationBanner", () {
    // 通知バナーは記録画面の生理案内バー (紺地に白文字) に重なるため、背景が透けると白文字が通知本文に重なって見える (Issue #2076)
    // 記録画面ごと描画するとテスト用フォント (Ahem) の字幅でピルシートが溢れるため、MockSocialProofScreen の build が組む子の設定だけを確かめる
    testWidgets("記録画面に重ねる通知バナーの背景は不透明で、下の生理案内バーの文字を透かさない", (tester) async {
      await tester.pumpWidget(const SizedBox());

      expect(
        (const MockSocialProofScreen(lang: 'ja')
                .build(tester.element(find.byType(SizedBox))) as Stack)
            .children
            .whereType<Positioned>()
            .map((positioned) => positioned.child)
            .whereType<NotificationBanner>()
            .single
            .opacity,
        1.0,
      );
    });
  });

  group("#MockSocialProofScreen 利用者数のバッジ", () {
    // テスト既定のフォント (全グリフが正方形で、行の高さがフォントサイズと同じ) では文字の幅と高さの比が実機と大きく違うため、
    // Flutter SDK が同梱する Roboto で描く。Roboto に無い字形 (日本語・アラビア文字・デーヴァナーガリー) はテスト既定のフォントになる
    setUpAll(() async {
      await (FontLoader('Roboto')
            ..addFont(Future.value(ByteData.sublistView(
                File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/Roboto-Black.ttf').readAsBytesSync()))))
          .load();
    });

    for (final lang in ['ja', 'en', 'de', 'pl', 'ru', 'el', 'cs', 'ar', 'hi', 'es']) {
      testWidgets("lang が $lang の時、利用者数の文字の描画範囲の四隅が内側の円の中にある", (tester) async {
        await pumpIgnoringOverflow(
          tester,
          // 撮影するカタログアプリ (ScreenshotCatalogApp) と同じテーマにする。Material 3 のテーマは行の高さが変わる
          screen: Theme(
            data: ThemeData(useMaterial3: false),
            child: Material(child: MockSocialProofScreen(lang: lang)),
          ),
          size: const Size(430, 932),
        );

        final countText = find.text(socialProofUserCountText(lang: lang));
        final badgePaint = find.descendant(
          of: find.ancestor(of: countText, matching: find.byType(Stack)).first,
          matching: find.byType(CustomPaint),
        );
        final badgeBox = tester.renderObject<RenderBox>(badgePaint);
        // 内側の円は花びらと外側の円の上に、最後に描かれる
        final canvas = TestRecordingCanvas();
        tester.widget<CustomPaint>(badgePaint).painter!.paint(canvas, badgeBox.size);
        final innerCircle = canvas.invocations.lastWhere((recorded) => recorded.invocation.memberName == #drawCircle).invocation;
        final innerCircleCenter = badgeBox.localToGlobal(innerCircle.positionalArguments[0] as Offset);
        final innerCircleRadius = innerCircle.positionalArguments[1] as double;

        final countTextBox = tester.renderObject<RenderBox>(countText);
        final countTextRect = Offset.zero & countTextBox.size;
        for (final corner in [countTextRect.topLeft, countTextRect.topRight, countTextRect.bottomLeft, countTextRect.bottomRight]) {
          expect((countTextBox.localToGlobal(corner) - innerCircleCenter).distance, lessThanOrEqualTo(innerCircleRadius));
        }
      });
    }
  });
}
