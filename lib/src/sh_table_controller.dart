import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Holds and mutates the interactive state of an [SHTable]: the current page,
/// the active search query, the active sort, resized columns and the set of
/// selected row indexes.
///
/// The controller is a [ChangeNotifier]; create one, hand it to an [SHTable]
/// and listen to it (or read its getters) to drive UI outside the table such
/// as a search field, a selection counter or bulk-action buttons.
///
/// ```dart
/// final controller = SHTableController();
/// controller.searchFor('ali', 'name');
/// final ids = controller.selectedIndexes;
/// ```
///
/// Selection indexes are **global** across all (filtered) rows, not relative
/// to the visible page.
///
/// State mutations (e.g. [SHTable] recomputing [totalPages] from
/// `didUpdateWidget` when the row count crosses a page boundary) can happen
/// mid-frame. Notifying listeners synchronously in that case would call
/// `setState()` on widgets that already built this frame — triggering
/// "setState() or markNeedsBuild() called during build." — so
/// [notifyListeners] defers to the end of the current frame whenever it is
/// invoked during the build/layout/paint phase, and calls through
/// immediately otherwise (so ordinary tap-driven changes stay synchronous).
class SHTableController extends ChangeNotifier {
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    if (_duringBuildPhase) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) super.notifyListeners();
      });
    } else {
      super.notifyListeners();
    }
  }

  /// Whether we're currently inside Flutter's build/layout/paint pipeline.
  ///
  /// Guarded with a try/catch: outside a running app (e.g. plain `test()`
  /// unit tests with no Flutter binding initialized), [SchedulerBinding] is
  /// unavailable, which just means there is no build phase to defer around.
  bool get _duringBuildPhase {
    try {
      return SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks;
    } catch (_) {
      return false;
    }
  }

  // --- Pagination state ---
  int _currentPage = 1;
  int _totalPages = 1;

  /// The 1-based current page.
  int get currentPage => _currentPage;

  /// The total number of pages (>= 1).
  int get totalPages => _totalPages;

  /// Whether there is a page before [currentPage]. Useful for enabling a
  /// custom "previous" control.
  bool get hasPreviousPage => _currentPage > 1;

  /// Whether there is a page after [currentPage]. Useful for enabling a
  /// custom "next" control.
  bool get hasNextPage => _currentPage < _totalPages;

  // --- Search state ---
  String _searchValue = '';
  String _searchColId = '';

  /// The active, trimmed search value (empty when no search is applied).
  String get searchValue => _searchValue;

  /// The id of the column the search is applied to.
  String get searchColId => _searchColId;

  /// Whether a search filter is currently active.
  bool get hasSearch => _searchValue.isNotEmpty && _searchColId.isNotEmpty;

  // --- Sort state ---
  String _sortColumnId = '';
  bool _sortAscending = true;

  /// The id of the column the table is sorted by (empty when unsorted).
  String get sortColumnId => _sortColumnId;

  /// Whether the active sort is ascending. Meaningless while [hasSort] is
  /// `false`.
  bool get sortAscending => _sortAscending;

  /// Whether a sort is currently active.
  bool get hasSort => _sortColumnId.isNotEmpty;

  // --- Column size state ---
  final Map<String, double> _columnWeights = {};

  /// Weights that replace [SHColumn.weight], by column id (unmodifiable).
  ///
  /// Filled when the user resizes columns (see [SHTable.resizableColumns]).
  /// Save this map and pass it to [setColumnWeights] later to restore the
  /// user's layout.
  Map<String, double> get columnWeights => Map.unmodifiable(_columnWeights);

  /// Replaces the weights of the given columns, keyed by column id; other
  /// columns keep theirs. Weights must be greater than 0.
  void setColumnWeights(Map<String, double> weights) {
    assert(
      weights.values.every((w) => w > 0 && w.isFinite),
      'weights must be finite and greater than 0',
    );
    var changed = false;
    weights.forEach((id, weight) {
      if (_columnWeights[id] == weight) return;
      _columnWeights[id] = weight;
      changed = true;
    });
    if (changed) notifyListeners();
  }

  /// Returns every column to its original [SHColumn.weight].
  void resetColumnWeights() {
    if (_columnWeights.isEmpty) return;
    _columnWeights.clear();
    notifyListeners();
  }

  // --- Selection state ---
  final List<int> _selectedIndexes = [];

  /// The currently selected global row indexes (unmodifiable).
  List<int> get selectedIndexes => List.unmodifiable(_selectedIndexes);

  /// Whether at least one row is selected.
  bool get hasSelection => _selectedIndexes.isNotEmpty;

  /// Number of selected rows.
  int get selectedCount => _selectedIndexes.length;

  // --- Search actions ---

  /// Filters rows where [colId]'s value contains [value] (case-insensitive),
  /// resets to the first page and clears the current selection.
  void searchFor(String value, String colId) {
    _searchValue = value.trim();
    _searchColId = colId;
    _currentPage = 1; // reset to first page on new search
    clearSelection();
    notifyListeners();
  }

  /// Clears any active search and resets to the first page.
  void clearSearch() {
    if (!hasSearch && _currentPage == 1) return;
    _searchValue = '';
    _searchColId = '';
    _currentPage = 1;
    clearSelection();
    notifyListeners();
  }

  /// Applies the current search state to [allRows]. Called by [SHTable];
  /// returns [allRows] unchanged when no search is active.
  List<Map<String, String>> applySearch(List<Map<String, String>> allRows) {
    if (!hasSearch) return allRows;
    final needle = _searchValue.toLowerCase();
    return allRows
        .where((row) => (row[_searchColId] ?? '').toLowerCase().contains(needle))
        .toList();
  }

  // --- Sort actions ---

  /// Sorts the table by [colId], resets to the first page and clears the
  /// current selection (row indexes change meaning once rows reorder).
  ///
  /// When [ascending] is omitted: sorting a new column starts ascending, and
  /// sorting the column that is already active reverses the direction --
  /// tapping a sortable header therefore toggles between ascending and
  /// descending. Pass [ascending] explicitly to force a direction.
  void sortBy(String colId, {bool? ascending}) {
    final asc = ascending ?? (_sortColumnId == colId ? !_sortAscending : true);
    _sortColumnId = colId;
    _sortAscending = asc;
    _currentPage = 1;
    clearSelection();
    notifyListeners();
  }

  /// Removes any active sort, restoring the original row order.
  void clearSort() {
    if (!hasSort) return;
    _sortColumnId = '';
    _sortAscending = true;
    clearSelection();
    notifyListeners();
  }

  /// Applies the current sort state to [rows]. Called by [SHTable]; returns
  /// [rows] unchanged when no sort is active.
  ///
  /// Values that both parse as numbers are compared numerically; everything
  /// else is compared case-insensitively as text. Missing values sort as
  /// empty strings.
  List<Map<String, String>> applySort(List<Map<String, String>> rows) {
    if (!hasSort) return rows;
    final sorted = [...rows];
    sorted.sort((a, b) {
      final av = a[_sortColumnId] ?? '';
      final bv = b[_sortColumnId] ?? '';
      final an = num.tryParse(av);
      final bn = num.tryParse(bv);
      final cmp = (an != null && bn != null)
          ? an.compareTo(bn)
          : av.toLowerCase().compareTo(bv.toLowerCase());
      return _sortAscending ? cmp : -cmp;
    });
    return sorted;
  }

  // --- Pagination actions ---

  /// Navigates to [page] if it is within `[1, totalPages]`.
  void goToPage(int page) {
    if (page < 1 || page > _totalPages || page == _currentPage) return;
    _currentPage = page;
    notifyListeners();
  }

  /// Advances to the next page when possible.
  void nextPage() => goToPage(_currentPage + 1);

  /// Returns to the previous page when possible.
  void previousPage() => goToPage(_currentPage - 1);

  /// Sets the total page count, clamping [currentPage] into range.
  ///
  /// Called by [SHTable] when the (filtered) row count changes; you normally
  /// do not need to call this yourself.
  void setTotalPages(int total) {
    final clamped = total < 1 ? 1 : total;
    if (_totalPages == clamped) {
      if (_currentPage > clamped) {
        _currentPage = clamped;
        notifyListeners();
      }
      return;
    }
    _totalPages = clamped;
    if (_currentPage > clamped) _currentPage = clamped;
    notifyListeners();
  }

  // --- Selection actions ---

  /// Selects the row at the global [index].
  void selectItem(int index) {
    if (!_selectedIndexes.contains(index)) {
      _selectedIndexes.add(index);
      notifyListeners();
    }
  }

  /// Selects the row at the global [index] and deselects every other row,
  /// so at most one row is selected afterwards. This is what `SHTable` uses
  /// when its `singleSelect` option is enabled.
  void selectOnly(int index) {
    if (_selectedIndexes.length == 1 && _selectedIndexes.first == index) {
      return;
    }
    _selectedIndexes
      ..clear()
      ..add(index);
    notifyListeners();
  }

  /// Deselects the row at the global [index].
  void deselectItem(int index) {
    if (_selectedIndexes.remove(index)) notifyListeners();
  }

  /// Toggles selection of the row at the global [index].
  void toggleItem(int index) {
    _selectedIndexes.contains(index) ? deselectItem(index) : selectItem(index);
  }

  /// Selects every row in `[0, rowCount)`.
  void selectAll(int rowCount) {
    _selectedIndexes
      ..clear()
      ..addAll(List.generate(rowCount, (i) => i));
    notifyListeners();
  }

  /// Clears the current selection.
  void clearSelection() {
    if (_selectedIndexes.isEmpty) return;
    _selectedIndexes.clear();
    notifyListeners();
  }

  /// Whether the row at the global [index] is selected.
  bool isSelected(int index) => _selectedIndexes.contains(index);
}
