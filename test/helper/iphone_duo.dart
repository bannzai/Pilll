import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// iPhone Duo を閉じた時 (外側の画面) の論理解像度。Simulator の撮影から求めた値 (https://github.com/bannzai/Pilll/issues/2278 )
const iPhoneDuoOuterSize = Size(466, 678);

/// iPhone Duo の外側の画面で、中身を置いてよい範囲の右端の x 座標。これより右の約 90pt は時刻・電波の列 (出典は [iPhoneDuoOuterSize] と同じ)
final iPhoneDuoOuterSafeAreaRight = iPhoneDuoOuterSize.width - 90;

/// テストの画面を iPhone Duo の外側の画面 (右に時刻・電波の列の inset がある) にする。テストの終わりに元へ戻す
void bindIPhoneDuoOuterView(WidgetTester tester) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = iPhoneDuoOuterSize * 3;
  tester.view.padding = FakeViewPadding(
      right: (iPhoneDuoOuterSize.width - iPhoneDuoOuterSafeAreaRight) * 3);
  addTearDown(tester.view.reset);
}

/// iPhone Duo を開いた時 (内側の画面、横向き) の論理解像度。出典は [iPhoneDuoOuterSize] と同じ
const iPhoneDuoInnerSize = Size(951, 669);

/// iPhone Duo の内側の画面で、中身を置いてよい範囲の右端の x 座標。Simulator の撮影で、中身の右端を測った値
const iPhoneDuoInnerSafeAreaRight = 867.0;

/// テストの画面を iPhone Duo の内側の画面にする。描画した後に呼ぶと、端末を開いた時の画面の変化になる。テストの終わりに元へ戻す
void bindIPhoneDuoInnerView(WidgetTester tester) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = iPhoneDuoInnerSize * 3;
  tester.view.padding = FakeViewPadding(
      right: (iPhoneDuoInnerSize.width - iPhoneDuoInnerSafeAreaRight) * 3);
  addTearDown(tester.view.reset);
}
