import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:pilll/provider/database.dart';
import 'package:pilll/provider/pill_sheet_group.dart';

import '../helper/mock.mocks.dart';

void main() {
  group("#fetchLatestPillSheetGroupProvider", () {
    test("ログイン中のユーザーのピルシートグループを読み、読めなかった時は失敗を呼び出し元へ伝える", () async {
      final database = MockDatabaseConnection();
      // Firestore のクラスは Mock にしないため、読む先を取り出すところで失敗させる
      when(database.pillSheetGroupsReference())
          .thenThrow(const FormatException("読めない"));
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWith((ref) => database)],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(fetchLatestPillSheetGroupProvider)(),
        throwsFormatException,
      );

      verify(database.pillSheetGroupsReference()).called(1);
    });
  });
}
