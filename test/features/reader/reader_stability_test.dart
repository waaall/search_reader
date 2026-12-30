// 阅读稳定性回归：覆盖系统缩放变化、分页连续性和非均匀段落的字符定位。
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:search_reader/domain/render_segment.dart';
import 'package:search_reader/features/reader/lazy_chapter_paginator.dart';
import 'package:search_reader/features/reader/reader_page.dart';
import 'package:search_reader/features/reader/widgets/paper_turn.dart';
import 'package:search_reader/features/reader/reader_text_layout.dart';
import 'package:search_reader/features/reader/segment_text_source.dart';
import 'package:search_reader/l10n/app_localizations.dart';

const _style = TextStyle(fontSize: 18, height: 1.7);
const _padding = EdgeInsets.fromLTRB(20, 48, 20, 32);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final scale in [1.0, 1.5, 2.0, 3.0]) {
    test('缩放 $scale 倍时每页实际高度受限且拼回正文无缺失', () async {
      final text = '这是带有标点和换行的正文。🙂\n' * 40;
      final layout = ReaderTextLayout(textScaler: TextScaler.linear(scale));
      final source = SegmentTextSource(
        segments: [_segment(text)],
        chapterStartChar: 0,
        readSegment: (_) async => text,
        initialSegmentIndex: 0,
        initialSegmentText: text,
      );
      final paginator = LazyChapterPaginator(
        source: source,
        style: _style,
        contentWidth: 360,
        contentHeight: 500,
        layout: layout,
      );
      var cursor = 0;
      final pages = <String>[];
      while (cursor < text.length) {
        final page = await paginator.pageFrom(cursor);
        expect(page.endOffset, greaterThan(cursor));
        final painter = layout.createPainter(page.text, _style, 360);
        expect(painter.height, lessThanOrEqualTo(500));
        painter.dispose();
        pages.add(page.text);
        final backwards = await paginator.pageEndingAt(page.endOffset);
        final backwardsPainter = layout.createPainter(
          backwards.text,
          _style,
          360,
        );
        expect(backwardsPainter.height, lessThanOrEqualTo(500));
        backwardsPainter.dispose();
        expect(
          backwards.text,
          text.substring(backwards.startOffset, page.endOffset),
        );
        cursor = page.endOffset;
      }
      expect(pages.join(), text);
    });
  }

  testWidgets('动态系统缩放保留当前页起点并重新分页，前后页仍连续', (tester) async {
    final text = '天地玄黄宇宙洪荒日月盈昃辰宿列张' * 400;
    var reportedOffset = 0;
    Widget subject(double scale) => _app(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: SegmentedPaginatedReaderView(
          segments: [_segment(text)],
          chapterStartChar: 0,
          initialSegmentIndex: 0,
          initialSegmentText: text,
          initialCharOffset: 0,
          loadSegment: (_) async => text,
          contentWidth: 760,
          contentHeight: 520,
          padding: _padding,
          textStyle: _style,
          themeBg: Colors.white,
          themeFg: Colors.black,
          chapterTitle: '正文',
          menuVisible: false,
          chapterBookmarkOffsets: const {},
          onCharOffsetChanged: (offset) => reportedOffset = offset,
          onTapCenter: () {},
          onPrevChapter: null,
          onNextChapter: null,
          onOpenChapters: () {},
          onOpenSettings: () {},
          onAddBookmark: (_) {},
          onBack: (_) async {},
          searchQuery: '天地',
          activeSearchOffset: 0,
          activeSearchLength: 2,
        ),
      ),
    );

    await tester.pumpWidget(subject(1));
    await tester.pumpAndSettle();
    final firstLength = _bodyParagraph(tester, text).text.toPlainText().length;
    await tester.tapAt(const Offset(750, 300));
    await tester.pumpAndSettle();
    expect(reportedOffset, firstLength);

    await tester.pumpWidget(subject(2));
    await tester.pumpAndSettle();
    final paragraph = _bodyParagraph(tester, text);
    final pageText = paragraph.text.toPlainText();
    expect(reportedOffset, firstLength);
    expect(
      pageText,
      text.substring(firstLength, firstLength + pageText.length),
    );
    expect(pageText.length, lessThan(firstLength));
    final lastBox = paragraph
        .getBoxesForSelection(
          TextSelection(
            baseOffset: pageText.length - 1,
            extentOffset: pageText.length,
          ),
        )
        .last;
    expect(lastBox.bottom, lessThanOrEqualTo(520));

    await tester.tapAt(const Offset(750, 300));
    await tester.pumpAndSettle();
    expect(reportedOffset, firstLength + pageText.length);
    await tester.tapAt(const Offset(30, 300));
    await tester.pumpAndSettle();
    expect(reportedOffset, firstLength);
  });

  testWidgets('点击、滑动和连续翻页不会丢页，关闭动画和系统减少动态效果均立即切页', (tester) async {
    final text = '书页翻动，这是正文。' * 600;
    final offsets = <int>[];
    await tester.pumpWidget(_pages(text, offsets));
    await tester.pumpAndSettle();
    final firstLength = _bodyParagraph(tester, text).text.toPlainText().length;
    Future<void> next() async {
      await tester.tapAt(const Offset(730, 300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
    }

    await next();
    expect(tester.widget<PaperTurn>(find.byType(PaperTurn)).forward, isTrue);
    expect(offsets.last, firstLength);
    await next();
    expect(offsets.last, greaterThan(firstLength));
    await tester.pumpAndSettle();
    expect(find.byType(PaperTurn), findsNothing);
    await tester.dragFrom(const Offset(220, 300), const Offset(300, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(tester.widget<PaperTurn>(find.byType(PaperTurn)).forward, isFalse);
    expect(offsets.last, firstLength);
    await tester.pumpAndSettle();
    await tester.pumpWidget(_pages(text, offsets, enabled: false));
    await next();
    expect(find.byType(PaperTurn), findsNothing);
    expect(offsets.last, greaterThan(firstLength));
    await tester.pumpWidget(_pages(text, offsets, reduceMotion: true));
    await next();
    expect(find.byType(PaperTurn), findsNothing);
    expect(offsets, hasLength(5));
  });

  testWidgets('拖动实时预览，停住不自动播放，反拖后松手回弹且保留历史', (tester) async {
    final text = '书页翻动，这是正文。' * 600;
    final offsets = <int>[];
    await tester.pumpWidget(_pages(text, offsets));
    await tester.pumpAndSettle();
    final firstLength = _bodyParagraph(tester, text).text.toPlainText().length;
    final finder = find.byType(PaperTurn);
    double progress() => tester.widget<PaperTurn>(finder).progress.value;
    final drag = await tester.startGesture(const Offset(700, 450));
    await drag.moveTo(const Offset(560, 450));
    await tester.pumpAndSettle();
    expect(progress(), closeTo(.2, .01));
    await drag.moveTo(const Offset(350, 450));
    await tester.pump();
    expect(progress(), closeTo(.5, .01));
    await tester.pump(const Duration(seconds: 1));
    expect(progress(), closeTo(.5, .01));
    await drag.moveTo(const Offset(630, 450));
    await tester.pump();
    expect(progress(), closeTo(.1, .01));
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(progress(), inExclusiveRange(0, .1));
    await tester.pumpAndSettle();
    expect(finder, findsNothing);
    expect(offsets, isEmpty);
    await tester.tapAt(const Offset(720, 320));
    await tester.pumpAndSettle();
    final back = await tester.startGesture(const Offset(80, 180));
    await back.moveBy(const Offset(330, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<PaperTurn>(finder).forward, isFalse);
    expect(offsets, [firstLength]);
    await back.cancel();
    await tester.pumpAndSettle();
    expect(offsets, [firstLength]);
    await tester.dragFrom(const Offset(80, 180), const Offset(340, 0));
    await tester.pumpAndSettle();
    expect(offsets, [firstLength, 0]);
  });

  testWidgets('松手从当前折页接续动画，短距离快速轻扫也能翻页', (tester) async {
    final offsets = <int>[];
    await tester.pumpWidget(_pages('第一段文字。' * 900, offsets));
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(const Offset(700, 200));
    await drag.moveBy(const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(offsets, isEmpty);
    await drag.up();
    await tester.pump();
    final progress = tester.widget<PaperTurn>(find.byType(PaperTurn)).progress;
    expect(progress.value, closeTo(.5, .01));
    await tester.pump(const Duration(milliseconds: 70));
    expect(progress.value, greaterThan(.5));
    await tester.pumpAndSettle();
    expect(offsets, hasLength(1));
    await tester.flingFrom(const Offset(120, 280), const Offset(90, 0), 1300);
    await tester.pumpAndSettle();
    expect(offsets.last, 0);
  });

  testWidgets('跨分片预览未加载时取消，迟到的结果不会移动进度或覆盖当前页', (tester) async {
    final tail = Completer<String>();
    final offsets = <int>[];
    final text = 'a' * 2048;
    await tester.pumpWidget(_pages(text, offsets, tail: tail));
    await tester.pumpAndSettle();
    final before = _bodyParagraph(tester, text).text.toPlainText();
    final drag = await tester.startGesture(const Offset(700, 250));
    await drag.moveBy(const Offset(-270, 0));
    await tester.pump();
    await drag.cancel();
    tail.complete('b' * 64);
    await tester.pumpAndSettle();
    expect(offsets, isEmpty);
    expect(find.byType(PaperTurn), findsNothing);
    expect(_bodyParagraph(tester, text).text.toPlainText(), before);
  });

  testWidgets('短段落密集时搜索目标可见，保存进度对应实际可见行', (tester) async {
    final prefix = '甲\n' * 200;
    final text = '$prefix目标位置${'后文' * 6000}';
    final offset = prefix.length;
    var reportedOffset = offset;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        SegmentedScrollReaderView(
          segments: [_segment(text)],
          chapterStartChar: 0,
          initialSegmentIndex: 0,
          initialSegmentText: text,
          initialCharOffset: offset,
          loadSegment: (_) async => text,
          controller: controller,
          padding: _padding,
          textStyle: _style,
          themeBg: Colors.white,
          themeFg: Colors.black,
          chapterTitle: '正文',
          menuVisible: false,
          onCharOffsetChanged: (value) => reportedOffset = value,
          onTapCenter: () {},
          onPrevChapter: null,
          onNextChapter: null,
          onOpenChapters: () {},
          onOpenSettings: () {},
          onAddBookmark: (_) {},
          onBack: (_) async {},
          searchQuery: '目标位置',
          activeSearchOffset: offset,
          activeSearchLength: 4,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final paragraph = _bodyParagraph(tester, text);
    final targetBox = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: offset, extentOffset: offset + 4),
        )
        .first;
    final targetY = paragraph
        .localToGlobal(Offset(targetBox.left, targetBox.top))
        .dy;
    final viewport = tester.getRect(find.byType(CustomScrollView));
    expect(viewport.top, greaterThanOrEqualTo(48));
    expect(viewport.bottom, lessThanOrEqualTo(600 - _padding.bottom));
    expect(targetY, inInclusiveRange(viewport.top, viewport.bottom));
    expect(reportedOffset, offset);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    final visible = paragraph
        .getPositionForOffset(
          paragraph.globalToLocal(viewport.topLeft + Offset(_padding.left, 0)),
        )
        .offset;
    expect(reportedOffset, visible);
    expect(reportedOffset, greaterThan(offset));
  });
}

Widget _pages(
  String text,
  List<int> offsets, {
  bool enabled = true,
  bool reduceMotion = false,
  Completer<String>? tail,
}) => _app(
  MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: SegmentedPaginatedReaderView(
      segments: [
        _segment(text),
        if (tail != null)
          RenderSegment(
            id: 2,
            chapterId: 1,
            segmentIndex: 1,
            startChar: text.length,
            endChar: text.length + 64,
            startByte: utf8.encode(text).length,
            endByte: utf8.encode(text).length + 64,
          ),
      ],
      chapterStartChar: 0,
      initialSegmentIndex: 0,
      initialSegmentText: text,
      initialCharOffset: 0,
      loadSegment: (i) async => i == 0 ? text : await tail!.future,
      contentWidth: 760,
      contentHeight: 520,
      padding: _padding,
      textStyle: _style,
      themeBg: Colors.white,
      themeFg: Colors.black,
      chapterTitle: '正文',
      menuVisible: false,
      chapterBookmarkOffsets: const {},
      onCharOffsetChanged: offsets.add,
      onTapCenter: () {},
      onPrevChapter: null,
      onNextChapter: null,
      onOpenChapters: () {},
      onOpenSettings: () {},
      onAddBookmark: (_) {},
      onBack: (_) async {},
      paperTurn: enabled,
    ),
  ),
);
Widget _app(Widget reader) => MaterialApp(
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: Scaffold(body: reader),
);

RenderParagraph _bodyParagraph(WidgetTester tester, String source) {
  final finder = find.byWidgetPredicate((widget) {
    if (widget is! RichText) return false;
    final text = widget.text.toPlainText();
    return text.length > 16 && source.contains(text);
  });
  expect(finder, findsOneWidget);
  return tester.renderObject<RenderParagraph>(finder);
}

RenderSegment _segment(String text) => RenderSegment(
  id: 1,
  chapterId: 1,
  segmentIndex: 0,
  startChar: 0,
  endChar: text.length,
  startByte: 0,
  endByte: utf8.encode(text).length,
);
