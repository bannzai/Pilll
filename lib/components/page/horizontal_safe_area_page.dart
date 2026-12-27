import 'package:flutter/material.dart';

/// 画面の Scaffold を左右の SafeArea の内側に置く包み。scaffold には画面の Scaffold を受け取る。
/// iPhone Duo では OS が画面の端に時刻・電波の列を置き、その幅が左右の inset になる。
/// AppBar の面と本文が同じ左右の端で揃うように、Scaffold 全体を列の手前で止め、列の部分は Scaffold と同じ背景色で塗る。
/// 塗る色は scaffold.backgroundColor で、未指定の時は Scaffold 自身が使う Theme の scaffoldBackgroundColor に合わせる。
/// 上下の inset は Scaffold (AppBar・本文) がそれぞれ扱うため、ここでは左右だけを避ける。
/// 縦向きの iPhone では左右の inset が 0 のため見た目は変わらない。
/// ピルシートの横スクロール (clipBehavior: Clip.none の PageView) の隣のページも列の部分に描かれないように、Scaffold の幅で切り取る。
/// MediaQuery の size は画面全体のままのため、本文の幅から大きさを決める部品は LayoutBuilder の幅を使う
Widget horizontalSafeAreaPage({required Scaffold scaffold}) {
  return Builder(
    builder: (context) => ColoredBox(
      color: scaffold.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(top: false, bottom: false, child: ClipRect(child: scaffold)),
    ),
  );
}
