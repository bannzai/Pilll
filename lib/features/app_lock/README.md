# アプリのロック

設定の「アプリをロックする」を ON にした端末で、本人確認が通るまで服用や生理の記録を見せない機能。本人確認は端末のもの (顔認証・指紋認証・パスコード等) を使い、Pilll 専用のパスコードは持たない。

- いつ隠し、いつ本人確認を求めるか: `app_lock_resolver.dart`
- ON・OFF の切り替え: `lib/features/settings/components/rows/app_lock.dart`
- 振る舞いを決めた理由: `documents/DIRECTION.md` の「決めたこと」
