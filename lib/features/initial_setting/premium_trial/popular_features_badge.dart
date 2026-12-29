import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pilll/components/atoms/font.dart';
import 'package:pilll/components/atoms/text_color.dart';
import 'package:pilll/features/localizations/l.dart';

/// 紹介画像の角に重ねる「人気の機能」の黄色いバッジ。訳文が長い言語では、文字が収まる大きさまで広がる
class PopularFeaturesBadge extends StatelessWidget {
  const PopularFeaturesBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      // 最小は images/yellow_spike.svg の原寸の幅。最大は、紹介画像の通知の文面に重ならない幅。
      // 最大でも収まらない訳文 (my 等) は FittedBox が縮める
      constraints: const BoxConstraints(minWidth: 60, maxWidth: 96),
      child: IntrinsicWidth(
        child: AspectRatio(
          // images/yellow_spike.svg の縦横比
          aspectRatio: 60 / 59,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: SvgPicture.asset('images/yellow_spike.svg'),
              ),
              Padding(
                // バッジは円形で、2 行の文字の角が円の縁に出ないための余白
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    L.popularFeatures,
                    style: const TextStyle(
                      color: TextColor.primaryDarkBlue,
                      fontSize: 10,
                      fontFamily: FontFamily.japanese,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
