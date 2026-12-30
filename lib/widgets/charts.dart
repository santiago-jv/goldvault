import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../theme/gold_theme.dart';
import 'gv_motion.dart';

class TrendMonthData {
  final String ym;
  final int inc;
  final int exp;

  const TrendMonthData({required this.ym, required this.inc, required this.exp});
}

/// Assign each paid movement to exactly one cycle in a single pass.
List<TrendMonthData> buildCycleTrend(List<MovementModel> movements, String ym, int day) {
  final end = DateTime.parse('$ym-01');
  final keys = List.generate(
    6,
    (i) => DateTime.utc(end.year, end.month - 5 + i).toIso8601String().substring(0, 7),
  );
  final income = List.filled(6, 0);
  final expense = List.filled(6, 0);
  final first = cycleRangeForYm(keys.first, day).$1;
  final last = cycleRangeForYm(keys.last, day).$2;
  for (final m in movements) {
    if (!m.statusEnum.isPaid ||
        (m.typeEnum != MovementType.income && m.typeEnum != MovementType.expense) ||
        m.date.compareTo(first) < 0 ||
        m.date.compareTo(last) > 0) {
      continue;
    }
    final date = DateTime.tryParse(m.date);
    if (date == null) continue;
    final index =
        5 +
        (date.year - end.year) * 12 +
        date.month -
        end.month -
        (date.day < day.clamp(1, 28) ? 1 : 0);
    if (index < 0 || index > 5) continue;
    (m.typeEnum == MovementType.income ? income : expense)[index] += m.amount;
  }
  return List.generate(6, (i) => TrendMonthData(ym: keys[i], inc: income[i], exp: expense[i]));
}

/// Interactive 6-month trend bar chart with vertical gradient columns,
/// tap-to-inspect monthly readout, and RepaintBoundary isolation.
class TrendChartWidget extends StatefulWidget {
  final List<MovementModel> spaceMovements;
  final String currentYm;
  final int cycleStartDay;

  const TrendChartWidget({
    super.key,
    required this.spaceMovements,
    required this.currentYm,
    this.cycleStartDay = 1,
  });

  @override
  State<TrendChartWidget> createState() => _TrendChartWidgetState();
}

class _TrendChartWidgetState extends State<TrendChartWidget> {
  int? _selectedIdx;

  late List<TrendMonthData> _data = _computeData();

  @override
  void didUpdateWidget(TrendChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentYm != widget.currentYm ||
        oldWidget.cycleStartDay != widget.cycleStartDay ||
        oldWidget.spaceMovements != widget.spaceMovements) {
      _data = _computeData();
    }
  }

  List<TrendMonthData> _computeData() =>
      buildCycleTrend(widget.spaceMovements, widget.currentYm, widget.cycleStartDay);

  void _handleTap(TapUpDetails details, double width, int count) {
    const pad = 12.0;
    final usable = max(1.0, width - pad * 2);
    final rel = (details.localPosition.dx - pad).clamp(0.0, usable - 0.01);
    final idx = (rel / (usable / count)).floor().clamp(0, count - 1);
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIdx = _selectedIdx == idx ? null : idx;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final data = _data;
    final hasData = data.any((d) => d.inc > 0 || d.exp > 0);

    if (!hasData) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.auto_awesome_outlined, size: 24, color: c.mut),
              const SizedBox(height: 8),
              Text('Aún no hay historial suficiente.', style: GVTxt.xs(c)),
            ],
          ),
        ),
      );
    }

    final activeIdx = (_selectedIdx != null && _selectedIdx! < data.length) ? _selectedIdx : null;
    final selected = activeIdx != null ? data[activeIdx] : null;

    return Column(
      children: [
        AnimatedSwitcher(
          duration: reduceMotion ? Duration.zero : GVMotion.fast,
          child: selected != null
              ? Container(
                  key: ValueKey('sel-${selected.ym}'),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: c.card2,
                    borderRadius: BorderRadius.circular(GVRadius.pill),
                    border: Border.all(color: c.lineStrong),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        monthShortLabel(selected.ym),
                        style: GVTxt.xs(c, weight: FontWeight.w700, color: c.txt),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '+${formatCompact(selected.inc)}',
                        style: GVTxt.xs(c, weight: FontWeight.w700, color: c.green, tabular: true),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '−${formatCompact(selected.exp)}',
                        style: GVTxt.xs(c, weight: FontWeight.w700, color: c.red, tabular: true),
                      ),
                    ],
                  ),
                )
              : const SizedBox(key: ValueKey('sel-none'), height: 4),
        ),
        RepaintBoundary(
          child: Semantics(
            label: 'Gráfico de tendencia de ingresos y gastos de los últimos 6 ciclos',
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _handleTap(d, constraints.maxWidth, data.length),
                  child: SizedBox(
                    height: 158,
                    width: double.infinity,
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('trend-${widget.currentYm}'),
                      tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
                      duration: reduceMotion ? Duration.zero : GVMotion.chart,
                      curve: GVMotion.emphatic,
                      builder: (context, progress, _) {
                        return CustomPaint(
                          painter: _TrendBarPainter(
                            data: data,
                            colors: c,
                            progress: progress,
                            selectedIndex: activeIdx,
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legendDot(c.green, 'Ingresos', c),
            const SizedBox(width: 18),
            _legendDot(c.red, 'Gastos', c),
          ],
        ),
      ],
    );
  }

  Widget _legendDot(Color dotColor, String label, GVColors c) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: dotColor,
            borderRadius: BorderRadius.circular(GVRadius.xs / 2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: GVTxt.xs(c)),
      ],
    );
  }
}

