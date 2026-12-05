import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';
import 'motion.dart';

/// Small rounded label.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = AppColors.coral});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

/// Status pill with a dot, e.g. ● Available.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;

  static Color colorOf(String status) => switch (status) {
    'Available' => AppColors.success,
    'In Use' => const Color(0xFFF6C177),
    'Maintenance' => AppColors.muted,
    _ => AppColors.coral,
  };

  @override
  Widget build(BuildContext context) {
    final c = colorOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Heartbeat(
            active: status == 'In Use',
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            status,
            style: TextStyle(
              color: c,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Initials in a gradient bubble.
class Avatar extends StatelessWidget {
  const Avatar(this.text, {super.key, this.size = 36});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: AppColors.gradient,
        shape: BoxShape.circle,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.charcoal,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

/// Tinted square icon button (view / edit / assign / delete).
class SquareIconButton extends StatefulWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppColors.blush,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;

  @override
  State<SquareIconButton> createState() => _SquareIconButtonState();
}

class _SquareIconButtonState extends State<SquareIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 34,
            height: 34,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: _hover ? 0.32 : 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: AnimatedRotation(
              turns: _hover ? -0.04 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(widget.icon, size: 18, color: widget.color),
            ),
          ),
        ),
      ),
    );
  }
}

/// A table column: label and how much width it gets.
class Col {
  const Col(this.label, {this.flex = 2});
  final String label;
  final int flex;
}

/// A table row: its cells and an optional tint (e.g. conflicts).
class Row2 {
  const Row2(this.cells, {this.tint, this.key});
  final List<Widget> cells;
  final Color? tint;
  final Key? key;
}

/// Rounded table whose rows cascade in. [pageKey] changes when the page or
/// filter changes, so the rows animate again.
class BubbleTable extends StatelessWidget {
  const BubbleTable({
    super.key,
    required this.columns,
    required this.rows,
    this.pageKey,
    this.minWidth = 760,
    this.empty,
  });

  final List<Col> columns;
  final List<Row2> rows;
  final Object? pageKey;
  final double minWidth;
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final width = math.max(c.maxWidth, minWidth);
        final table = SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    for (final col in columns)
                      Expanded(
                        flex: col.flex,
                        child: Text(
                          col.label.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0.04, 0),
                      end: Offset.zero,
                    ).animate(a),
                    child: child,
                  ),
                ),
                child: rows.isEmpty
                    ? KeyedSubtree(
                        key: const ValueKey('empty'),
                        child: empty ?? const SizedBox(height: 80),
                      )
                    : Column(
                        key: ValueKey(pageKey),
                        children: [
                          for (final (i, r) in rows.indexed)
                            PopIn(
                              key: r.key,
                              delay: PopIn.stagger(i, stepMs: 40),
                              from: const Offset(0, 14),
                              child: _HoverRow(columns: columns, row: r),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        );
        return width > c.maxWidth
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: table,
              )
            : table;
      },
    );
  }
}

class _HoverRow extends StatefulWidget {
  const _HoverRow({required this.columns, required this.row});
  final List<Col> columns;
  final Row2 row;

  @override
  State<_HoverRow> createState() => _HoverRowState();
}

class _HoverRowState extends State<_HoverRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tint = widget.row.tint;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        transform: Matrix4.translationValues(_hover ? 4 : 0, 0, 0),
        decoration: BoxDecoration(
          color:
              tint ??
              (_hover
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.02)),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hover
                ? AppColors.coral.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            for (final (i, col) in widget.columns.indexed)
              Expanded(
                flex: col.flex,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: i < widget.row.cells.length
                      ? widget.row.cells[i]
                      : const SizedBox(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Showing 1 to 5 of 12 teachers"  ‹ 1 2 3 ›
class Pager extends StatelessWidget {
  const Pager({
    super.key,
    required this.page,
    required this.perPage,
    required this.total,
    required this.noun,
    required this.onPage,
  });

  final int page;
  final int perPage;
  final int total;
  final String noun;
  final ValueChanged<int> onPage;

  int get pages => math.max(1, (total / perPage).ceil());

  @override
  Widget build(BuildContext context) {
    final from = total == 0 ? 0 : page * perPage + 1;
    final to = math.min(total, (page + 1) * perPage);
    Widget btn(
      Widget child,
      VoidCallback? onTap, {
      bool active = false,
      Key? key,
    }) => Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Opacity(
        opacity: onTap == null && !active ? 0.4 : 1,
        child: HoverLift(
          radius: 12,
          onTap: onTap,
          child: AnimatedContainer(
            key: key,
            duration: const Duration(milliseconds: 260),
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: active ? AppColors.gradient : null,
              color: active ? null : AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DefaultTextStyle.merge(
              style: TextStyle(
                color: active ? AppColors.charcoal : AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Text(
            'Showing $from to $to of $total $noun',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            btn(
              const Icon(Icons.chevron_left_rounded, size: 20),
              page > 0 ? () => onPage(page - 1) : null,
            ),
            for (var p = 0; p < pages; p++)
              btn(
                Text('${p + 1}'),
                p == page ? null : () => onPage(p),
                active: p == page,
                key: Key('page_${p + 1}'),
              ),
            btn(
              const Icon(Icons.chevron_right_rounded, size: 20),
              page < pages - 1 ? () => onPage(page + 1) : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// A donut chart whose segments sweep in.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.segments,
    required this.center,
    this.size = 180,
  });

  final List<(double, Color)> segments;
  final Widget center;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _DonutPainter(segments, t),
          child: Center(child: child),
        ),
      ),
      child: center,
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.segments, this.t);
  final List<(double, Color)> segments;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.11;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    canvas.drawArc(
      arc,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: 0.06),
    );
    final total = segments.fold(0.0, (s, e) => s + e.$1);
    if (total <= 0) return;
    var start = -math.pi / 2;
    const gap = 0.06;
    for (final (value, color) in segments) {
      if (value <= 0) continue;
      final sweep = (value / total) * math.pi * 2 * t;
      canvas.drawArc(
        arc,
        start + gap / 2,
        math.max(0, sweep - gap),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.t != t || old.segments != segments;
}

/// Shakes its child sideways whenever [trigger] changes.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});
  final int trigger;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final dx = math.sin(_c.value * math.pi * 6) * 10 * (1 - _c.value);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// A check mark that draws itself inside a circle.
class DrawnCheck extends StatelessWidget {
  const DrawnCheck({super.key, this.size = 44, this.color = AppColors.success});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, t, _) => CustomPaint(
        size: Size.square(size),
        painter: _CheckPainter(t, color),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r * (0.6 + 0.4 * Curves.easeOutBack.transform(math.min(1, t * 1.6))),
      Paint()..color = color.withValues(alpha: 0.18),
    );
    final path = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.73, size.height * 0.36);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * t),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.09
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t;
}

/// Dropdown used in toolbars and filter bars (compact, with "All …").
class FilterBox<T> extends StatelessWidget {
  const FilterBox({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.width = 190,
    this.allLabel,
  });

  final String label;
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;
  final double width;
  final String? allLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T?>(
        key: ValueKey('filter_$label$value'),
        initialValue: value,
        isExpanded: true,
        borderRadius: BorderRadius.circular(18),
        decoration: InputDecoration(labelText: label, isDense: true),
        items: [
          DropdownMenuItem<T?>(value: null, child: Text(allLabel ?? 'All')),
          for (final (v, t) in items)
            DropdownMenuItem<T?>(
              value: v,
              child: Text(t, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}
