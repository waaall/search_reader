import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/book.dart';
import '../../shared/l10n/app_l10n.dart';
import '../library/widgets/book_art.dart';
import 'cover_preferences.dart';

Future<void> showBookCoverChooser(BuildContext context, Book book) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            CoverChooser(book: book),
          ],
        ),
      ),
    ),
  );
}

class CoverChooser extends ConsumerWidget {
  const CoverChooser({super.key, this.book});
  final Book? book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;
    final preferences = ref.watch(coverPreferencesProvider);
    if (preferences.hasError) {
      return TextButton.icon(
        onPressed: () => ref.invalidate(coverPreferencesProvider),
        icon: const Icon(Icons.refresh),
        label: Text(l10n.commonRetry),
      );
    }
    final saved = preferences.valueOrNull;
    final id = book?.id;
    final selection = id == null ? saved?.defaultStyle : saved?.forBook(id);

    Future<void> change(CoverStyle? style) async {
      final notifier = ref.read(coverPreferencesProvider.notifier);
      try {
        if (id == null) {
          await notifier.setDefault(style!);
        } else {
          await notifier.setBook(id, style);
          if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop();
          }
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.settingSaveFailed)));
        }
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final width = (box.maxWidth / 3 - 28).clamp(
              32.0,
              book == null ? 66.0 : 86.0,
            );
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final style in CoverStyle.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Semantics(
                        button: true,
                        selected: style == selection,
                        child: InkWell(
                          key: ValueKey('cover-${style.name}'),
                          onTap: saved == null ? null : () => change(style),
                          borderRadius: BorderRadius.circular(12),
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: double.infinity,
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: selection == style
                                      ? colors.primaryContainer
                                      : colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    width: 1.6,
                                    color: selection == style
                                        ? colors.primary
                                        : Colors.transparent,
                                  ),
                                ),
                                child: BookCover(
                                  title: book?.title ?? l10n.coverSampleTitle,
                                  style: style,
                                  width: width,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                switch (style) {
                                  CoverStyle.landscape => l10n.coverLandscape,
                                  CoverStyle.modern => l10n.coverModern,
                                  CoverStyle.hardback => l10n.coverHardback,
                                },
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: selection == style
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                  fontWeight: selection == style
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (id != null) ...[
          const SizedBox(height: 16),
          TextButton.icon(
            icon: Icon(
              saved?.overrides.containsKey(id) == true
                  ? Icons.restore_rounded
                  : Icons.check_rounded,
            ),
            label: Text(l10n.useLibraryCover),
            onPressed: saved == null ? null : () => change(null),
          ),
        ],
      ],
    );
  }
}