class _TrendBarPainter extends CustomPainter {
  final List<TrendMonthData> data;
  final GVColors colors;
  final double progress;
  final int? selectedIndex;

  _TrendBarPainter({
    required this.data,
    required this.colors,
    required this.progress,
    required this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = data.fold<int>(1, (prev, d) => max(prev, max(d.inc, d.exp)));
    const pad = 12.0;
    final base = size.height - 24.0;
    const top = 16.0;
    final slot = (size.width - pad * 2) / data.length;

    final gridPaint = Paint()
      ..color = colors.line
      ..strokeWidth = 1.0;

    for (final f in [0.0, 0.5, 1.0]) {
      final yy = base - (base - top) * f;
      canvas.drawLine(Offset(pad, yy), Offset(size.width - pad, yy), gridPaint);
    }

    final maxTp = TextPainter(
      text: TextSpan(
        text: formatCompact(maxVal),
        style: GVTxt.xs2(
          colors,
          color: colors.mut,
          weight: FontWeight.w700,
          tabular: true,
        ).copyWith(fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    maxTp.paint(canvas, const Offset(pad, 0));

    for (var i = 0; i < data.length; i++) {
      final d = data[i];
      final x0 = pad + i * slot;
      final bw = (slot - 12) / 2;
      final localT = ((progress - i * 0.06) / 0.70).clamp(0.0, 1.0);
      final eased = Curves.easeOutBack.transform(localT).clamp(0.0, 1.04);
      final hi = (d.inc / maxVal) * (base - top) * eased;
      final he = (d.exp / maxVal) * (base - top) * eased;
      final isSelected = selectedIndex == i;
      final dimmed = selectedIndex != null && !isSelected;

      if (isSelected) {
        final halo = Paint()..color = colors.txt.withValues(alpha: colors.isDark ? 0.06 : 0.04);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x0 + 1, top - 4, slot - 2, base - top + 6),
            const Radius.circular(GVRadius.control - 2),
          ),
          halo,
        );
      }

      if (hi > 0.5) {
        final rect = Rect.fromLTWH(x0 + 4, base - hi, bw, hi);
        final alphaTop = dimmed ? 0.30 : 0.96;
        final alphaBot = dimmed ? 0.16 : 0.52;
        final incPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.green.withValues(alpha: alphaTop),
              colors.green.withValues(alpha: alphaBot),
            ],
          ).createShader(rect);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(GVSpacing.xxs + 1),
            topRight: const Radius.circular(GVSpacing.xxs + 1),
          ),
          incPaint,
        );
      }
      if (he > 0.5) {
        final rect = Rect.fromLTWH(x0 + 4 + bw + 4, base - he, bw, he);
        final alphaTop = dimmed ? 0.30 : 0.94;
        final alphaBot = dimmed ? 0.16 : 0.50;
        final expPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.red.withValues(alpha: alphaTop),
              colors.red.withValues(alpha: alphaBot),
            ],
          ).createShader(rect);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(GVSpacing.xxs + 1),
            topRight: const Radius.circular(GVSpacing.xxs + 1),
          ),
          expPaint,
        );
      }

      final monIdx = (int.tryParse(d.ym.substring(5)) ?? 1).clamp(1, 12) - 1;
      final monLbl = kMonthsEs[monIdx].substring(0, 3);
      final tp = TextPainter(
        text: TextSpan(
          text: monLbl,
          style: GVTxt.xs2(
            colors,
            color: isSelected ? colors.txt : colors.mut,
            weight: isSelected ? FontWeight.w800 : FontWeight.w700,
          ).copyWith(fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x0 + slot / 2 - tp.width / 2, size.height - 16));
    }
  }

  @override
  bool shouldRepaint(covariant _TrendBarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.data != data ||
      oldDelegate.colors != colors ||
      oldDelegate.selectedIndex != selectedIndex;
}

