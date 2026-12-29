// 书架页面：导入结果、恢复状态和编码告警分开展示，避免局部异常阻断正常阅读。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/application_data_recovery_provider.dart';
import '../../domain/book.dart';
import '../../shared/l10n/app_formatters.dart';
import '../../shared/l10n/app_l10n.dart';
import '../../shared/navigation/app_routes.dart';
import '../../shared/theme/app_tokens.dart';
import '../../shared/widgets/app_animated_switcher.dart';
import '../../shared/widgets/app_page.dart';
import '../bookmarks/all_bookmarks_page.dart';
import '../reader/reader_page.dart';
import '../recovery/application_data_recovery_notice.dart';
import '../search/search_page.dart';
import '../settings/cover_chooser.dart';
import '../settings/cover_preferences.dart';
import '../settings/settings_page.dart';
import 'library_provider.dart';
import 'library_batch.dart';
import 'widgets/book_art.dart';
import 'widgets/library_batch_notice.dart';
import 'import_warnings_notice.dart';

class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 恢复可能发布新书、删除坏书或清理未完成导入；完成后重新读取书架。
    ref.listen(applicationDataRecoveryProvider, (previous, next) {
      if (previous?.isRunning == true && !next.isRunning) {
        ref.invalidate(libraryProvider);
      }
    });
    final recoveryRunning = ref
        .watch(applicationDataRecoveryProvider)
        .isRunning;
    final asyncState = ref.watch(libraryProvider);
    final state = asyncState.valueOrNull;
    final mutationsDisabled = recoveryRunning || (state?.busy ?? true);
    final selectionLocked =
        state?.busy == true && state?.batch?.kind == LibraryBatchKind.deleting;
    final selectionMode = state?.selectionMode ?? false;
    final selectedCount = state?.selectedIds.length ?? 0;
    final hasBooks = state?.books.isNotEmpty ?? false;

    return PopScope(
      // 多选模式下：拦截系统返回键，先退出多选模式而不是关闭页面
      canPop: !selectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && selectionMode && !selectionLocked) {
          ref.read(libraryProvider.notifier).exitSelection();
        }
      },
      child: AppPage(
        maxWidth: 1060,
        appBar: selectionMode
            ? _SelectionAppBar(
                selectedCount: selectedCount,
                selectionLocked: selectionLocked,
                mutationsDisabled: mutationsDisabled,
              )
            : _NormalAppBar(
                hasBooks: hasBooks,
                mutationsDisabled: mutationsDisabled,
              ),
        notices: [
          const ApplicationDataRecoveryNotice(),
          ImportWarningsNotice(
            bookTitles: state?.decodingWarningTitles ?? const [],
            onDismiss: () =>
                ref.read(libraryProvider.notifier).dismissDecodingWarnings(),
          ),
          if (state != null)
            LibraryBatchNotice(
              state: state,
              onDismiss: ref.read(libraryProvider.notifier).dismissBatch,
              onRetry: mutationsDisabled
                  ? null
                  : ref.read(libraryProvider.notifier).retryRefresh,
            ),
          if (state?.error != null)
            Material(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                textColor: Theme.of(context).colorScheme.onErrorContainer,
                title: Text(AppFormatters.libraryError(context, state!.error!)),
                trailing: CloseButton(
                  onPressed: ref.read(libraryProvider.notifier).dismissError,
                ),
              ),
            ),
        ],
        body: AppAnimatedSwitcher(
          child: asyncState.when(
            loading: () => const Center(
              key: ValueKey('library-loading'),
              child: CircularProgressIndicator(),
            ),
            error: (e, _) => PageHint(
              key: const ValueKey('library-error'),
              icon: Icons.error_outline,
              message: context.l10n.loadLibraryFailed(e),
              action: TextButton(
                onPressed: () => ref.invalidate(libraryProvider),
                child: Text(context.l10n.commonRetry),
              ),
            ),
            data: (state) => _Body(
              key: const ValueKey('library-content'),
              state: state,
              mutationsDisabled: mutationsDisabled,
            ),
          ),
        ),
      ),
    );
  }
}

