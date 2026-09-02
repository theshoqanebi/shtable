import 'package:flutter_test/flutter_test.dart';
import 'package:shtable/shtable.dart';

void main() {
  group('SHTableController pagination', () {
    test('starts on page 1 with one page', () {
      final c = SHTableController();
      expect(c.currentPage, 1);
      expect(c.totalPages, 1);
    });

    test('setTotalPages clamps current page into range', () {
      final c = SHTableController();
      c.setTotalPages(5);
      c.goToPage(5);
      expect(c.currentPage, 5);
      c.setTotalPages(3); // page 5 no longer exists
      expect(c.totalPages, 3);
      expect(c.currentPage, 3);
    });

    test('goToPage ignores out-of-range and no-op values', () {
      final c = SHTableController();
      c.setTotalPages(3);
      var notifications = 0;
      c.addListener(() => notifications++);

      c.goToPage(0); // too low
      c.goToPage(4); // too high
      c.goToPage(1); // same as current
      expect(c.currentPage, 1);
      expect(notifications, 0);

      c.goToPage(2);
      expect(c.currentPage, 2);
      expect(notifications, 1);
    });

    test('next/previous respect bounds', () {
      final c = SHTableController();
      c.setTotalPages(2);
      c.previousPage();
      expect(c.currentPage, 1);
      c.nextPage();
      expect(c.currentPage, 2);
      c.nextPage();
      expect(c.currentPage, 2);
    });

    test('hasPreviousPage/hasNextPage track the current page', () {
      final c = SHTableController();
      c.setTotalPages(3);
      expect(c.hasPreviousPage, isFalse);
      expect(c.hasNextPage, isTrue);

      c.goToPage(2);
      expect(c.hasPreviousPage, isTrue);
      expect(c.hasNextPage, isTrue);

      c.goToPage(3);
      expect(c.hasPreviousPage, isTrue);
      expect(c.hasNextPage, isFalse);
    });
  });

  group('SHTableController search', () {
    final rows = [
      {'name': 'Ali', 'city': 'Mecca'},
      {'name': 'Sara', 'city': 'Riyadh'},
      {'name': 'Salim', 'city': 'Mecca'},
    ];

    test('applySearch filters case-insensitively', () {
      final c = SHTableController();
      c.searchFor('sa', 'name');
      final result = c.applySearch(rows);
      expect(result.length, 2);
      expect(result.map((r) => r['name']), containsAll(['Sara', 'Salim']));
    });

    test('search resets page and selection', () {
      final c = SHTableController();
      c.setTotalPages(3);
      c.goToPage(3);
      c.selectAll(3);
      c.searchFor('Ali', 'name');
      expect(c.currentPage, 1);
      expect(c.hasSelection, isFalse);
      expect(c.hasSearch, isTrue);
    });

    test('clearSearch removes the filter', () {
      final c = SHTableController();
      c.searchFor('Ali', 'name');
      c.clearSearch();
      expect(c.hasSearch, isFalse);
      expect(c.applySearch(rows).length, rows.length);
    });

    test('empty search returns all rows', () {
      final c = SHTableController();
      expect(c.applySearch(rows).length, rows.length);
    });
  });

  group('SHTableController sort', () {
    final rows = [
      {'name': 'Sara', 'price': '200'},
      {'name': 'ali', 'price': '1000'},
      {'name': 'Badr', 'price': '30'},
    ];

    test('starts unsorted and applySort passes rows through', () {
      final c = SHTableController();
      expect(c.hasSort, isFalse);
      expect(c.applySort(rows), same(rows));
    });

    test('sorts text case-insensitively, ascending then reversed', () {
      final c = SHTableController();
      c.sortBy('name');
      expect(c.hasSort, isTrue);
      expect(c.sortColumnId, 'name');
      expect(c.sortAscending, isTrue);
      expect(
        c.applySort(rows).map((r) => r['name']),
        ['ali', 'Badr', 'Sara'],
      );

      c.sortBy('name'); // same column again -> reverse
      expect(c.sortAscending, isFalse);
      expect(
        c.applySort(rows).map((r) => r['name']),
        ['Sara', 'Badr', 'ali'],
      );
    });

    test('sorts numeric values numerically, not lexicographically', () {
      final c = SHTableController();
      c.sortBy('price');
      expect(
        c.applySort(rows).map((r) => r['price']),
        ['30', '200', '1000'], // lexicographic would give 1000, 200, 30
      );
    });

    test('explicit ascending wins over the toggle', () {
      final c = SHTableController();
      c.sortBy('name', ascending: false);
      expect(c.sortAscending, isFalse);
      c.sortBy('name', ascending: false); // same column, still forced
      expect(c.sortAscending, isFalse);
    });

    test('sortBy resets page and clears selection; clearSort unsorts', () {
      final c = SHTableController();
      c.setTotalPages(3);
      c.goToPage(2);
      c.selectAll(3);

      c.sortBy('name');
      expect(c.currentPage, 1);
      expect(c.hasSelection, isFalse);

      c.clearSort();
      expect(c.hasSort, isFalse);
      expect(c.applySort(rows), same(rows));
    });

    test('switching to another column starts ascending again', () {
      final c = SHTableController();
      c.sortBy('name');
      c.sortBy('name'); // now descending
      expect(c.sortAscending, isFalse);
      c.sortBy('price'); // new column -> ascending
      expect(c.sortAscending, isTrue);
    });
  });

  group('SHTableController selection', () {
    test('select, deselect and toggle', () {
      final c = SHTableController();
      c.selectItem(2);
      expect(c.isSelected(2), isTrue);
      expect(c.selectedCount, 1);

      c.selectItem(2); // no duplicate
      expect(c.selectedCount, 1);

      c.toggleItem(2); // now off
      expect(c.isSelected(2), isFalse);

      c.toggleItem(5); // now on
      expect(c.selectedIndexes, [5]);
    });

    test('selectAll and clearSelection', () {
      final c = SHTableController();
      c.selectAll(4);
      expect(c.selectedCount, 4);
      expect(c.selectedIndexes, [0, 1, 2, 3]);
      c.clearSelection();
      expect(c.hasSelection, isFalse);
    });

    test('selectOnly replaces the previous selection', () {
      final c = SHTableController();
      var notifications = 0;
      c.addListener(() => notifications++);

      c.selectItem(1);
      c.selectItem(2);
      expect(c.selectedCount, 2);

      c.selectOnly(4);
      expect(c.selectedIndexes, [4]);
      expect(notifications, 3);

      c.selectOnly(4); // already the only selection: no notification
      expect(c.selectedIndexes, [4]);
      expect(notifications, 3);

      c.selectOnly(0);
      expect(c.selectedIndexes, [0]);
      expect(notifications, 4);
    });

    test('selectedIndexes is unmodifiable', () {
      final c = SHTableController();
      c.selectItem(0);
      expect(() => c.selectedIndexes.add(1), throwsUnsupportedError);
    });
  });
}
