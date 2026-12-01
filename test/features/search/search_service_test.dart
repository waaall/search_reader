// 搜索服务回归测试：确认全库 FTS 命中后只读取章节范围，并串行处理请求。
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:search_reader/core/db/daos.dart';
import 'package:search_reader/core/storage/book_storage.dart';
import 'package:search_reader/features/search/search_service.dart';

import '../../support/application_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('多个书籍命中时不读取任何整本全文', () async {
    final rows = [
      _row(bookId: 1, title: '书一', content: '前文你好后文'),
      _row(bookId: 2, title: '书二', content: '另一处你好内容'),
    ];
    final storage = _FakeBookStorage({1: '前文你好后文', 2: '另一处你好内容'});
    final service = SearchService(dao: _FakeSearchDao(rows), storage: storage);

    final result = await service.search('你好');
    final hits = result.hits;

    expect(hits, hasLength(2));
    expect(storage.chapterReads, [1, 2]);
    expect(hits.first.snippet, contains('<mark>你好</mark>'));
  });

  test('新搜索等待旧搜索释放当前章节后再执行', () async {
    final firstReadStarted = Completer<void>();
    final releaseFirstRead = Completer<void>();
    final storage = _FakeBookStorage(
      {1: '你好内容'},
      beforeRead: (bookId) async {
        if (bookId == 1 && !firstReadStarted.isCompleted) {
          firstReadStarted.complete();
          await releaseFirstRead.future;
        }
      },
    );
    final service = SearchService(
      dao: _FakeSearchDao([_row(bookId: 1, title: '书', content: '你好内容')]),
      storage: storage,
    );

    final first = service.search('你好');
    await firstReadStarted.future;
    final second = service.search('你好');
    await Future<void>.delayed(Duration.zero);
    expect(storage.chapterReads, [1]);

    releaseFirstRead.complete();
    await first;
    await second;
    expect(storage.chapterReads, [1, 1]);
  });

  test('长章节只保留命中附近摘要并返回章节内全局偏移', () async {
    final directory = await Directory.systemTemp.createTemp('search_excerpt_');
    try {
      final storage = BookStorage(rootProvider: () async => directory);
      final prefix = '前文🙂' * 20000;
      final suffix = '后文' * 20000;
      final content = '$prefix搜索目标$suffix';
      final staged = await storage.stageTextFile(content);
      final result = await SearchService(
        dao: _FakeSearchDao([
          _row(
            bookId: 1,
            title: '长书',
            content: content,
            filePath: staged.stagedPath,
          ),
        ]),
        storage: storage,
      ).search('搜索目标');
      final hit = result.hits;

      expect(hit, hasLength(1));
      expect(hit.single.charOffset, prefix.length);
      expect(hit.single.snippet, contains('<mark>搜索目标</mark>'));
      expect(hit.single.snippet.length, lessThan(200));
      expect(await storage.exists(staged.stagedPath), isTrue);
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('同一章节返回多个出现位置且英文定位不区分大小写', () async {
    const content = 'Alice 先出现，随后 ALICE 再出现。';
    final storage = _FakeBookStorage({1: content});
    final dao = _FakeSearchDao([_row(bookId: 1, title: '书', content: content)]);
    final service = SearchService(dao: dao, storage: storage, resultLimit: 2);

    final result = await service.search('alice');

    expect(result.hits, hasLength(2));
    expect(result.hits.map((hit) => hit.charOffset), [
      content.indexOf('Alice'),
      content.indexOf('ALICE'),
    ]);
    expect(result.hits.every((hit) => hit.matchLength == 5), isTrue);
    expect(result.truncated, isFalse);
    expect(result.bookMatches.single.chapterCount, 1);
    expect(dao.bookMatchQueries, 0);
  });

  test('摘要合并空白但保留原文文件、命中数量与跳转坐标', () async {
    final directory = await Directory.systemTemp.createTemp(
      'search_whitespace_',
    );
    try {
      final storage = BookStorage(rootProvider: () async => directory);
      const query = '搜索目标';
      const content = '前文🙂\r\n\r\n\t  搜索目标\n\n间隔文字\r\n\t  搜索目标\t\t后文';
      final staged = await storage.stageTextFile(content);
      final service = SearchService(
        dao: _FakeSearchDao([
          _row(
            bookId: 1,
            title: '书',
            content: content,
            filePath: staged.stagedPath,
          ),
        ]),
        storage: storage,
      );

      final result = await service.search(query);

      expect(result.hits, hasLength(2));
      expect(result.hits.map((hit) => hit.charOffset), [
        content.indexOf(query),
        content.lastIndexOf(query),
      ]);
      for (final hit in result.hits) {
        expect(hit.matchLength, query.length);
        expect(hit.snippet, contains('<mark>$query</mark>'));
        expect(hit.snippet, isNot(matches(RegExp(r'[\r\n\t]|\s{2,}'))));
        // 摘要变短不影响阅读器按原文坐标定位关键词。
        expect(
          content.substring(hit.charOffset, hit.charOffset + hit.matchLength),
          query,
        );
      }
      final storedContent = await storage
          .readUtf8RangeChunks(
            staged.stagedPath,
            startByte: 0,
            endByte: utf8.encode(content).length,
          )
          .join();
      expect(storedContent, content);
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('结果超过展示上限时截断并明确标记', () async {
    const content = '命中 命中 命中';
    final dao = _FakeSearchDao(
      [_row(bookId: 1, title: '书', content: content)],
      indexedBookMatches: const [
        SearchBookMatch(bookId: 1, title: '书', chapterCount: 1),
      ],
    );
    final service = SearchService(
      dao: dao,
      storage: _FakeBookStorage({1: content}),
      resultLimit: 2,
    );

    final result = await service.search('命中');

    expect(result.hits, hasLength(2));
    expect(result.truncated, isTrue);
    expect(result.bookMatches.single.chapterCount, 1);
    expect(dao.bookMatchQueries, 1);

    final filtered = await service.search('命中', bookId: 1);
    expect(filtered.truncated, isTrue);
    expect(filtered.hits, hasLength(2));
    expect(dao.bookMatchQueries, 1);
  });

  test('截断的全库结果保留所有命中书籍和章节数，按书可定位遗漏的结果', () async {
    final fixture = ApplicationFixture();
    await fixture.open();
    addTearDown(fixture.close);
    final first = await fixture.importBytes(
      '甲书.txt',
      utf8.encode('第一章\n${'江湖风云。' * 140}\n第二章\n又回到江湖。'),
    );
    final second = await fixture.importBytes(
      '乙书.txt',
      utf8.encode('第一章\n开头无匹配。\n第二章\n一行前文。\n江湖就在这里。'),
    );
    final service = SearchService(
      dao: SearchDao(database: fixture.db),
      storage: fixture.storage,
    );

    final global = await service.search('江湖');

    expect(global.truncated, isTrue);
    expect(global.hits, hasLength(kDefaultSearchResultLimit));
    expect(global.hits.map((hit) => hit.bookId).toSet(), {first.bookId});
    expect(
      {for (final book in global.bookMatches) book.bookId: book.chapterCount},
      {first.bookId: 2, second.bookId: 1},
    );

    final filtered = await service.search('江湖', bookId: second.bookId);

    expect(filtered.truncated, isFalse);
    expect(filtered.hits.single.bookId, second.bookId);
    expect(filtered.hits.single.chapterIndex, 1);
    expect(filtered.hits.single.charOffset, '第二章\n一行前文。\n'.length);
    expect(filtered.hits.single.snippet, contains('<mark>江湖</mark>'));
  });

  test('候选章节触顶且部分读取失败时仍统计书籍，统计失败保留可读结果', () async {
    const content = '正文里的命中';
    final dao = _FakeSearchDao([
      for (final id in [1, 2, 3])
        _row(bookId: id, title: '书$id', content: content),
    ]);
    final service = SearchService(
      dao: dao,
      storage: _FakeBookStorage(
        {1: content, 2: content, 3: content},
        beforeRead: (bookId) async {
          if (bookId == 2) throw const FileSystemException('暂时无法访问');
        },
      ),
      resultLimit: 2,
    );

    final result = await service.search('命中');

    expect(dao.bookMatchQueries, 1);
    expect(result.truncated, isTrue);
    expect(result.issues.single.bookId, 2);
    expect(result.bookMatchesUnavailable, isTrue);
    expect(result.bookMatches.map((book) => book.bookId), [1, 3]);
    expect(result.hits.map((hit) => hit.bookId), [1, 3]);
  });

  test('查询词跨文件块时仍返回一次正确命中', () async {
    const content = '前文Alice后文';
    final service = SearchService(
      dao: _FakeSearchDao([_row(bookId: 1, title: '书', content: content)]),
      storage: _FakeBookStorage({1: content}, chunkChars: 5),
    );

    final result = await service.search('alice');

    expect(result.hits, hasLength(1));
    expect(result.hits.single.charOffset, content.indexOf('Alice'));
    expect(result.hits.single.snippet, contains('<mark>Alice</mark>'));
  });

  test('仅命中章节标题时保留章节开头作为回退结果', () async {
    const content = '这段正文不包含查询词，只用于验证章节开头摘要。';
    final service = SearchService(
      dao: _FakeSearchDao([
        _row(bookId: 1, title: '书', chapterTitle: '搜索目标', content: content),
      ]),
      storage: _FakeBookStorage({1: content}, chunkChars: 5),
    );

    final result = await service.search('搜索目标');

    expect(result.hits, hasLength(1));
    expect(result.hits.single.chapterTitle, '搜索目标');
    expect(result.hits.single.charOffset, 0);
    expect(result.hits.single.matchLength, 0);
    expect(result.hits.single.snippet, startsWith('这段正文'));
    expect(result.hits.single.snippet, isNot(contains('<mark>')));
  });

  test('局部读取失败保留前后正常命中并报告原因，重试后清除问题', () async {
    var failing = true;
    final storage = _FakeBookStorage(
      {1: '你好前文', 2: '你好中间', 3: '你好后文'},
      beforeRead: (id) async {
        if (id == 2 && failing) throw const FileSystemException('暂时无法访问');
      },
    );
    final service = SearchService(
      dao: _FakeSearchDao([
        for (final id in [1, 2, 3])
          _row(bookId: id, title: '书$id', content: '你好正文'),
      ]),
      storage: storage,
    );
    final partial = await service.search('你好');
    expect(partial.hits.map((hit) => hit.bookId), [1, 3]);
    expect(partial.isIncomplete, isTrue);
    expect(partial.issues.single.bookId, 2);
    expect(partial.issues.single.error, isA<FileSystemException>());
    expect(storage.chapterReads, [1, 2, 3]);

    failing = false;
    final complete = await service.search('你好');
    expect(complete.hits, hasLength(3));
    expect(complete.isIncomplete, isFalse);
  });

  test('所有候选不可读时返回不完整状态而不是普通零结果', () async {
    final service = SearchService(
      dao: _FakeSearchDao([_row(bookId: 1, title: '书', content: '你好正文')]),
      storage: _FakeBookStorage(
        {1: '你好正文'},
        beforeRead: (_) async {
          throw const FileSystemException('暂时无法访问');
        },
      ),
    );
    final result = await service.search('你好');
    expect(result.hits, isEmpty);
    expect(result.isIncomplete, isTrue);
  });
}

ChapterMatchRow _row({
  required int bookId,
  required String title,
  required String content,
  String chapterTitle = '第一章',
  String? filePath,
}) {
  return ChapterMatchRow(
    bookId: bookId,
    bookTitle: title,
    bookFilePath: filePath ?? 'books/$bookId.txt',
    chapterId: bookId,
    chapterIndex: 0,
    chapterTitle: chapterTitle,
    chapterStart: 0,
    chapterEnd: content.length,
    chapterStartByte: 0,
    chapterEndByte: utf8.encode(content).length,
  );
}

class _FakeSearchDao extends SearchDao {
  _FakeSearchDao(this.rows, {this.indexedBookMatches});

  final List<ChapterMatchRow> rows;
  final List<SearchBookMatch>? indexedBookMatches;
  int bookMatchQueries = 0;

  @override
  Future<List<ChapterMatchRow>> queryMatches(
    String ftsQuery, {
    int limit = 100,
    int? bookId,
  }) async {
    return rows
        .where((row) => bookId == null || row.bookId == bookId)
        .take(limit)
        .toList(growable: false);
  }

  @override
  Future<List<SearchBookMatch>> queryMatchingBooks(String ftsQuery) async {
    bookMatchQueries++;
    return indexedBookMatches ?? (throw StateError('无法统计命中书籍'));
  }
}

class _FakeBookStorage extends BookStorage {
  _FakeBookStorage(this.contents, {this.beforeRead, this.chunkChars});

  final Map<int, String> contents;
  final Future<void> Function(int bookId)? beforeRead;
  final int? chunkChars;
  final List<int> chapterReads = [];

  @override
  Stream<String> readUtf8RangeChunks(
    String relativePath, {
    required int startByte,
    required int endByte,
    int chunkBytes = 64 * 1024,
  }) async* {
    final bookId = int.parse(relativePath.split('/').last.split('.').first);
    chapterReads.add(bookId);
    await beforeRead?.call(bookId);
    final content = contents[bookId]!;
    final size = chunkChars;
    if (size == null) {
      yield content;
      return;
    }
    for (var start = 0; start < content.length; start += size) {
      final end = (start + size).clamp(0, content.length);
      yield content.substring(start, end);
    }
  }
}
