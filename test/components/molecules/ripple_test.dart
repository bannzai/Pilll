import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/components/molecules/ripple.dart';

/// [Ripple] が描いた円の半径だけを記録する Canvas。
class _RecordingCanvas implements Canvas {
  /// drawCircle に渡された半径。呼ばれた順。
  final List<double> radii = [];

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    radii.add(radius);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('#paint', () {
    // 進行度 0 の時、いちばん内側の波は半径 0 で、描くと中心に点として写る
    test('アニメーションが止まっている（進行度 0）時は、半径 0 の円を描かず、外側の 3 つの波だけを描く', () {
      final canvas = _RecordingCanvas();

      Ripple(const AlwaysStoppedAnimation(0.0), color: Colors.red).paint(canvas, const Size(80, 80));

      expect(canvas.radii.length, 3);
      expect(canvas.radii.every((radius) => radius > 0), isTrue);
    });

    test('進行度が 0 より大きい時は、4 つの波をすべて描く', () {
      final canvas = _RecordingCanvas();

      Ripple(const AlwaysStoppedAnimation(0.01), color: Colors.red).paint(canvas, const Size(80, 80));

      expect(canvas.radii.length, 4);
      expect(canvas.radii.every((radius) => radius > 0), isTrue);
    });

    test('アニメーションが渡されていない時は何も描かない', () {
      final canvas = _RecordingCanvas();

      Ripple(null, color: Colors.red).paint(canvas, const Size(80, 80));

      expect(canvas.radii, isEmpty);
    });
  });
}