// 普通模式 AppBar：固定导入入口，不遮挡书籍列表。
class _NormalAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _NormalAppBar({
    required this.hasBooks,
    required this.mutationsDisabled,
  });
  final bool hasBooks;
  final bool mutationsDisabled;
  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final importBooks = mutationsDisabled
            ? null
            : ref.read(libraryProvider.notifier).pickAndImport;
        return AppBar(
          toolbarHeight: 64,
          title: Row(
            children: [
              if (width >= 360) ...[
                Icon(
                  Icons.auto_stories_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 27,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(context.l10n.libraryTitle),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: context.l10n.commonSearch,
              icon: const Icon(Icons.search),
              onPressed: () =>
                  _openAndRefresh(context, ref, const SearchPage()),
            ),
            IconButton(
              tooltip: context.l10n.bookmarksTitle,
              icon: const Icon(Icons.bookmark_outline),
              onPressed: () =>
                  _openAndRefresh(context, ref, const AllBookmarksPage()),
            ),
            IconButton(
              tooltip: context.l10n.commonSettings,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.of(
                context,
              ).push(appRoute((_) => const SettingsPage())),
            ),
            if (hasBooks)
              Padding(
                padding: const EdgeInsets.only(left: 4, right: 12),
                child: width >= 600
                    ? FilledButton.icon(
                        onPressed: importBooks,
                        icon: const Icon(Icons.add),
                        label: Text(context.l10n.importBooks),
                      )
                    : IconButton.filled(
                        tooltip: context.l10n.importBooks,
                        onPressed: importBooks,
                        icon: Icon(
                          Icons.add,
                          color: mutationsDisabled
                              ? null
                              : Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
              ),
          ],
        );
      },
    );
  }
}

// 多选模式 AppBar：取消 / 已选数量 / 全选 / 删除
class _SelectionAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final int selectedCount;
  final bool selectionLocked;
  final bool mutationsDisabled;

  const _SelectionAppBar({
    required this.selectedCount,
    required this.selectionLocked,
    required this.mutationsDisabled,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(libraryProvider.notifier);
    return AppBar(
      leading: IconButton(
        tooltip: context.l10n.exitSelection,
        icon: const Icon(Icons.close),
        onPressed: selectionLocked ? null : notifier.exitSelection,
      ),
      title: Text(context.l10n.selectedBooks(selectedCount)),
      actions: [
        IconButton(
          tooltip: context.l10n.selectAll,
          icon: const Icon(Icons.select_all),
          onPressed: selectionLocked ? null : notifier.selectAll,
        ),
        IconButton(
          tooltip: context.l10n.commonDelete,
          icon: const Icon(Icons.delete_outline),
          onPressed: selectedCount == 0 || mutationsDisabled
              ? null
              : () => _confirmAndDelete(context, ref, selectedCount),
        ),
      ],
    );
  }

  Future<void> _confirmAndDelete(
    BuildContext context,
    WidgetRef ref,
    int count,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.l10n.batchDelete),
        content: Text(context.l10n.confirmBatchDelete(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(libraryProvider.notifier).deleteSelected();
    }
  }
}

// 通过搜索与书签进入阅读后，返回书架时也要同步最新进度。
Future<void> _openAndRefresh(
  BuildContext context,
  WidgetRef ref,
  Widget page,
) async {
  await Navigator.of(context).push(appRoute((_) => page));
  if (context.mounted && ref.read(libraryProvider).valueOrNull?.busy == false) {
    await ref.read(libraryProvider.notifier).refresh();
  }
}

class _Body extends ConsumerWidget {
  final LibraryState state;
  final bool mutationsDisabled;

