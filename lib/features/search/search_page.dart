// 搜索页：管理输入防抖、请求竞态保护、按书筛选与结果展示。
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/daos.dart';
import '../../core/db/text_index.dart';
import '../../shared/l10n/app_l10n.dart';
import '../../shared/navigation/app_routes.dart';
import '../../shared/theme/app_tokens.dart';
import '../../shared/widgets/app_animated_switcher.dart';
import '../../shared/widgets/app_page.dart';
import '../reader/reader_page.dart';
import '../reader/reader_search_context.dart';
import '../recovery/application_data_recovery_notice.dart';
import 'search_service.dart';

typedef SearchRunner =
    Future<SearchResultSet> Function(
      String raw, {
      int? bookId,
      SearchCancellationCheck? isCancelled,
    });

class SearchPage extends ConsumerStatefulWidget {
  final SearchRunner? search;
  final Duration debounceDuration;

  const SearchPage({
    super.key,
    this.search,
    this.debounceDuration = const Duration(milliseconds: 250),
  });

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _controller = TextEditingController();
  late final SearchRunner _search;
  Timer? _debounce;
  int _searchGeneration = 0;
  SearchResultSet _result = SearchResultSet.empty;
  SearchResultSet? _bookResult;
  String _resultQuery = '';
  int? _selectedBookId;
  bool _loading = false;
  bool _queryTooShort = false;
  String? _error;
  String? _bookError;

  bool get _queriesSelectedBook => _result.truncated && _selectedBookId != null;
  SearchResultSet? get _visibleResult =>
      _queriesSelectedBook ? _bookResult : _result;

  @override
  void initState() {
    super.initState();
    _search = widget.search ?? SearchService().search;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchGeneration++;
    _controller.dispose();
    super.dispose();
  }

