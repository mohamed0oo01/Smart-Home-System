import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/sensor_history.dart';
import '../services/history_storage_service.dart';
import '../widgets/analytics_stat_card.dart';
import '../widgets/history_line_chart.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  static const Duration _refreshInterval = Duration(seconds: 2);
  static const int _movingAverageWindow = 5;

  Timer? _timer;
  List<SensorHistory> _history = const <SensorHistory>[];
  bool _isLoading = true;

  SensorHistory? get _latest => _history.isEmpty ? null : _history.last;
  bool get _isDanger => (_latest?.gas ?? 0) > 400 || (_latest?.temp ?? 0) > 35;
  String get _modeLabel => _latest?.mode ?? 'MANUAL';

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _timer = Timer.periodic(_refreshInterval, (_) {
      _loadHistory(showLoader: false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadHistory({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() => _isLoading = true);
    }

    final history = await HistoryStorageService.loadHistory();
    if (!mounted) {
      return;
    }

    setState(() {
      _history = history;
      _isLoading = false;
    });
  }

  Future<void> _clearHistory() async {
    await HistoryStorageService.clearHistory();
    if (!mounted) {
      return;
    }

    setState(() {
      _history = const <SensorHistory>[];
    });
  }

  List<FlSpot> _buildSpots(List<double> values) {
    if (values.isEmpty) {
      return const <FlSpot>[];
    }

    final spots = <FlSpot>[];
    for (var i = 0; i < values.length; i++) {
      final start = math.max(0, i - _movingAverageWindow + 1);
      final window = values.sublist(start, i + 1);
      final average =
          window.reduce((sum, value) => sum + value) / window.length;
      spots.add(FlSpot(i.toDouble(), average));
    }

    return spots;
  }

  String _formatDouble(double value, {int fractionDigits = 1}) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value.toStringAsFixed(fractionDigits);
  }

  String _timeLabel(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final second = time.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  @override
  Widget build(BuildContext context) {
    final tempSpots = _buildSpots(
      _history.map((item) => item.temp).toList(growable: false),
    );
    final gasSpots = _buildSpots(
      _history.map((item) => item.gas.toDouble()).toList(growable: false),
    );

    final tempValues = _history
        .map((item) => item.temp)
        .toList(growable: false);
    final gasValues = _history.map((item) => item.gas).toList(growable: false);

    final avgTemp = tempValues.isEmpty
        ? 0.0
        : tempValues.reduce((a, b) => a + b) / tempValues.length;
    final maxTemp = tempValues.isEmpty
        ? 0.0
        : tempValues.reduce((a, b) => a > b ? a : b);
    final maxGas = gasValues.isEmpty
        ? 0
        : gasValues.reduce((a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            onPressed: _history.isEmpty ? null : _clearHistory,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadHistory,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _buildHeader(),
                  const SizedBox(height: 18),
                  HistoryLineChart(
                    title: 'Temperature Over Time',
                    subtitle:
                        'Smoothed with a moving average of the last 5 readings.',
                    spots: tempSpots,
                    lineColor: const Color(0xFFF97316),
                    unit: '\u00B0',
                  ),
                  const SizedBox(height: 16),
                  HistoryLineChart(
                    title: 'Air Quality Over Time',
                    subtitle:
                        'Gas values are limited locally to keep the app light and fast.',
                    spots: gasSpots,
                    lineColor: const Color(0xFFFB7185),
                    unit: '',
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Stats',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.15,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      AnalyticsStatCard(
                        label: 'Max Temp',
                        value: '${_formatDouble(maxTemp)}\u00B0C',
                        hint: 'Highest recorded temperature',
                        accentColor: const Color(0xFFF97316),
                      ),
                      AnalyticsStatCard(
                        label: 'Avg Temp',
                        value: '${_formatDouble(avgTemp)}\u00B0C',
                        hint: 'Average over saved samples',
                        accentColor: const Color(0xFF38BDF8),
                      ),
                      AnalyticsStatCard(
                        label: 'Max Gas',
                        value: '$maxGas',
                        hint: 'Peak gas reading in local history',
                        accentColor: const Color(0xFFFB7185),
                      ),
                      AnalyticsStatCard(
                        label: 'Saved Samples',
                        value:
                            '${_history.length}/${HistoryStorageService.maxItems}',
                        hint: 'Oldest points are removed automatically',
                        accentColor: const Color(0xFF34D399),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isDanger
              ? const [Color(0xFF4C1D1D), Color(0xFF7F1D1D)]
              : const [Color(0xFF0F2B25), Color(0xFF0C4A6E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildHeaderChip(
                icon: Icons.memory_rounded,
                label: 'Mode: $_modeLabel',
              ),
              _buildHeaderChip(
                icon: _isDanger
                    ? Icons.warning_amber_rounded
                    : Icons.verified_rounded,
                label: _isDanger ? 'Status: Danger' : 'Status: Normal',
              ),
              _buildHeaderChip(
                icon: Icons.schedule_rounded,
                label: _latest == null
                    ? 'No samples yet'
                    : 'Last sample: ${_timeLabel(_latest!.time)}',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            _latest == null
                ? 'Start collecting live readings from the home screen to build your charts.'
                : _isDanger
                ? 'Live trend shows risk conditions. Review gas and temperature values closely.'
                : 'Live trend looks stable. The charts below are updating from local history.',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          if (_latest != null) ...[
            const SizedBox(height: 16),
            Text(
              'Latest: ${_formatDouble(_latest!.temp)}\u00B0C  |  Gas ${_latest!.gas}',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeaderChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
