import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class HistoryLineChart extends StatelessWidget {
  const HistoryLineChart({
    super.key,
    required this.title,
    required this.subtitle,
    required this.spots,
    required this.lineColor,
    required this.unit,
  });

  final String title;
  final String subtitle;
  final List<FlSpot> spots;
  final Color lineColor;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final hasData = spots.isNotEmpty;
    final minX = hasData ? spots.first.x : 0.0;
    final maxX = hasData ? spots.last.x : 10.0;
    final values = spots.map((spot) => spot.y).toList(growable: false);
    final minY = hasData ? values.reduce(math.min) : 0.0;
    final maxY = hasData ? values.reduce(math.max) : 10.0;
    final safeMaxY = maxY == minY ? maxY + 1 : maxY;
    final safeMinY = maxY == minY ? minY - 1 : minY;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1A2B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: lineColor.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 220,
            child: hasData
                ? LineChart(
                    LineChartData(
                      minX: minX,
                      maxX: maxX,
                      minY: safeMinY,
                      maxY: safeMaxY,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: (safeMaxY - safeMinY) / 4,
                        getDrawingHorizontalLine: (_) =>
                            FlLine(color: Colors.white10, strokeWidth: 1),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 26,
                            interval: math
                                .max(1, (spots.length / 4).floor())
                                .toDouble(),
                            getTitlesWidget: (value, meta) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  value.toInt().toString(),
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 10,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 42,
                            interval: (safeMaxY - safeMinY) / 4,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                '${value.toStringAsFixed(0)}$unit',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: Border.all(color: Colors.white12),
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          tooltipRoundedRadius: 14,
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots
                                .map(
                                  (spot) => LineTooltipItem(
                                    '${spot.y.toStringAsFixed(1)}$unit',
                                    TextStyle(
                                      color: lineColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                )
                                .toList();
                          },
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: lineColor,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                lineColor.withValues(alpha: 0.35),
                                lineColor.withValues(alpha: 0.04),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const Center(
                    child: Text(
                      'No history yet',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
