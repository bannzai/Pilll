// ignore_for_file: constant_identifier_names

enum Flavor {
  DEVELOP,
  PRODUCTION,
  LOCAL, // Local is special flavor for development with firebase:emulators
}

abstract class Environment {
  static bool get isProduction => flavor == Flavor.PRODUCTION;
  static bool get isDevelopment => flavor == Flavor.DEVELOP || flavor == Flavor.LOCAL;
  static bool get isLocal => flavor == Flavor.LOCAL;
  static bool isTest = false;
  static Flavor? flavor;
  // Avoid too, too much CPU usage.
  // Ref: https://github.com/flutter/flutter/issues/13203#issuecomment-430134157
  //
  // App Store スクリーンショットのカタログアプリ（SCREENSHOT_CATALOG）でも止める。繰り返しのアニメーションが動いていると、
  // 撮影の瞬間によって絵が変わる（今日のピルの波紋の中心の点が、ピルマークの残りの回数の数字に重なって写る）ため。
  static bool get disableWidgetAnimation => resolveDisableWidgetAnimation(
        disablesWidgetAnimation: const bool.fromEnvironment('DISABLE_WIDGET_ANIMATION'),
        isScreenshotCatalog: const bool.fromEnvironment('SCREENSHOT_CATALOG'),
        isDevelopment: isDevelopment,
      );

  /// [disablesWidgetAnimation] (dart-define の DISABLE_WIDGET_ANIMATION)・[isScreenshotCatalog] (dart-define の SCREENSHOT_CATALOG) と
  /// [isDevelopment] (開発用の flavor か) から、繰り返しのアニメーションを止めるかを返す。
  /// 本番のビルドは dart-define の値を使わず、常に止めない
  static bool resolveDisableWidgetAnimation({
    required bool disablesWidgetAnimation,
    required bool isScreenshotCatalog,
    required bool isDevelopment,
  }) {
    return (disablesWidgetAnimation || isScreenshotCatalog) && isDevelopment;
  }

  static const siwaServiceIdentifier = String.fromEnvironment(
    'SIWA_SERVICE_IDENTIFIIER',
  );
  static const androidSiwaRedirectURL = String.fromEnvironment(
    'ANDROID_SIWA_REDIRECT_URL',
  );

  /// メンテナンス中かどうかを読む先 (service-maintenance の Worker の `/pilll`)。
  /// 開発用のビルドだけ `--dart-define=MAINTENANCE_STATE_URL=<URL>` で手元の確認用のサーバーに差し替えられる
  static String get maintenanceStateURL => resolveMaintenanceStateURL(
        overriddenURL: const String.fromEnvironment('MAINTENANCE_STATE_URL'),
        isDevelopment: isDevelopment,
      );

  /// [overriddenURL] (dart-define の値。未指定は空文字) と [isDevelopment] (開発用の flavor か) から、メンテナンス中かどうかを読む先を返す。
  /// 本番のビルドは dart-define の値を使わず、常に本番の URL を返す
  static String resolveMaintenanceStateURL({
    required String overriddenURL,
    required bool isDevelopment,
  }) {
    if (overriddenURL.isNotEmpty && isDevelopment) {
      return overriddenURL;
    }
    return 'https://service-maintenance.star-kojiki.workers.dev/pilll';
  }

  static Function()? deleteUser;
  static Function()? signOutUser;
}