  // 每次输入变化立即递增世代，使已在执行的旧请求当场失效。
  void _onChanged(String text) {
    final generation = ++_searchGeneration;
    _debounce?.cancel();
    final empty = text.trim().isEmpty;
    final supported = !empty && isSupportedSearchQuery(text);

    if (empty || !supported) {
      setState(() {
        _result = SearchResultSet.empty;
        _bookResult = null;
        _resultQuery = '';
        _selectedBookId = null;
        _loading = false;
        _queryTooShort = !empty;
        _error = null;
        _bookError = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _queryTooShort = false;
      _error = null;
    });

    _debounce = Timer(
      widget.debounceDuration,
      () => _runSearch(text, generation),
    );
  }

  bool _isCurrent(int generation) => mounted && generation == _searchGeneration;

  Future<void> _runSearch(String text, int generation, {int? bookId}) async {
    if (!_isCurrent(generation)) return;

    try {
      final result = await _search(
        text,
        bookId: bookId,
        isCancelled: () => !_isCurrent(generation),
      );
      if (!_isCurrent(generation)) return;
      setState(() {
        if (bookId != null) {
          _bookResult = result;
          return;
        }
        _result = result;
        _bookResult = null;
        _resultQuery = text;
        _selectedBookId = null;
        _loading = false;
        _bookError = null;
      });
    } catch (e) {
      if (!_isCurrent(generation)) return;
      setState(() {
        if (bookId != null) {
          _bookError = '$e';
          return;
        }
        _result = SearchResultSet.empty;
        _bookResult = null;
        _resultQuery = '';
        _selectedBookId = null;
        _loading = false;
        _error = '$e';
        _bookError = null;
      });
    }
  }

  void _selectBook(int? bookId, {bool retry = false}) {
    if (_loading ||
        _resultQuery.isEmpty ||
        (!retry && bookId == _selectedBookId)) {
      return;
    }
    final generation = ++_searchGeneration;
    setState(() {
      _selectedBookId = bookId;
      _bookResult = null;
      _bookError = null;
    });
    if (bookId != null && _result.truncated) {
      unawaited(_runSearch(_resultQuery, generation, bookId: bookId));
    }
  }

  void _retryVisibleSearch() {
    if (_queriesSelectedBook) {
      _selectBook(_selectedBookId, retry: true);
    } else {
      _onChanged(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleResult = _loading ? null : _visibleResult;
    final warnings = [
      if (visibleResult != null && visibleResult.isIncomplete)
        context.l10n.searchPartiallyUnavailable(visibleResult.issues.length),
      if (visibleResult?.bookMatchesUnavailable ?? false)
        context.l10n.searchBookMatchesUnavailable,
    ];
    final colors = Theme.of(context).colorScheme;
    return AppPage(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 0,
        title: Padding(
          padding: EdgeInsets.only(
            left: Navigator.canPop(context) ? 0 : AppSpacing.md,
            right: AppSpacing.md,
          ),
          child: TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: context.l10n.searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: colors.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: colors.primary),
              ),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.l10n.commonClear,
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        _onChanged('');
                      },
                    ),
            ),
            textInputAction: TextInputAction.search,
            onChanged: _onChanged,
          ),
        ),
      ),
      notices: [
        const ApplicationDataRecoveryNotice(),
        if (warnings.isNotEmpty)
          Material(
            key: const ValueKey('search-partial-warning'),
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      warnings.join('\n'),
                      style: TextStyle(color: colors.onErrorContainer),
                    ),
                  ),
                  TextButton(
                    onPressed: _retryVisibleSearch,
                    child: Text(context.l10n.commonRetry),
                  ),
                ],
              ),
            ),
          ),
      ],
      body: AppAnimatedSwitcher(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        key: ValueKey('search-loading'),
        child: CircularProgressIndicator(),
      );
    }
    if (_error != null) {
      return PageHint(
        key: const ValueKey('search-error'),
        icon: Icons.error_outline,
        message: context.l10n.searchFailed(_error!),
        action: TextButton(
          onPressed: _retryVisibleSearch,
          child: Text(context.l10n.commonRetry),
        ),
      );
    }
    if (_controller.text.trim().isEmpty || _queryTooShort) {
      return PageHint(
        key: ValueKey(_queryTooShort ? 'search-too-short' : 'search-empty'),
        icon: Icons.manage_search_rounded,
        message: _queryTooShort
            ? context.l10n.searchMinimumLength
            : context.l10n.searchEmptyHint,
      );
    }
    final facets = _result.bookMatches;
    if (_result.hits.isEmpty && facets.isEmpty) {
      return PageHint(
        key: const ValueKey('search-no-results'),
        icon: Icons.search_off_rounded,
        message: context.l10n.noSearchResults,
      );
    }

    final result = _visibleResult;
    final hits = result?.hits ?? const <SearchHit>[];
    final localFilter = _selectedBookId != null && !_queriesSelectedBook;
    final visibleHits = localFilter
        ? hits.where((hit) => hit.bookId == _selectedBookId).toList()
        : hits;
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      key: ValueKey('search-results-${_result.hits.length}-$_resultQuery'),
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (result != null)
                _ResultSummary(
                  visibleCount: visibleHits.length,
                  loadedCount: hits.length,
                  filtered: localFilter,
                  truncated: result.truncated,
                ),
              if (facets.length > 1)
                SingleChildScrollView(
                  key: const ValueKey('search-book-filters'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      FilterChip(
                        labelStyle: Theme.of(context).textTheme.labelLarge,
                        label: Text(context.l10n.searchAllBooks),
                        selected: _selectedBookId == null,
                        onSelected: (_) => _selectBook(null),
                      ),
                      for (final facet in facets) ...[
                        const SizedBox(width: AppSpacing.sm),
                        FilterChip(
                          labelStyle: Theme.of(context).textTheme.labelLarge,
                          label: Text(
                            context.l10n.searchBookChapterCount(
                              facet.title,
                              facet.chapterCount,
                            ),
                          ),
                          selected: _selectedBookId == facet.bookId,
                          onSelected: (_) => _selectBook(facet.bookId),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        _buildHitList(result, visibleHits),
      ],
    );
  }

  Widget _buildHitList(SearchResultSet? result, List<SearchHit> hits) {
    final bookError = _bookError;
    if (bookError != null || result == null || hits.isEmpty) {
      return SliverFillRemaining(
        child: bookError != null
            ? PageHint(
                icon: Icons.error_outline,
                message: context.l10n.searchFailed(bookError),
                action: TextButton(
                  onPressed: _retryVisibleSearch,
                  child: Text(context.l10n.commonRetry),
                ),
              )
            : result == null
            ? const Center(child: CircularProgressIndicator())
            : PageHint(
                icon: Icons.search_off_rounded,
                message: context.l10n.noSearchResults,
              ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      sliver: SliverList.separated(
        key: ValueKey('search-result-list-${hits.length}-$_selectedBookId'),
        itemCount: hits.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) =>
            _HitTile(hit: hits[i], onTap: () => _openHit(hits[i], result)),
      ),
    );
  }

  void _openHit(SearchHit hit, SearchResultSet result) {
    if (_loading || !identical(result, _visibleResult)) return;
    final bookHits =
        result.hits
            .where((candidate) => candidate.bookId == hit.bookId)
            .toList()
          ..sort((a, b) {
            final chapterOrder = a.chapterIndex.compareTo(b.chapterIndex);
            if (chapterOrder != 0) return chapterOrder;
            return a.charOffset.compareTo(b.charOffset);
          });
    final selectedIndex = bookHits.indexWhere(
      (candidate) =>
          candidate.chapterIndex == hit.chapterIndex &&
          candidate.charOffset == hit.charOffset &&
          candidate.matchLength == hit.matchLength,
    );
    final searchContext = ReaderSearchContext(
      query: _resultQuery,
      targets: [
        for (final candidate in bookHits)
          ReaderSearchTarget(
            chapterIndex: candidate.chapterIndex,
            charOffset: candidate.charOffset,
            matchLength: candidate.matchLength,
          ),
      ],
      initialTargetIndex: selectedIndex < 0 ? 0 : selectedIndex,
    );
    Navigator.of(context).push(
      appRoute(
        (_) => ReaderPage(bookId: hit.bookId, searchContext: searchContext),
      ),
    );
  }
}

class _ResultSummary extends StatelessWidget {
  final int visibleCount;
  final int loadedCount;
  final bool filtered;
  final bool truncated;

  const _ResultSummary({
    required this.visibleCount,
    required this.loadedCount,
    required this.filtered,
    required this.truncated,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [
          Text(
            filtered
                ? context.l10n.searchFilteredResultCount(
                    visibleCount,
                    loadedCount,
                  )
                : context.l10n.searchResultCount(loadedCount),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          if (truncated)
            Text(
              context.l10n.searchResultLimitReached(loadedCount),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _HitTile extends StatelessWidget {
  final SearchHit hit;
  final VoidCallback onTap;

  const _HitTile({required this.hit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        titleTextStyle: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
        subtitleTextStyle: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
        title: Text(
          '${hit.bookTitle} · ${hit.chapterTitle}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: _SnippetText(snippet: hit.snippet),
        ),
        onTap: onTap,
      ),
    );
  }
}

// 渲染含 <mark>...</mark> 的片段：把标记内的部分高亮显示。
class _SnippetText extends StatelessWidget {
  final String snippet;

  const _SnippetText({required this.snippet});

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    final regex = RegExp(r'<mark>(.*?)</mark>');
    final colors = Theme.of(context).colorScheme;
    var lastEnd = 0;
    for (final match in regex.allMatches(snippet)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: snippet.substring(lastEnd, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: TextStyle(
            color: colors.onPrimaryContainer,
            backgroundColor: colors.primaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < snippet.length) {
      spans.add(TextSpan(text: snippet.substring(lastEnd)));
    }
    return Text.rich(
      TextSpan(children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
