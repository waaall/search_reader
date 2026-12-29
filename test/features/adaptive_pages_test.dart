import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:search_reader/domain/book.dart';
import 'package:search_reader/domain/reader_settings.dart';
import 'package:search_reader/domain/reading_progress.dart';
import 'package:search_reader/features/library/library_page.dart';
import 'package:search_reader/features/library/library_provider.dart';
import 'package:search_reader/features/settings/app_locale_provider.dart';
import 'package:search_reader/features/settings/cover_preferences.dart';
import 'package:search_reader/features/library/widgets/book_art.dart';
import 'package:search_reader/features/settings/settings_page.dart';
import 'package:search_reader/features/settings/settings_provider.dart';
import 'package:search_reader/l10n/app_localizations.dart';
import 'package:search_reader/shared/theme/app_theme.dart';

class _Library extends LibraryNotifier {
  _Library(this.books);
  final List<Book> books;

  @override
  Future<LibraryState> build() async => LibraryState(
    books: books,
    progressByBookId: const {
      2: BookProgressSummary(bookId: 2, currentChar: 36, totalChars: 100),
    },
  );
}

class _Covers extends CoverPreferencesNotifier {
  @override
  Future<CoverPreferences> build() async => const CoverPreferences();

  @override
  Future<void> setBook(int id, CoverStyle? style) async {
    state = AsyncData(CoverPreferences(overrides: {id: ?style}));
  }

  @override
  Future<void> setDefault(CoverStyle style) async {
    state = AsyncData(CoverPreferences(defaultStyle: style));
  }
}

class _Settings extends ReaderSettingsNotifier {
  @override
  Future<ReaderSettings> build() async =>
      const ReaderSettings(fontSize: FontSizeLevel.extraLarge);
}

class _Locale extends AppLocaleNotifier {
  @override
  Future<AppLocaleMode> build() async => AppLocaleMode.system;
}

Book _book(int id, String title, {bool read = false}) => Book(
  id: id,
  title: title,
  filePath: 'book$id',
  encoding: 'utf8',
  totalChars: 120000,
  createdAt: DateTime(2025),
  lastReadAt: read ? DateTime(2026) : null,
);

Widget _app(
  Widget page, {
  List<Book> books = const [],
  double scale = 1,
  bool dark = false,
  String language = 'zh',
}) => ProviderScope(
  overrides: [
    libraryProvider.overrideWith(() => _Library(books)),
    coverPreferencesProvider.overrideWith(_Covers.new),
    readerSettingsProvider.overrideWith(_Settings.new),
    appLocaleProvider.overrideWith(_Locale.new),
  ],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: Locale(language),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: dark ? AppTheme.dark() : AppTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: page,
  ),
);

void main() {
  testWidgets('宽屏续读跳过新导入的未读书，其他书籍两列展示且不重复', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(
        const LibraryPage(),
        books: [_book(1, '新导入'), _book(2, '最近阅读', read: true), _book(3, '另一册')],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('最近阅读'), findsOneWidget);
    expect(find.text('36%'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('新导入')).dy,
      tester.getTopLeft(find.text('另一册')).dy,
    );
    await tester.longPress(find.text('最近阅读'));
    await tester.pumpAndSettle();
    expect(find.text('已选 1 本'), findsOneWidget);
    await tester.tap(find.text('新导入'));
    await tester.pumpAndSettle();
    expect(find.text('已选 2 本'), findsOneWidget);
    await tester.tap(find.byTooltip('退出多选'));
    await tester.pumpAndSettle();
    expect(find.text('继续阅读'), findsOneWidget);
  });

  testWidgets('单本封面可以独立更换并恢复默认，续读卡片同步使用书籍的风格', (tester) async {
    await tester.pumpWidget(
      _app(
        const LibraryPage(),
        books: [_book(2, '山路', read: true), _book(1, '绿水')],
      ),
    );
    await tester.pumpAndSettle();
    Future<void> change(String style) async {
      await tester.tap(find.byTooltip('详情').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('更换封面'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(style));
      await tester.pumpAndSettle();
    }

    await change('写实精装');
    expect(
      tester.widget<ReadingBannerArt>(find.byType(ReadingBannerArt)).style,
      CoverStyle.hardback,
    );
    expect(
      tester.widget<BookCover>(find.byType(BookCover).last).style,
      CoverStyle.landscape,
    );
    await change('跟随书架默认风格');
    expect(
      tester.widget<ReadingBannerArt>(find.byType(ReadingBannerArt)).style,
      CoverStyle.landscape,
    );
  });

  testWidgets('在设置页更换书架默认封面后返回立即生效', (tester) async {
    await tester.pumpWidget(_app(const LibraryPage(), books: [_book(1, '绿水')]));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('现代简约'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(
      tester.widget<BookCover>(find.byType(BookCover)).style,
      CoverStyle.modern,
    );
  });

  testWidgets('矮屏空书架可滚动至导入按钮', (tester) async {
    await tester.binding.setSurfaceSize(const Size(568, 280));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const LibraryPage()));
    await tester.pumpAndSettle();
    final button = find.text('导入第一本书');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);
  });

  for (final page in [const LibraryPage(), const SettingsPage()]) {
    testWidgets('窄屏深色英文大字布局 ${page.runtimeType}', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          page,
          books: [
            _book(2, 'Very long title ' * 8, read: true),
            _book(1, 'Second'),
          ],
          dark: true,
          language: 'en',
          scale: 1.8,
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -800));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
