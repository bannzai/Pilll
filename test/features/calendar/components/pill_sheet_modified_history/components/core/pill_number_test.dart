import 'package:flutter_test/flutter_test.dart';
import 'package:pilll/entity/pill_sheet.codegen.dart';
import 'package:pilll/entity/pill_sheet_group.codegen.dart';
import 'package:pilll/entity/pill_sheet_modified_history_value.codegen.dart';
import 'package:pilll/features/calendar/components/pill_sheet_modified_history/components/core/pill_number.dart';

void main() {
  group('#taken', () {
    group('PillSheetAppearanceMode.number（番号表示）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.number;

      group('v1（1錠飲み）のケース', () {
        test('初回服用（beforeがnull）の場合、「1番」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: null,
            afterLastTakenPillNumber: 1,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '1番');
        });

        test('1錠分の服用（before=12, after=13）の場合、「13番」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: 12,
            afterLastTakenPillNumber: 13,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '13番');
        });

        test('複数錠のまとめ飲み（before=10, after=15）の場合、「11-15番」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: 10,
            afterLastTakenPillNumber: 15,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '11-15番');
        });

        test('ピルシート境界（beforeがnull、after=5）の場合、「1-5番」を返す', () {
          // 1つ前のピルシートの最後の番号の時はnullになる
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: null,
            afterLastTakenPillNumber: 5,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '1-5番');
        });
      });

      group('境界値テスト', () {
        test('before=0, after=1の場合、「1番」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: 0,
            afterLastTakenPillNumber: 1,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '1番');
        });

        test('before=20, after=21の場合（21錠タイプの最後）、「21番」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: 20,
            afterLastTakenPillNumber: 21,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '21番');
        });

        test('before=27, after=28の場合（28錠タイプの最後）、「28番」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: 27,
            afterLastTakenPillNumber: 28,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '28番');
        });
      });
    });

    group('PillSheetAppearanceMode.sequential（連番表示・日目表記）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.sequential;

      test('1錠分の服用（before=12, after=13）の場合、「13日目」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
          beforeLastTakenPillNumber: 12,
          afterLastTakenPillNumber: 13,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13日目');
      });

      test('複数錠のまとめ飲み（before=10, after=15）の場合、「11-15日目」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
          beforeLastTakenPillNumber: 10,
          afterLastTakenPillNumber: 15,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '11-15日目');
      });

      group('開始番号の境界値テスト', () {
        // before は PillSheetGroup.pillNumberWithoutDateOrZero が未服用時に返す「開始番号の 1 つ前」
        test('開始番号 10 のグループの最初の服用（before=9, after=10）の場合、「10日目」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: 9,
            afterLastTakenPillNumber: 10,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '10日目');
        });

        test('開始番号 1 のグループの最初の服用（before=0, after=1）の場合、「1日目」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
            beforeLastTakenPillNumber: 0,
            afterLastTakenPillNumber: 1,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '1日目');
        });
      });
    });

    group('PillSheetAppearanceMode.cyclicSequential（周期的連番表示・日目表記）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.cyclicSequential;

      test('1錠分の服用（before=12, after=13）の場合、「13日目」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
          beforeLastTakenPillNumber: 12,
          afterLastTakenPillNumber: 13,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13日目');
      });

      test('開始番号 10 のグループの最初の服用（before=9, after=10）の場合、「10日目」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
          beforeLastTakenPillNumber: 9,
          afterLastTakenPillNumber: 10,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '10日目');
      });

      test(
          'before と after が等しい（before=28, after=28。錠数を超える番号を最後の番号に収めたスナップショット）場合、「28日目」を返す',
          () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
          beforeLastTakenPillNumber: 28,
          afterLastTakenPillNumber: 28,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '28日目');
      });
    });

    group('PillSheetAppearanceMode.date（日付表示・番表記）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.date;

      test('1錠分の服用（before=12, after=13）の場合、「13番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.taken(
          beforeLastTakenPillNumber: 12,
          afterLastTakenPillNumber: 13,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13番');
      });
    });
  });

  group('#autoTaken', () {
    group('PillSheetAppearanceMode.number（番号表示）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.number;

      test('1錠分の自動服用（before=12, after=13）の場合、「13番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.autoTaken(
          beforeLastTakenPillNumber: 12,
          afterLastTakenPillNumber: 13,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13番');
      });

      test('複数錠の自動服用（before=10, after=15）の場合、「11-15番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.autoTaken(
          beforeLastTakenPillNumber: 10,
          afterLastTakenPillNumber: 15,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '11-15番');
      });
    });
  });

  group('#revert', () {
    group('PillSheetAppearanceMode.number（番号表示）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.number;

      test('afterがnullの場合（全ての服用を取り消し）、「before番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.revert(
          beforeLastTakenPillNumber: 5,
          afterLastTakenPillNumber: null,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '5番');
      });

      test('1錠分のrevert（before=13, after=12）の場合、「13番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.revert(
          beforeLastTakenPillNumber: 13,
          afterLastTakenPillNumber: 12,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13番');
      });

      test('複数錠のrevert（before=15, after=10）の場合、「15-11番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.revert(
          beforeLastTakenPillNumber: 15,
          afterLastTakenPillNumber: 10,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '15-11番');
      });
    });

    group('PillSheetAppearanceMode.cyclicSequential（周期的連番表示・日目表記）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.cyclicSequential;

      test(
          'before と after が等しい（before=28, after=28。錠数を超える番号を最後の番号に収めたスナップショット）場合、「28日目」を返す',
          () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.revert(
          beforeLastTakenPillNumber: 28,
          afterLastTakenPillNumber: 28,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '28日目');
      });

      group('開始番号の境界値テスト', () {
        // after は PillSheetGroup.pillNumberWithoutDateOrZero が全て取り消した後に返す「開始番号の 1 つ前」
        test('開始番号 10 のグループの最初の 1 錠の取り消し（before=10, after=9）の場合、「10日目」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.revert(
            beforeLastTakenPillNumber: 10,
            afterLastTakenPillNumber: 9,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '10日目');
        });

        test('開始番号 1 のグループの最初の 1 錠の取り消し（before=1, after=0）の場合、「1日目」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.revert(
            beforeLastTakenPillNumber: 1,
            afterLastTakenPillNumber: 0,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '1日目');
        });
      });
    });
  });

  group('#takenV2', () {
    group('PillSheetAppearanceMode.number（番号表示）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.number;

      test('1回目の服用（before=12, after=13）の場合、「13番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
          beforeLastTakenPillNumber: 12,
          afterLastTakenPillNumber: 13,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13番');
      });

      test('2回目の服用（before=13, after=13）の場合、「13番」を返す', () {
        // v2で同じピルを2回目服用した場合、before == after になる
        final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
          beforeLastTakenPillNumber: 13,
          afterLastTakenPillNumber: 13,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13番');
      });

      test('ピルシート最初のピルの2回目服用（before=1, after=1）の場合、「1番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
          beforeLastTakenPillNumber: 1,
          afterLastTakenPillNumber: 1,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '1番');
      });

      test('ピルシート最後のピルの2回目服用（before=28, after=28）の場合、「28番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
          beforeLastTakenPillNumber: 28,
          afterLastTakenPillNumber: 28,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '28番');
      });

      test('初回服用（beforeがnull）の場合、「1番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
          beforeLastTakenPillNumber: null,
          afterLastTakenPillNumber: 1,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '1番');
      });
    });

    group('PillSheetAppearanceMode.sequential（連番表示・日目表記）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.sequential;

      test('2回目の服用（before=13, after=13）の場合、「13日目」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
          beforeLastTakenPillNumber: 13,
          afterLastTakenPillNumber: 13,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13日目');
      });

      group('開始番号の境界値テスト', () {
        // before は PillSheetGroup.pillNumberWithoutDateOrZero が未服用時に返す「開始番号の 1 つ前」
        test('開始番号 10 のグループの最初のピルの 1 回目の服用（before=9, after=10）の場合、「10日目」を返す',
            () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
            beforeLastTakenPillNumber: 9,
            afterLastTakenPillNumber: 10,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '10日目');
        });

        test('開始番号 10 のグループの最初のピルの 2 回目の服用（before=10, after=10）の場合、「10日目」を返す',
            () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
            beforeLastTakenPillNumber: 10,
            afterLastTakenPillNumber: 10,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '10日目');
        });

        test('開始番号 1 のグループの最初のピルの 1 回目の服用（before=0, after=1）の場合、「1日目」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.takenV2(
            beforeLastTakenPillNumber: 0,
            afterLastTakenPillNumber: 1,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '1日目');
        });
      });
    });
  });

  group('#revertV2', () {
    group('PillSheetAppearanceMode.sequential（連番表示・日目表記）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.sequential;

      group('開始番号の境界値テスト', () {
        // after は PillSheetGroup.pillNumberWithoutDateOrZero が全て取り消した後に返す「開始番号の 1 つ前」
        test('開始番号 10 のグループの最初のピルの取り消し（before=10, after=9）の場合、「10日目」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
            beforeLastTakenPillNumber: 10,
            afterLastTakenPillNumber: 9,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '10日目');
        });

        test('開始番号 1 のグループの最初のピルの取り消し（before=1, after=0）の場合、「1日目」を返す', () {
          final result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
            beforeLastTakenPillNumber: 1,
            afterLastTakenPillNumber: 0,
            pillSheetAppearanceMode: pillSheetAppearanceMode,
          );
          expect(result, '1日目');
        });
      });
    });

    group('PillSheetAppearanceMode.number（番号表示）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.number;

      test('afterがnullの場合（全ての服用を取り消し）、「before番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
          beforeLastTakenPillNumber: 5,
          afterLastTakenPillNumber: null,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '5番');
      });

      test('2回目服用の取り消し（before=13, after=13）の場合、「13番」を返す', () {
        // v2で同じピルの2回目服用を取り消した場合、before == after になる
        final result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
          beforeLastTakenPillNumber: 13,
          afterLastTakenPillNumber: 13,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13番');
      });

      test('1錠分のrevert（before=13, after=12）の場合、「13番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
          beforeLastTakenPillNumber: 13,
          afterLastTakenPillNumber: 12,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '13番');
      });

      test('複数錠のrevert（before=15, after=10）の場合、「15-11番」を返す', () {
        final result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
          beforeLastTakenPillNumber: 15,
          afterLastTakenPillNumber: 10,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '15-11番');
      });

      test('2錠分のrevert（before=10, after=8）の場合、「9-10番」を返す', () {
        // ユーザーシナリオ: 9番をタップして9番と10番を取り消し
        final result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
          beforeLastTakenPillNumber: 10,
          afterLastTakenPillNumber: 8,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '10-9番');
      });
    });
  });

  group('#revert vs #revertV2 比較', () {
    const pillSheetAppearanceMode = PillSheetAppearanceMode.number;

    test('before=10, after=9 の場合（v1: 1錠取り消し）', () {
      final v1Result = PillSheetModifiedHistoryPillNumberOrDate.revert(
        beforeLastTakenPillNumber: 10,
        afterLastTakenPillNumber: 9,
        pillSheetAppearanceMode: pillSheetAppearanceMode,
      );
      final v2Result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
        beforeLastTakenPillNumber: 10,
        afterLastTakenPillNumber: 9,
        pillSheetAppearanceMode: pillSheetAppearanceMode,
      );
      // v1: 10番のみ取り消し → 「10番」
      expect(v1Result, '10番');
      // v2: 10番のみ取り消し → 「10番」
      expect(v2Result, '10番');
    });

    test('before=10, after=8 の場合（9番と10番を取り消し）', () {
      final v1Result = PillSheetModifiedHistoryPillNumberOrDate.revert(
        beforeLastTakenPillNumber: 10,
        afterLastTakenPillNumber: 8,
        pillSheetAppearanceMode: pillSheetAppearanceMode,
      );
      final v2Result = PillSheetModifiedHistoryPillNumberOrDate.revertV2(
        beforeLastTakenPillNumber: 10,
        afterLastTakenPillNumber: 8,
        pillSheetAppearanceMode: pillSheetAppearanceMode,
      );
      // v1: 9番と10番を取り消し → 「10-9番」
      expect(v1Result, '10-9番');
      // v2: 9番と10番を取り消し → 「10-9番」
      expect(v2Result, '10-9番');
    });
  });

  group('#hyphen', () {
    test('「-」を返す', () {
      final result = PillSheetModifiedHistoryPillNumberOrDate.hyphen();
      expect(result, '-');
    });
  });

  group('#changedPillNumber', () {
    group('PillSheetAppearanceMode.number（番号表示）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.number;

      test('ピル番号変更（before=5, after=10）の場合、「5→10番」を返す', () {
        final result =
            PillSheetModifiedHistoryPillNumberOrDate.changedPillNumber(
          beforeTodayPillNumber: 5,
          afterTodayPillNumber: 10,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '5→10番');
      });
    });

    group('PillSheetAppearanceMode.sequential（連番表示・日目表記）', () {
      const pillSheetAppearanceMode = PillSheetAppearanceMode.sequential;

      test('ピル番号変更（before=5, after=10）の場合、「5→10日目」を返す', () {
        final result =
            PillSheetModifiedHistoryPillNumberOrDate.changedPillNumber(
          beforeTodayPillNumber: 5,
          afterTodayPillNumber: 10,
          pillSheetAppearanceMode: pillSheetAppearanceMode,
        );
        expect(result, '5→10日目');
      });
    });
  });

  group('#pillSheetCount', () {
    test('空のリストの場合、「-」を返す', () {
      final result = PillSheetModifiedHistoryPillNumberOrDate.pillSheetCount(
        [],
      );
      expect(result, '-');
    });

    test('1枚のピルシートIDの場合、「1枚」を返す', () {
      final result = PillSheetModifiedHistoryPillNumberOrDate.pillSheetCount([
        'id1',
      ]);
      expect(result, '1枚');
    });

    test('3枚のピルシートIDの場合、「3枚」を返す', () {
      final result = PillSheetModifiedHistoryPillNumberOrDate.pillSheetCount([
        'id1',
        'id2',
        'id3',
      ]);
      expect(result, '3枚');
    });
  });

  group('#changedRestDuration', () {
    /// 変更前と変更後の服用お休み期間の開始日・服用再開日 (endDate) から、服用お休み期間の変更の履歴の値を作る
    ChangedRestDurationValue changedRestDurationValue({
      required DateTime beforeBeginDate,
      required DateTime? beforeEndDate,
      required DateTime afterBeginDate,
      required DateTime? afterEndDate,
    }) {
      return ChangedRestDurationValue(
        beforeRestDuration: RestDuration(
          id: 'before_rest_duration_id',
          beginDate: beforeBeginDate,
          endDate: beforeEndDate,
          createdDate: beforeBeginDate,
        ),
        afterRestDuration: RestDuration(
          id: 'after_rest_duration_id',
          beginDate: afterBeginDate,
          endDate: afterEndDate,
          createdDate: afterBeginDate,
        ),
      );
    }

    test('範囲の終わりには、服用再開日 (endDate) ではなく最後に休んだ日 (endDate の前日) を出す', () {
      expect(
        PillSheetModifiedHistoryPillNumberOrDate.changedRestDuration(
          changedRestDurationValue(
            beforeBeginDate: DateTime.parse('2026-12-08'),
            beforeEndDate: DateTime.parse('2026-12-12'),
            afterBeginDate: DateTime.parse('2026-12-08'),
            afterEndDate: DateTime.parse('2026-12-14'),
          ),
        ),
        '12/08~12/11\n↓\n12/08~12/13',
      );
    });

    test('服用再開日が月初めなら、範囲の終わりには前の月の末日を出す', () {
      expect(
        PillSheetModifiedHistoryPillNumberOrDate.changedRestDuration(
          changedRestDurationValue(
            beforeBeginDate: DateTime.parse('2026-11-28'),
            beforeEndDate: DateTime.parse('2026-12-01'),
            afterBeginDate: DateTime.parse('2026-11-27'),
            afterEndDate: DateTime.parse('2026-12-01'),
          ),
        ),
        '11/28~11/30\n↓\n11/27~11/30',
      );
    });

    test('1日のお休み (服用再開日が開始日の翌日) は、範囲の始まりと終わりに同じ日を出す', () {
      expect(
        PillSheetModifiedHistoryPillNumberOrDate.changedRestDuration(
          changedRestDurationValue(
            beforeBeginDate: DateTime.parse('2026-12-08'),
            beforeEndDate: DateTime.parse('2026-12-10'),
            afterBeginDate: DateTime.parse('2026-12-08'),
            afterEndDate: DateTime.parse('2026-12-09'),
          ),
        ),
        '12/08~12/09\n↓\n12/08~12/08',
      );
    });

    test('変更前が保存済みの0日のお休み (開始日と服用再開日が同じ日) なら、変更前の範囲の終わりに開始日を出し、範囲を逆転させない', () {
      expect(
        PillSheetModifiedHistoryPillNumberOrDate.changedRestDuration(
          changedRestDurationValue(
            beforeBeginDate: DateTime.parse('2026-12-08'),
            beforeEndDate: DateTime.parse('2026-12-08'),
            afterBeginDate: DateTime.parse('2026-12-08'),
            afterEndDate: DateTime.parse('2026-12-10'),
          ),
        ),
        '12/08~12/08\n↓\n12/08~12/09',
      );
    });

    test('変更後が0日のお休み (開始日と服用再開日が同じ日) なら、変更後の範囲の終わりに開始日を出し、範囲を逆転させない', () {
      expect(
        PillSheetModifiedHistoryPillNumberOrDate.changedRestDuration(
          changedRestDurationValue(
            beforeBeginDate: DateTime.parse('2026-12-08'),
            beforeEndDate: DateTime.parse('2026-12-10'),
            afterBeginDate: DateTime.parse('2026-12-01'),
            afterEndDate: DateTime.parse('2026-12-01'),
          ),
        ),
        '12/08~12/09\n↓\n12/01~12/01',
      );
    });

    test('変更前か変更後の服用再開日が無い (服用お休み中) なら、空文字を返す', () {
      expect(
        PillSheetModifiedHistoryPillNumberOrDate.changedRestDuration(
          changedRestDurationValue(
            beforeBeginDate: DateTime.parse('2026-12-08'),
            beforeEndDate: null,
            afterBeginDate: DateTime.parse('2026-12-08'),
            afterEndDate: DateTime.parse('2026-12-12'),
          ),
        ),
        '',
      );
    });
  });
}
