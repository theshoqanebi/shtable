/// Sample data and cell builders for the example.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shtable/shtable.dart';

/// Every string the example shows, in both of its languages.
class Strings {
  const Strings({
    required this.title,
    required this.searchHint,
    required this.singleSelect,
    required this.zebra,
    required this.tappable,
    required this.product,
    required this.category,
    required this.price,
    required this.stock,
    required this.level,
    required this.inStock,
    required this.low,
    required this.out,
    required this.names,
    required this.categories,
    required this.selected,
    required this.use,
  });

  final String title;
  final String searchHint;
  final String singleSelect;
  final String zebra;
  final String tappable;
  final String product;
  final String category;
  final String price;
  final String stock;
  final String level;
  final String inStock;
  final String low;
  final String out;
  final List<String> names;
  final List<String> categories;
  final String Function(int count) selected;
  final String Function(int count) use;

  static final english = Strings(
    title: 'SHTable Example',
    searchHint: 'Search by product name…',
    singleSelect: 'Single select',
    zebra: 'Zebra rows',
    tappable: 'Tappable rows',
    product: 'Product',
    category: 'Category',
    price: 'Price',
    stock: 'Stock',
    level: 'Level',
    inStock: 'In stock',
    low: 'Low',
    out: 'Out',
    names: const [
      'Oak table',
      'Walnut chair',
      'Pine shelf',
      'Desk lamp',
      'Wool rug',
      'Wall clock',
      'Bookcase',
      'Sofa bed',
    ],
    categories: const ['Furniture', 'Lighting', 'Decor'],
    selected: (count) => '$count selected',
    use: (count) => 'Use $count',
  );

  static final arabic = Strings(
    title: 'مثال SHTable',
    searchHint: 'ابحث باسم المنتج…',
    singleSelect: 'تحديد واحد',
    zebra: 'صفوف متناوبة',
    tappable: 'صفوف قابلة للنقر',
    product: 'المنتج',
    category: 'التصنيف',
    price: 'السعر',
    stock: 'المخزون',
    level: 'المستوى',
    inStock: 'متوفر',
    low: 'قليل',
    out: 'نافد',
    names: const [
      'طاولة بلوط',
      'كرسي جوز',
      'رف صنوبر',
      'مصباح مكتب',
      'سجادة صوف',
      'ساعة حائط',
      'مكتبة كتب',
      'أريكة سرير',
    ],
    categories: const ['أثاث', 'إنارة', 'ديكور'],
    selected: (count) => 'المحدد: $count',
    use: (count) => 'استخدام $count',
  );
}

/// Column definitions. `weight` controls relative width; `priceFormat` and
/// `countFormat` control value rendering; `cellBuilder` replaces the text
/// with a widget.
List<SHColumn> buildColumns(Strings text) => [
      SHColumn(id: 'name', title: text.product, weight: 3, sortable: true),
      SHColumn(id: 'category', title: text.category, weight: 2),
      SHColumn(
        id: 'price',
        title: text.price,
        weight: 2,
        isNumeric: true,
        priceFormat: true,
        sortable: true,
      ),
      SHColumn(
        id: 'stock',
        title: text.stock,
        weight: 1.5,
        isNumeric: true,
        countFormat: true,
        sortable: true,
      ),
      SHColumn(
        id: 'level',
        title: text.level,
        weight: 2,
        cellBuilder: (value, row) => LevelPill(value, text),
      ),
    ];

/// Row data: each map is keyed by [SHColumn.id]. A key with no column, such
/// as `status`, is not shown but is available to the row callbacks.
List<Map<String, String>> buildRows(Strings text) => List.generate(47, (i) {
      final stock = (i * 7) % 23;
      return {
        'name': '${text.names[i % text.names.length]} ${i + 1}',
        'category': text.categories[i % text.categories.length],
        'price': '${(i % 9 + 1) * 12500}',
        'stock': '$stock.0',
        'level': stock == 0 ? 'out' : (stock < 8 ? 'low' : 'ok'),
        'status': i % 6 == 4 ? 'discontinued' : 'active',
      };
    });

bool isDiscontinued(Map<String, String> row) => row['status'] == 'discontinued';

/// Drawn beside each row's checkbox.
Widget statusMarker(Map<String, String> row) => isDiscontinued(row)
    ? const Icon(Icons.pause_circle_outline, size: 12, color: Colors.grey)
    : const Icon(Icons.circle, size: 8, color: Color(0xFF2E7D32));

/// A custom cell: the stock level as a tinted label.
class LevelPill extends StatelessWidget {
  const LevelPill(this.level, this.text, {super.key});

  final String level;
  final Strings text;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (level) {
      'ok' => (text.inStock, const Color(0xFF2E7D32)),
      'low' => (text.low, const Color(0xFFB26A00)),
      _ => (text.out, const Color(0xFFC62828)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12),
      ),
    );
  }
}
