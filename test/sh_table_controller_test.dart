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

    test('selectedIndexes is unmodifiable', () {
      final c = SHTableController();
      c.selectItem(0);
      expect(() => c.selectedIndexes.add(1), throwsUnsupportedError);
    });
  });
}
