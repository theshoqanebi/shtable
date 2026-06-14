import 'package:flutter/material.dart';
import 'package:shtable/shtable.dart';

void main() => runApp(const ShTableExampleApp());

class ShTableExampleApp extends StatelessWidget {
  const ShTableExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SHTable Example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: const ProductsPage(),
    );
  }
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  // The controller owns pagination, search and selection state and can be
  // shared with the surrounding UI (search field, selection counter, etc.).
  final SHTableController _controller = SHTableController();
  final TextEditingController _search = TextEditingController();

  bool _dark = false;
  bool _rtl = false;

  // Column definitions. `weight` controls relative width; `priceFormat` and
  // `countFormat` control value rendering.
  static const List<SHColumn> _columns = [
    SHColumn(id: 'name', title: 'Product', weight: 3),
    SHColumn(id: 'category', title: 'Category', weight: 2),
    SHColumn(
      id: 'price',
      title: 'Price',
      weight: 2,
      isNumeric: true,
      priceFormat: true,
    ),
    SHColumn(
      id: 'stock',
      title: 'Stock',
      weight: 1,
      isNumeric: true,
      countFormat: true,
    ),
  ];

  // Sample data. Each row is a Map keyed by SHColumn.id.
  late final List<Map<String, String>> _rows = List.generate(
    47,
    (i) => {
      'name': 'Product ${i + 1}',
      'category': _categories[i % _categories.length],
      'price': '${(i + 1) * 1250}',
      'stock': '${(i * 3) % 40}.0',
    },
  );

  static const List<String> _categories = [
    'Electronics',
    'Home',
    'Toys',
    'Garden',
    'Books',
  ];

  @override
  void initState() {
    super.initState();
    // Rebuild the header counter whenever selection/page state changes.
    _controller.addListener(_onTableChanged);
  }

  void _onTableChanged() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_onTableChanged);
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  void _runSearch(String value) {
    value.isEmpty
        ? _controller.clearSearch()
        : _controller.searchFor(value, 'name');
  }

  @override
  Widget build(BuildContext context) {
    final theme = _dark ? SHTableTheme.dark : SHTableTheme.light;
    final selected = _controller.selectedCount;

    return Scaffold(
      backgroundColor: _dark ? const Color(0xFF121212) : Colors.white,
      appBar: AppBar(
        backgroundColor: theme.headingRowColor,
        foregroundColor: theme.headingTextColor,
        title: Text(
          selected > 0 ? '$selected selected' : 'SHTable Example',
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle direction',
            icon: const Icon(Icons.format_textdirection_l_to_r),
            onPressed: () => setState(() => _rtl = !_rtl),
          ),
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(_dark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => setState(() => _dark = !_dark),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _search,
              onChanged: _runSearch,
              decoration: InputDecoration(
                hintText: 'Search by product name…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          _controller.clearSearch();
                        },
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            // SHTable wraps itself in an Expanded by default, so it fills the
            // remaining space inside this Column.
            SHTable(
              controller: _controller,
              columns: _columns,
              rows: _rows,
              hasIndex: true,
              indexLabel: '#',
              pagination: true,
              maxPageItems: 10,
              direction: _rtl ? TextDirection.rtl : TextDirection.ltr,
              theme: theme,
              paginationLabels: _rtl
                  ? SHTablePaginationLabels.arabic
                  : const SHTablePaginationLabels(),
            ),
          ],
        ),
      ),
      floatingActionButton: selected == 0
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                final ids = _controller.selectedIndexes;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Acting on rows: $ids')),
                );
                _controller.clearSelection();
              },
              icon: const Icon(Icons.check),
              label: Text('Use $selected'),
            ),
    );
  }
}
