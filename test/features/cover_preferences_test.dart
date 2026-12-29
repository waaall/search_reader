import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:search_reader/core/db/daos.dart';
import 'package:search_reader/features/settings/cover_preferences.dart';
import 'package:search_reader/features/settings/settings_provider.dart';

import '../support/application_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ApplicationFixture fixture;
  setUp(() async {
    fixture = ApplicationFixture();
    await fixture.open();
  });
  tearDown(() => fixture.close());

  test('默认封面与单本设置独立持久化，恢复跟随和删除书籍会清理覆盖项', () async {
    final imported = await fixture.importBytes(
      '山路.txt',
      utf8.encode('第一章 旅途\n正文内容'),
    );
    final id = imported.bookId;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final covers = coverPreferencesProvider;
    final initial = await container.read(covers.future);
    expect(initial.defaultStyle, CoverStyle.landscape);
    await container.read(covers.notifier).setBook(id, CoverStyle.hardback);
    await container.read(covers.notifier).setDefault(CoverStyle.modern);
    final saved = await container.refresh(covers.future);
    expect(saved.forBook(id), CoverStyle.hardback);
    expect(saved.forBook(id + 1), CoverStyle.modern);
    await container.read(covers.notifier).setBook(id, null);
    expect(
      (await container.refresh(covers.future)).forBook(id),
      CoverStyle.modern,
    );
    await container.read(covers.notifier).setBook(id, CoverStyle.landscape);
    await BookDao().delete(id);
    final result = await container.refresh(covers.future);
    expect(result.overrides, isEmpty);
    expect(result.defaultStyle, CoverStyle.modern);
  });

  test('未识别的封面风格回退到山水，仿真翻页默认开启且能保存关闭状态', () async {
    await SettingsDao().setCoverStyle(null, 'unknown');
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      (await container.read(coverPreferencesProvider.future)).defaultStyle,
      CoverStyle.landscape,
    );
    expect(
      (await container.read(readerSettingsProvider.future)).paperTurn,
      isTrue,
    );
    await container
        .read(readerSettingsProvider.notifier)
        .updatePaperTurn(false);
    expect(
      (await container.refresh(readerSettingsProvider.future)).paperTurn,
      isFalse,
    );
  });
}
