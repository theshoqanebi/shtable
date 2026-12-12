import 'package:material_ui/material_ui.dart';
import 'package:shtable/shtable.dart';

import 'products.dart';

void main() => runApp(const ShTableExampleApp());

class ShTableExampleApp extends StatefulWidget {
  const ShTableExampleApp({super.key});

  @override
  State<ShTableExampleApp> createState() => _ShTableExampleAppState();
}

class _ShTableExampleAppState extends State<ShTableExampleApp> {
  bool _dark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SHTable Example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF003763),
        brightness: _dark ? Brightness.dark : Brightness.light,
        // Bundled, so Arabic text never depends on a font on the machine.
        fontFamilyFallback: const ['NotoSansArabic'],
      ),
      home: ProductsPage(
        dark: _dark,
        onToggleDark: () => setState(() => _dark = !_dark),
      ),
    );
  }
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({
    super.key,
    required this.dark,
    required this.onToggleDark,
  });

  final bool dark;
  final VoidCallback onToggleDark;

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  // The controller owns pagination, search, sort and selection state, so the
  // widgets around the table can read and drive it.
  final SHTableController _controller = SHTableController();
  final TextEditingController _search = TextEditingController();

  bool _arabic = false;
  bool _singleSelect = false;
  bool _zebra = true;
  bool _tappable = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Rebuild the title counter and the action button.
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

  Strings get _text => _arabic ? Strings.arabic : Strings.english;

  void _runSearch(String value) {
    value.isEmpty
        ? _controller.clearSearch()
        : _controller.searchFor(value, 'name');
  }

  void _clearSearch() {
    _search.clear();
    _controller.clearSearch();
  }

  Future<void> _reload() async {
    _controller.clearSelection();
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _loading = false);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Selection indexes point into the searched *and* sorted rows, so apply
  /// both before looking a row up.
  void _useSelection(List<Map<String, String>> rows) {
    final visible = _controller.applySort(_controller.applySearch(rows));
    final names = [
      for (final i in _controller.selectedIndexes)
        if (i < visible.length) visible[i]['name'],
    ];
    _showMessage(names.join(', '));
    _controller.clearSelection();
  }

  SHTableTheme get _tableTheme {
    final base = widget.dark ? SHTableTheme.dark : SHTableTheme.light;
    final themed = base.copyWith(
      selectedRowColor:
          widget.dark ? const Color(0xFF14507F) : const Color(0xFFD6E8FA),
      selectedTextColor: widget.dark ? Colors.white : Colors.black,
    );
    if (!_zebra) return themed;
    return themed.copyWith(
      rowColors: widget.dark
          ? const [Color(0xFF2A2A2A), Color(0xFF323232)]
          : const [Colors.white, Color(0xFFF5F7F9)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    final rows = buildRows(text);
    final theme = _tableTheme;
    final selected = _controller.selectedCount;

    return Directionality(
      textDirection: _arabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.headingRowColor,
          foregroundColor: theme.headingTextColor,
          title: Text(selected > 0 ? text.selected(selected) : text.title),
          actions: [
            IconButton(
              tooltip: 'Simulate loading',
              icon: const Icon(Icons.refresh),
              onPressed: _loading ? null : _reload,
            ),
            IconButton(
              tooltip: 'English / العربية',
              icon: const Icon(Icons.translate),
              onPressed: () {
                _clearSearch();
                _controller.clearSelection();
                setState(() => _arabic = !_arabic);
              },
            ),
            IconButton(
              tooltip: 'Light / dark',
              icon: Icon(widget.dark ? Icons.light_mode : Icons.dark_mode),
              onPressed: widget.onToggleDark,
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
                  isDense: true,
                  hintText: text.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: _clearSearch,
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChip(
                    label: Text(text.singleSelect),
                    selected: _singleSelect,
                    onSelected: (on) {
                      _controller.clearSelection();
                      setState(() => _singleSelect = on);
                    },
                  ),
                  FilterChip(
                    label: Text(text.zebra),
                    selected: _zebra,
                    onSelected: (on) => setState(() => _zebra = on),
                  ),
                  FilterChip(
                    label: Text(text.tappable),
                    selected: _tappable,
                    onSelected: (on) => setState(() => _tappable = on),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // SHTable wraps itself in an Expanded by default, so it fills
              // the remaining space inside this Column.
              SHTable(
                controller: _controller,
                columns: buildColumns(text),
                rows: rows,
                singleSelect: _singleSelect,
                pagination: true,
                maxPageItems: 6,
                isLoading: _loading,
                direction: _arabic ? TextDirection.rtl : TextDirection.ltr,
                theme: theme,
                paginationLabels: _arabic
                    ? SHTablePaginationLabels.arabic
                    : const SHTablePaginationLabels(),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: widget.dark ? Colors.white24 : Colors.black12,
                  ),
                  borderRadius: BorderRadius.circular(theme.borderRadius),
                ),
                // A marker beside the checkbox, and faded inactive rows.
                rowIndicatorBuilder: statusMarker,
                isRowMuted: isDiscontinued,
                onRowTap: _tappable
                    ? (index, row) => _showMessage(row['name'] ?? '')
                    : null,
              ),
            ],
          ),
        ),
        floatingActionButton: selected == 0
            ? null
            : FloatingActionButton.extended(
                onPressed: () => _useSelection(rows),
                icon: const Icon(Icons.check),
                label: Text(text.use(selected)),
              ),
      ),
    );
  }
}
