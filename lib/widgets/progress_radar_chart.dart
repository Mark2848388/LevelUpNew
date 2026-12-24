import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class ProgressRadarChart extends StatelessWidget {
  final Map<String, double> stats;
  final double maxValue;

  const ProgressRadarChart({
    super.key,
    required this.stats,
    this.maxValue = 100,
  });

  static const _order = [
    'strength',
    'endurance',
    'discipline',
    'consistency',
    'focus',
  ];

  @override
  Widget build(BuildContext context) {
    // Always show 5 axes in fixed order so the chart never collapses
    final values = _order.map((k) {
      final v = (stats[k] ?? 0).clamp(0, maxValue).toDouble();
      // Minimum visible value so empty stats still draw a small shape
      return math.max(v, maxValue * 0.04);
    }).toList();

    final labels = _order.map(_label).toList();

    return Column(
      children: [
        SizedBox(
          height: 280,
          child: Padding(
            // Extra space so labels don't clip / overlap
            padding: const EdgeInsets.fromLTRB(8, 28, 8, 12),
            child: RadarChart(
              RadarChartData(
                dataSets: [
                  RadarDataSet(
                    fillColor: const Color(0xFF6C5CE7).withOpacity(0.28),
                    borderColor: const Color(0xFF6C5CE7),
                    entryRadius: 4,
                    dataEntries:
                        values.map((v) => RadarEntry(value: v)).toList(),
                    borderWidth: 2.5,
                  ),
                ],
                radarBackgroundColor: Colors.transparent,
                borderData: FlBorderData(show: false),
                radarBorderData:
                    const BorderSide(color: Colors.white12, width: 1.2),
                // Push titles farther from the chart so they don't merge
                titlePositionPercentageOffset: 0.22,
                titleTextStyle: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
                getTitle: (index, angle) {
                  return RadarChartTitle(
                    text: labels[index],
                    angle: 0, // keep text horizontal — no overlapping rotation
                  );
                },
                tickCount: 4,
                ticksTextStyle:
                    const TextStyle(color: Colors.transparent, fontSize: 0),
                tickBorderData: const BorderSide(color: Colors.white10),
                gridBorderData:
                    const BorderSide(color: Colors.white12, width: 1),
                radarShape: RadarShape.polygon,
              ),
            ),
          ),
        ),
        // Legend with real values under the chart
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: List.generate(_order.length, (i) {
            final key = _order[i];
            final real = (stats[key] ?? 0).toStringAsFixed(1);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0F0F13),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                '${labels[i]}: $real',
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
            );
          }),
        ),
      ],
    );
  }

  String _label(String key) {
    switch (key) {
      case 'strength':
        return 'Сила';
      case 'endurance':
        return 'Выносливость';
      case 'discipline':
        return 'Дисциплина';
      case 'consistency':
        return 'Стабильность';
      case 'focus':
        return 'Фокус';
      default:
        return key;
    }
  }
}
