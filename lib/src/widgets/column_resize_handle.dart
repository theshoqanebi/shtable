import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// The draggable divider between two column headers.
///
/// Reports how far it has been dragged in total since the drag began, in
/// logical pixels towards the end of the line (so leftwards in RTL).
class ColumnResizeHandle extends StatefulWidget {
  /// Width of the area that reacts to the pointer.
  static const double hitWidth = 16;

  final Color color;
  final VoidCallback onStart;
  final ValueChanged<double> onUpdate;
  final VoidCallback onEnd;

  const ColumnResizeHandle({
    super.key,
    required this.color,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  @override
  State<ColumnResizeHandle> createState() => _ColumnResizeHandleState();
}

class _ColumnResizeHandleState extends State<ColumnResizeHandle> {
  double? _startX;
  bool _hovered = false;

  void _end() {
    if (_startX == null) return;
    setState(() => _startX = null);
    widget.onEnd();
  }

  @override
  void dispose() {
    // The header can scroll away or be rebuilt in the middle of a drag.
    if (_startX != null) widget.onEnd();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = _hovered || _startX != null;
    final sign = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Keeps the divider under the pointer from the very first pixel.
        dragStartBehavior: DragStartBehavior.down,
        // Claims taps, so a click on the divider does not sort the column.
        onTap: () {},
        onHorizontalDragStart: (details) {
          setState(() => _startX = details.globalPosition.dx);
          widget.onStart();
        },
        onHorizontalDragUpdate: (details) {
          final start = _startX;
          if (start == null) return;
          widget.onUpdate((details.globalPosition.dx - start) * sign);
        },
        onHorizontalDragEnd: (_) => _end(),
        onHorizontalDragCancel: _end,
        child: Center(
          child: FractionallySizedBox(
            heightFactor: active ? 1 : 0.5,
            child: Container(
              width: active ? 2 : 1,
              color: widget.color.withValues(alpha: active ? 0.9 : 0.35),
            ),
          ),
        ),
      ),
    );
  }
}
