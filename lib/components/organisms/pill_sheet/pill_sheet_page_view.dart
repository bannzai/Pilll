import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pilll/components/molecules/dots_page_indicator.dart';
import 'package:pilll/components/organisms/pill_sheet/pill_sheet_view_layout.dart';

/// ピルシートを 1 枚ずつ横にめくって見せる部品。2 枚以上ある時は、表示中のページを示すドットを下に出す
class PillSheetPageView extends StatelessWidget {
  /// 表示中のページの番号。作った時の値のページから表示する
  final ValueNotifier<int> currentPage;

  /// ピルシートを並べる領域の高さ
  final double height;

  /// ページごとのピルシート
  final List<Widget> pillSheets;

  const PillSheetPageView({
    super.key,
    required this.currentPage,
    required this.height,
    required this.pillSheets,
  });

  /// ピルシートの左右に置く余白。隣のピルシートとの間が、広い画面でも両方が続きに見える 20pt になる値
  static const double _pageHorizontalPadding = 10;

  @override
  Widget build(BuildContext context) {
    // iPhone Duo では OS が画面の端の列を占有して SafeArea の左右の inset になり、
    // MediaQuery の幅 (画面全体) より使える幅が狭い。画面幅ではなく PageView 自身の幅からページ幅を決める
    return LayoutBuilder(
      builder: (context, constraints) => HookBuilder(
        // PageController だけを差し替えると、PageView は幅が変わる前の寸法でページを計算して通知し、ドットが別のページを指す
        key: ValueKey(constraints.maxWidth),
        builder: (context) {
          final pageController = usePageController(
            initialPage: currentPage.value,
            viewportFraction: (PillSheetViewLayout.width + _pageHorizontalPadding * 2) / constraints.maxWidth,
          );
          return Column(
            children: [
              SizedBox(
                height: height,
                child: PageView(
                  clipBehavior: Clip.none,
                  controller: pageController,
                  scrollDirection: Axis.horizontal,
                  onPageChanged: (page) => currentPage.value = page,
                  children: [
                    for (final pillSheet in pillSheets)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: _pageHorizontalPadding),
                        child: pillSheet,
                      ),
                  ],
                ),
              ),
              if (pillSheets.length > 1) ...[
                const SizedBox(height: 16),
                DotsIndicator(
                  controller: pageController,
                  itemCount: pillSheets.length,
                  onDotTapped: (page) {
                    pageController.animateToPage(
                      page,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