  const _Body({
    super.key,
    required this.state,
    required this.mutationsDisabled,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final books = state.books;
    final covers =
        ref.watch(coverPreferencesProvider).valueOrNull ??
        const CoverPreferences();
    if (books.isEmpty) {
      return PageHint(
        illustration: EmptyShelfArt(style: covers.defaultStyle),
        title: context.l10n.emptyLibraryTitle,
        message: context.l10n.emptyLibraryHint,
        action: FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: mutationsDisabled
              ? null
              : ref.read(libraryProvider.notifier).pickAndImport,
          icon: const Icon(Icons.add),
          label: Text(context.l10n.importFirstBook),
        ),
      );
    }

    // DAO 按上次阅读或导入时间降序排列，新导入的未读书可能在续读书之前。
    final recent = books.indexWhere((b) => b.lastReadAt != null);
    final remaining = books.length - (recent >= 0 ? 1 : 0);
    final theme = Theme.of(context);
    Widget tile(Book book, {bool featured = false}) => _BookTile(
      book: book,
      featured: featured,
      coverStyle: covers.forBook(book.id),
      progress: state.progressByBookId[book.id]?.fraction ?? 0,
      selectionMode: state.selectionMode,
      selected: state.selectedIds.contains(book.id),
      selectionLocked:
          state.busy && state.batch?.kind == LibraryBatchKind.deleting,
      mutationsDisabled: mutationsDisabled,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 2 : 1;
        final inset = columns == 2 ? AppSpacing.lg : AppSpacing.md;
        return ListView.builder(
          padding: EdgeInsets.fromLTRB(inset, 8, inset, 16),
          itemCount: 1 + (remaining / columns).ceil(),
          itemBuilder: (context, row) {
            if (row == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (recent >= 0) ...[
                    tile(books[recent], featured: true),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (remaining > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              recent < 0
                                  ? context.l10n.allBooks
                                  : context.l10n.otherBooks,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$remaining',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            }
            Widget cell(int index) {
              if (index >= remaining) return const SizedBox.shrink();
              return tile(
                books[recent >= 0 && index >= recent ? index + 1 : index],
              );
            }

            final first = (row - 1) * columns;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cell(first)),
                  if (columns == 2) ...[
                    const SizedBox(width: 12),
                    Expanded(child: cell(first + 1)),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _BookTile extends ConsumerWidget {
  final Book book;
  final double progress;
  final bool featured;
  final CoverStyle coverStyle;
  final bool selectionMode;
  final bool selected;
  final bool selectionLocked;
  final bool mutationsDisabled;

  const _BookTile({
    required this.book,
    required this.progress,
    required this.featured,
    required this.coverStyle,
    required this.selectionMode,
    required this.selected,
    required this.selectionLocked,
    required this.mutationsDisabled,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(libraryProvider.notifier);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final banner = featured && !selectionMode;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: banner
              ? BorderSide.none
              : BorderSide(
                  color: selected ? colors.primary : colors.outlineVariant,
                ),
        ),
        child: Stack(
          children: [
            if (banner)
              Positioned.fill(
                child: ReadingBannerArt(style: coverStyle, title: book.title),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: selectionLocked
                    ? null
                    : () {
                        if (selectionMode) {
                          notifier.toggleSelect(book.id);
                        } else {
                          _openAndRefresh(
                            context,
                            ref,
                            ReaderPage(bookId: book.id),
                          );
                        }
                      },
                onLongPress: mutationsDisabled || selectionMode
                    ? null
                    : () => notifier.enterSelection(book.id),
                child: Padding(
                  padding: banner
                      ? const EdgeInsets.fromLTRB(20, 20, 0, 20)
                      : const EdgeInsets.fromLTRB(14, 14, 0, 14),
                  child: Row(
                    children: [
                      if (!banner) ...[
                        BookCover(title: book.title, style: coverStyle),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        flex: 7,
                        child: _BookInfo(
                          book: book,
                          progress: progress,
                          banner: banner,
                        ),
                      ),
                      if (banner) const Spacer(flex: 3),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              right: 2,
              child: selectionMode
                  ? Checkbox(
                      value: selected,
                      onChanged: selectionLocked
                          ? null
                          : (_) => notifier.toggleSelect(book.id),
                    )
                  : PopupMenuButton<String>(
                      tooltip: context.l10n.commonDetails,
                      enabled: !mutationsDisabled,
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        color: banner ? Colors.white : colors.onSurfaceVariant,
                      ),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'cover',
                          child: Text(context.l10n.changeCover),
                        ),
                        PopupMenuItem(
                          value: 'select',
                          child: Text(context.l10n.selectBooks),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            context.l10n.commonDelete,
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      ],
                      onSelected: (value) async {
                        if (value == 'cover') {
                          await showBookCoverChooser(context, book);
                        } else if (value == 'select') {
                          notifier.enterSelection(book.id);
                        } else if (await _confirmDelete(context, book.title) &&
                            context.mounted) {
                          await notifier.deleteBook(book);
                        }
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, String title) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.l10n.deleteBook),
        content: Text(context.l10n.confirmDeleteBook(title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.commonDelete),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

class _BookInfo extends StatelessWidget {
  final Book book;
  final double progress;
  final bool banner;
  const _BookInfo({
    required this.book,
    required this.progress,
    required this.banner,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = banner ? const Color(0xffd3def1) : colors.onSurfaceVariant;
    final accent = banner ? const Color(0xffffe0a2) : colors.primary;
    final lastRead = book.lastReadAt;
    final author = book.author?.trim();
    final metadata = [
      if (author != null && author.isNotEmpty) author,
      if (lastRead != null)
        AppFormatters.relativeTime(context, lastRead)
      else
        context.l10n.unread,
      AppFormatters.characterCount(context, book.totalChars),
    ].join('  ·  ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (banner) ...[
          Row(
            children: [
              Icon(Icons.auto_stories_outlined, color: accent, size: 17),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  context.l10n.continueReading,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded, color: accent, size: 16),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Text(
          book.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style:
              (banner
                      ? theme.textTheme.headlineSmall
                      : theme.textTheme.titleMedium)
                  ?.copyWith(
                    color: banner ? Colors.white : colors.onSurface,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
        ),
        const SizedBox(height: 5),
        Text(
          metadata,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: muted,
            height: 1.45,
          ),
        ),
        if (lastRead != null || progress > 0) ...[
          SizedBox(height: banner ? 14 : 8),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  minHeight: 4,
                  value: progress,
                  borderRadius: BorderRadius.circular(4),
                  color: accent,
                  backgroundColor: banner
                      ? Colors.white24
                      : colors.surfaceContainerHigh,
                  stopIndicatorRadius: 0,
                  trackGap: 0,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                AppFormatters.readingProgress(context, progress),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
