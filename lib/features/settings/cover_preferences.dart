import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/daos.dart';

enum CoverStyle { landscape, modern, hardback }

class CoverPreferences {
  final CoverStyle defaultStyle;
  final Map<int, CoverStyle> overrides;

  const CoverPreferences({
    this.defaultStyle = CoverStyle.landscape,
    this.overrides = const {},
  });

  CoverStyle forBook(int bookId) => overrides[bookId] ?? defaultStyle;
}

class CoverPreferencesNotifier extends AsyncNotifier<CoverPreferences> {
  final _dao = SettingsDao();

  @override
  Future<CoverPreferences> build() async {
    final stored = await _dao.coverStyles();
    final styles = CoverStyle.values.asNameMap();
    return CoverPreferences(
      defaultStyle: styles[stored['default']] ?? CoverStyle.landscape,
      overrides: {
        for (final entry in stored.entries)
          if (int.tryParse(entry.key) case final int id)
            if (styles[entry.value] case final CoverStyle style) id: style,
      },
    );
  }

  Future<void> setDefault(CoverStyle style) async {
    await _dao.setCoverStyle(null, style.name);
    state = AsyncData(
      CoverPreferences(
        defaultStyle: style,
        overrides: state.requireValue.overrides,
      ),
    );
  }

  Future<void> setBook(int id, CoverStyle? style) async {
    await _dao.setCoverStyle(id, style?.name);
    final current = state.requireValue;
    final overrides = {...current.overrides};
    if (style == null) {
      overrides.remove(id);
    } else {
      overrides[id] = style;
    }
    state = AsyncData(
      CoverPreferences(
        defaultStyle: current.defaultStyle,
        overrides: overrides,
      ),
    );
  }
}

final coverPreferencesProvider =
    AsyncNotifierProvider<CoverPreferencesNotifier, CoverPreferences>(
      CoverPreferencesNotifier.new,
    );