/// Interactive radial donut chart with representative Apple HIG semantic category colors,
/// rounded arc caps, subtle ambient bloom on active slice, and RepaintBoundary isolation.
class DonutChartWidget extends StatefulWidget {
  final Map<String, int> byCat;
  final int totalExpense;

  const DonutChartWidget({super.key, required this.byCat, required this.totalExpense});

  @override
  State<DonutChartWidget> createState() => _DonutChartWidgetState();
}

class _DonutChartWidgetState extends State<DonutChartWidget> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(DonutChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!mapEquals(oldWidget.byCat, widget.byCat)) _selectedIndex = null;
  }

  void _toggleIndex(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  void _handleRingTap(TapUpDetails details, List<MapEntry<String, int>> segs) {
    const center = Offset(68, 68);
    final dx = details.localPosition.dx - center.dx;
    final dy = details.localPosition.dy - center.dy;
    final dist = sqrt(dx * dx + dy * dy);
    if (dist < 30 || dist > 68) {
      if (_selectedIndex != null) setState(() => _selectedIndex = null);
      return;
    }
    var angle = atan2(dy, dx) + pi / 2;
    if (angle < 0) angle += 2 * pi;

    var cursor = 0.0;
    for (var i = 0; i < segs.length; i++) {
      final sweep = (segs[i].value / widget.totalExpense) * 2 * pi;
      if (angle >= cursor && angle <= cursor + sweep) {
        _toggleIndex(i);
        return;
      }
      cursor += sweep;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.byCat.isEmpty || widget.totalExpense <= 0) return const SizedBox.shrink();
    final c = GVColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final sorted = widget.byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(5).toList();
    final rest = sorted.skip(5).fold<int>(0, (a, e) => a + e.value);
    final segs = <MapEntry<String, int>>[...top, if (rest > 0) MapEntry('Otras', rest)];

    final activeIdx = (_selectedIndex != null && _selectedIndex! < segs.length)
        ? _selectedIndex
        : null;
    final activeSeg = activeIdx != null ? segs[activeIdx] : null;
    final activeColor = activeSeg != null ? categoryColor(activeSeg.key, c) : c.tertiary;

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 16),
      child: Row(
        children: [
          RepaintBoundary(
            child: Semantics(
              label:
                  'Gráfico de gastos por categoría. Total ${formatCompact(widget.totalExpense)}. Principal: ${segs.first.key}.',
              child: GestureDetector(
                onTapUp: (details) => _handleRingTap(details, segs),
                child: SizedBox(
                  width: 136,
                  height: 136,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
                    duration: reduceMotion ? Duration.zero : GVMotion.chart,
                    curve: GVMotion.emphatic,
                    builder: (context, progress, child) {
                      return TweenAnimationBuilder<double>(
                        key: ValueKey<int?>(activeIdx),
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 260),
                        curve: Curves.easeOutBack,
                        builder: (context, selectT, _) {
                          return CustomPaint(
                            painter: _DonutPainter(
                              segs: segs,
                              total: widget.totalExpense,
                              colors: c,
                              progress: progress,
                              selectedIndex: activeIdx,
                              selectT: selectT,
                            ),
                            child: child,
                          );
                        },
                      );
                    },
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.88, end: 1.0).animate(anim),
                              child: child,
                            ),
                          ),
                          child: Column(
                            key: ValueKey<String>(activeSeg?.key ?? 'total'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                activeSeg != null ? activeSeg.key.toUpperCase() : 'TOTAL',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GVTxt.xs2(c, letterSpacing: 0.8, color: activeColor),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatCompact(activeSeg?.value ?? widget.totalExpense),
                                style: GVTxt.h3(
                                  c,
                                  tabular: true,
                                ).copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              children: List.generate(segs.length, (i) {
                final seg = segs[i];
                final pct = ((seg.value / widget.totalExpense) * 100).round();
                final col = categoryColor(seg.key, c);
                final isSelected = activeIdx == i;
                final dimmed = activeIdx != null && !isSelected;
                return InkWell(
                  onTap: () => _toggleIndex(i),
                  borderRadius: BorderRadius.circular(GVRadius.control - 2),
                  child: AnimatedOpacity(
                    duration: reduceMotion ? Duration.zero : GVMotion.fast,
                    opacity: dimmed ? 0.38 : 1.0,
                    child: AnimatedContainer(
                      duration: reduceMotion ? Duration.zero : GVMotion.fast,
                      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? col.withValues(alpha: 0.14) : Colors.transparent,
                        borderRadius: BorderRadius.circular(GVRadius.control - 2),
                      ),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: reduceMotion ? Duration.zero : GVMotion.fast,
                            width: isSelected ? 10 : 8,
                            height: isSelected ? 10 : 8,
                            decoration: BoxDecoration(
                              color: col,
                              borderRadius: BorderRadius.circular(GVRadius.xs / 2),
                              boxShadow: isSelected && c.isDark
                                  ? [BoxShadow(color: col.withValues(alpha: 0.55), blurRadius: 6)]
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              seg.key,
                              style: GVTxt.xs(
                                c,
                                color: isSelected ? c.txt : c.mut,
                                weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '$pct%',
                            style: GVTxt.xs(
                              c,
                              weight: FontWeight.w800,
                              color: isSelected ? col : c.txt,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<MapEntry<String, int>> segs;
  final int total;
  final GVColors colors;
  final double progress;
  final int? selectedIndex;
  final double selectT;

  _DonutPainter({
    required this.segs,
    required this.total,
    required this.colors,
    required this.progress,
    required this.selectedIndex,
    required this.selectT,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = (size.width / 2) - 16;

    final trackPaint = Paint()
      ..color = colors.card2
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    canvas.drawCircle(center, baseRadius, trackPaint);

    var startAngle = -pi / 2;
    final totalSweepLimit = 2 * pi * progress;
    var drawn = 0.0;
    final gapAngle = segs.length > 1 ? 0.055 : 0.0;

    for (var i = 0; i < segs.length; i++) {
      final rawSweep = (segs[i].value / total) * 2 * pi;
      final remaining = totalSweepLimit - drawn;
      if (remaining <= 0) break;
      final sweep = max(0.0, min(rawSweep, remaining) - gapAngle);
      if (sweep <= 0.01) {
        startAngle += rawSweep;
        drawn += rawSweep;
        continue;
      }

      final isSelected = selectedIndex == i;
      final dimmed = selectedIndex != null && !isSelected;

      final radius = isSelected ? baseRadius + (4.0 * selectT) : baseRadius;
      final stroke = isSelected ? 14.0 + (4.0 * selectT) : 14.0;
      final baseColor = categoryColor(segs[i].key, colors);
      final rect = Rect.fromCircle(center: center, radius: radius);

      // Subtle Apple-style luminous bloom behind selected slice in dark mode
      if (isSelected && colors.isDark) {
        final glowPaint = Paint()
          ..color = baseColor.withValues(alpha: 0.36 * selectT)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 6
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
        canvas.drawArc(rect, startAngle + gapAngle / 2, sweep, false, glowPaint);
      }

      final paint = Paint()
        ..color = dimmed ? baseColor.withValues(alpha: 0.24) : baseColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle + gapAngle / 2, sweep, false, paint);
      startAngle += rawSweep;
      drawn += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.total != total ||
      oldDelegate.segs.length != segs.length ||
      segs.asMap().entries.any(
        (e) =>
            oldDelegate.segs[e.key].key != e.value.key ||
            oldDelegate.segs[e.key].value != e.value.value,
      ) ||
      oldDelegate.colors != colors ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.selectT != selectT;
}
