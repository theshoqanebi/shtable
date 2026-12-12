import 'package:intl/intl.dart';

import '../models/sh_column.dart';

final NumberFormat _priceFormat = NumberFormat('#,##0', 'en_US');

/// The text shown for [raw] in column [col], after its price/count format.
String? formatCellValue(SHColumn col, String? raw) {
  if (raw == null) return null;
  if (col.priceFormat) {
    return _priceFormat.format(num.tryParse(raw) ?? 0);
  }
  if (col.countFormat) {
    final value = double.tryParse(raw) ?? 0;
    return value == value.truncateToDouble()
        ? value.toInt().toString() // 1.0 -> '1'
        : value.toString(); // 1.5 -> '1.5'
  }
  return raw;
}
