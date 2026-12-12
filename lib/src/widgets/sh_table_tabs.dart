import 'package:material_ui/material_ui.dart';

import '../sh_table_theme.dart';
import 'sh_table_tab.dart';

/// The pagination bar: previous/next controls and a sliding window of page
/// tabs that keeps the current page centered, with first/last shortcuts and
/// ellipses when the window does not reach the ends.
class SHTableTabs extends StatelessWidget {
  /// Total number of pages.
  final int pagesCount;

  /// The currently active (1-based) page.
  final int currentPage;

  /// Layout direction for the bar.
  final TextDirection direction;

  /// Theme providing colors, font and tab sizing.
  final SHTableTheme theme;

  /// Localized labels for the previous/next controls.
  final SHTablePaginationLabels labels;

  /// Number of page tabs visible in the sliding window.
  final int windowSize;

  /// Called when the previous control is tapped.
  final VoidCallback onBack;

  /// Called when the next control is tapped.
  final VoidCallback onNext;

  /// Called with the chosen page when a tab is tapped.
  final ValueChanged<int> onTab;

  const SHTableTabs({
    super.key,
    required this.pagesCount,
    required this.currentPage,
    required this.direction,
    required this.theme,
    required this.labels,
    required this.onBack,
    required this.onNext,
    required this.onTab,
    this.windowSize = 5,
  });

  int get _windowStart {
    final half = windowSize ~/ 2;
    var start = currentPage - half;
    if (start + windowSize - 1 > pagesCount) {
      start = pagesCount - windowSize + 1;
    }
    return start < 1 ? 1 : start;
  }

  int get _windowEnd {
    final end = _windowStart + windowSize - 1;
    return end > pagesCount ? pagesCount : end;
  }

  bool get _hasPrev => currentPage > 1;
  bool get _hasNext => currentPage < pagesCount;

  @override
  Widget build(BuildContext context) {
    final windowStart = _windowStart;
    final windowEnd = _windowEnd;

    return Directionality(
      textDirection: direction,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 8,
        children: [
          _navControl(label: labels.previous, enabled: _hasPrev, onTap: onBack),

          if (windowStart > 1) ...[
            _tab(1),
            if (windowStart > 2) _ellipsis(),
          ],

          ...List.generate(
            windowEnd - windowStart + 1,
            (i) => _tab(windowStart + i),
          ),

          if (windowEnd < pagesCount) ...[
            if (windowEnd < pagesCount - 1) _ellipsis(),
            _tab(pagesCount),
          ],

          _navControl(label: labels.next, enabled: _hasNext, onTap: onNext),
        ],
      ),
    );
  }

  Widget _tab(int page) => SHTableTab(
        page: page,
        selected: currentPage == page,
        theme: theme,
        onTap: () => onTab(page),
      );

  Widget _ellipsis() =>
      Text('...', style: TextStyle(color: theme.ellipsisColor));

  Widget _navControl({
    required String label,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: theme.fontFamily,
          color: enabled
              ? theme.paginationEnabledColor
              : theme.paginationDisabledColor,
          fontWeight: enabled ? FontWeight.w700 : FontWeight.normal,
        ),
      ),
    );
  }
}
