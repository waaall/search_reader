// 搜索页回归测试：验证请求竞态、结果筛选及摘要中的关键词可见性。

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:search_reader/core/db/daos.dart';
import 'package:search_reader/core/db/text_index.dart';
import 'package:search_reader/features/reader/reader_page.dart';
import 'package:search_reader/features/search/search_page.dart';
import 'package:search_reader/features/search/search_service.dart';
import 'package:search_reader/l10n/app_localizations.dart';

void main() {
  Widget buildSubject(SearchRunner search) {
    return ProviderScope(
      child: MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: SearchPage(search: search, debounceDuration: Duration.zero),
      ),
    );
  }

  SearchHit hit(String label, {int charOffset = 0}) => SearchHit(
    bookId: label.hashCode,
    bookTitle: '$label-book',
    chapterId: label.hashCode,
    chapterIndex: 0,
    chapterTitle: '$label-chapter',
    snippet: label,
    charOffset: charOffset,
    matchLength: label.length,
  );

  testWidgets('较晚完成的旧查询不覆盖新查询结果', (tester) async {
    final completers = <String, Completer<SearchResultSet>>{};
    final cancellationChecks = <String, SearchCancellationCheck?>{};

    Future<SearchResultSet> search(
      String raw, {
      int? bookId,
      SearchCancellationCheck? isCancelled,
    }) {
      cancellationChecks[raw] = isCancelled;
      return (completers[raw] = Completer<SearchResultSet>()).future;
    }

    await tester.pumpWidget(buildSubject(search));
    await tester.enterText(find.byType(TextField), 'old-query');
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'new-query');
    await tester.pump();

    expect(cancellationChecks['old-query']?.call(), isTrue);

    completers['new-query']!.complete(
      SearchResultSet(hits: [hit('new-result')]),
    );
    await tester.pumpAndSettle();
    expect(find.text('new-result-book · new-result-chapter'), findsOneWidget);

    completers['old-query']!.complete(
      SearchResultSet(hits: [hit('old-result')]),
    );
    await tester.pumpAndSettle();
    expect(find.text('new-result-book · new-result-chapter'), findsOneWidget);
    expect(find.text('old-result-book · old-result-chapter'), findsNothing);
  });

  testWidgets('清空输入后忽略未完成的旧查询', (tester) async {
    final completer = Completer<SearchResultSet>();

    Future<SearchResultSet> search(
      String raw, {
      int? bookId,
      SearchCancellationCheck? isCancelled,
    }) => completer.future;

    await tester.pumpWidget(buildSubject(search));
    await tester.enterText(find.byType(TextField), 'pending-query');
    await tester.pump();
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('search-empty')), findsOneWidget);

    completer.complete(SearchResultSet(hits: [hit('stale-result')]));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('search-empty')), findsOneWidget);
    expect(find.text('stale-result-book · stale-result-chapter'), findsNothing);
  });

  testWidgets('单字符查询显示明确提示且不调用搜索服务', (tester) async {
    var calls = 0;
    Future<SearchResultSet> search(
      String raw, {
      int? bookId,
      SearchCancellationCheck? isCancelled,
    }) async {
      calls++;
      return SearchResultSet.empty;
    }

    await tester.pumpWidget(buildSubject(search));
    await tester.enterText(find.byType(TextField), '好');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('search-too-short')), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('完整结果按章节去重计数并在本地筛选', (tester) async {
    final calls = <int?>[];
    Future<SearchResultSet> search(
      String raw, {
      int? bookId,
      SearchCancellationCheck? isCancelled,
    }) async {
      calls.add(bookId);
      return SearchResultSet(
        hits: [hit('first'), hit('second'), hit('second')],
      );
    }

    await tester.pumpWidget(buildSubject(search));
    await tester.enterText(find.byType(TextField), 'query');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('search-book-filters')), findsOneWidget);
    expect(find.text('3 results'), findsOneWidget);
    expect(find.text('second-book · 1 matching chapter'), findsOneWidget);
    await tester.tap(find.text('first-book · 1 matching chapter'));
    await tester.pumpAndSettle();
    expect(find.text('first-book · first-chapter'), findsOneWidget);
    expect(find.text('second-book · second-chapter'), findsNothing);
    expect(calls, [null]);
  });

  testWidgets('截断后可查询未出现在全库列表中的书并跳转到它的命中位置', (tester) async {
    final calls = <int?>[];
    final first = hit('first');
    final hidden = hit('hidden', charOffset: 42);
    Future<SearchResultSet> search(
      String raw, {
      int? bookId,
      SearchCancellationCheck? isCancelled,
    }) async {
      calls.add(bookId);
      if (bookId != null) return SearchResultSet(hits: [hidden]);
      return SearchResultSet(
        hits: List.filled(100, first),
        truncated: true,
        indexedBookMatches: [
          SearchBookMatch(
            bookId: first.bookId,
            title: first.bookTitle,
            chapterCount: 2,
          ),
          SearchBookMatch(
            bookId: hidden.bookId,
            title: hidden.bookTitle,
            chapterCount: 1,
          ),
        ],
      );
    }

    await tester.pumpWidget(buildSubject(search));
    await tester.enterText(find.byType(TextField), 'query');
    await tester.pumpAndSettle();
    expect(find.text('Showing the first 100'), findsOneWidget);
    expect(find.text('hidden-book · hidden-chapter'), findsNothing);

    final hiddenFilter = find.text('hidden-book · 1 matching chapter');
    await tester.ensureVisible(hiddenFilter);
    await tester.pumpAndSettle();
    await tester.tap(hiddenFilter);
    await tester.pumpAndSettle();

    expect(calls, [null, hidden.bookId]);
    expect(find.text('Showing the first 100'), findsNothing);
    expect(find.text('first-book · first-chapter'), findsNothing);
    await tester.tap(find.text('hidden-book · hidden-chapter'));
    await tester.pumpAndSettle();
    final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect(reader.bookId, hidden.bookId);
    expect(reader.searchContext?.targets.single.charOffset, 42);
  });

  testWidgets('切回全库后忽略未完成的按书查询', (tester) async {
    final first = hit('first');
    final hidden = hit('hidden');
    final pending = Completer<SearchResultSet>();
    SearchCancellationCheck? bookCancelled;
    Future<SearchResultSet> search(
      String raw, {
      int? bookId,
      SearchCancellationCheck? isCancelled,
    }) async {
      if (bookId != null) {
        bookCancelled = isCancelled;
        return pending.future;
      }
      return SearchResultSet(
        hits: [first],
        truncated: true,
        indexedBookMatches: [
          SearchBookMatch(
            bookId: first.bookId,
            title: first.bookTitle,
            chapterCount: 1,
          ),
          SearchBookMatch(
            bookId: hidden.bookId,
            title: hidden.bookTitle,
            chapterCount: 1,
          ),
        ],
      );
    }

    await tester.pumpWidget(buildSubject(search));
    await tester.enterText(find.byType(TextField), 'query');
    await tester.pumpAndSettle();
    final hiddenFilter = find.text('hidden-book · 1 matching chapter');
    await tester.ensureVisible(hiddenFilter);
    await tester.pumpAndSettle();
    await tester.tap(hiddenFilter);
    await tester.pump();
    expect(bookCancelled?.call(), isFalse);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final allBooksFilter = find.text('All books');
    await tester.ensureVisible(allBooksFilter);
    await tester.pump();
    await tester.tap(allBooksFilter);
    expect(bookCancelled?.call(), isTrue);
    pending.complete(SearchResultSet(hits: [hidden]));
    await tester.pumpAndSettle();

    expect(find.text('first-book · first-chapter'), findsOneWidget);
    expect(find.text('hidden-book · hidden-chapter'), findsNothing);
  });

  testWidgets('摘要前文含连续换行时关键词仍在两行内可见', (tester) async {
    const query = '搜索目标';
    final content = '${'前文' * 20}段尾。\n\n\t  搜索目标在这里。\r\n\r\n后文';
    final match = findNextTextMatch(content, query)!;
    final snippet = makeSnippetForMatch(content, query, match);
    Future<SearchResultSet> search(
      String raw, {
      int? bookId,
      SearchCancellationCheck? isCancelled,
    }) async => SearchResultSet(
      hits: [
        SearchHit(
          bookId: 1,
          bookTitle: '书',
          chapterId: 1,
          chapterIndex: 0,
          chapterTitle: '第一章',
          snippet: snippet,
          charOffset: match.offset,
          matchLength: match.length,
        ),
      ],
    );

    await tester.pumpWidget(buildSubject(search));
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();

    expect(snippet, startsWith('...'));
    final plainText = snippet
        .replaceAll('<mark>', '')
        .replaceAll('</mark>', '');
    final richText = find.byWidgetPredicate(
      (widget) => widget is RichText && widget.text.toPlainText() == plainText,
    );
    expect(richText, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(richText);
    expect(paragraph.maxLines, 2);
    // 检查实际布局中的文字框，而不只是检查摘要字符串包含关键词。
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(
        baseOffset: plainText.indexOf(query),
        extentOffset: plainText.indexOf(query) + query.length,
      ),
    );
    expect(boxes, isNotEmpty);
  });

  for (final withHits in [true, false]) {
    testWidgets('部分失败提示和重试入口不依赖正常结果数量：$withHits', (tester) async {
      var attempts = 0;
      Future<SearchResultSet> search(
        String raw, {
        int? bookId,
        SearchCancellationCheck? isCancelled,
      }) async {
        attempts++;
        return SearchResultSet(
          hits: withHits ? [hit('normal-result')] : [],
          issues: attempts == 1
              ? [
                  SearchReadIssue(
                    bookId: 2,
                    chapterId: 2,
                    error: StateError('暂时不可读'),
                    stackTrace: StackTrace.current,
                  ),
                ]
              : [],
        );
      }

      await tester.pumpWidget(buildSubject(search));
      await tester.enterText(find.byType(TextField), 'query');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('search-partial-warning')),
        findsOneWidget,
      );
      if (withHits) {
        expect(
          find.text('normal-result-book · normal-result-chapter'),
          findsOneWidget,
        );
      }
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(
        find.byKey(const ValueKey('search-partial-warning')),
        findsNothing,
      );
    });
  }
}
