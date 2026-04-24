import 'dart:async';

import 'package:flutter/material.dart';

import '../models/control_state_model.dart';
import '../models/sensor_model.dart';
import '../services/api_service.dart';
import '../services/history_storage_service.dart';
import '../widgets/control_tile.dart';
import '../widgets/sensor_card.dart';
import 'analytics_screen.dart';
import 'ip_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Duration _pollingInterval = Duration(seconds: 2);

  Timer? _timer;
  SensorModel? _sensorData;
  ControlStateModel _controls = const ControlStateModel();
  final Set<String> _busyControls = <String>{};

  bool _isLoading = true;
  String? _savedIp;
  String? _errorMessage;
  DateTime? _lastUpdated;

  bool get _isAutoMode => _sensorData?.isAuto ?? _controls.isAuto;
  String get _modeLabel => _isAutoMode ? 'AUTO' : 'MANUAL';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final savedIp = await ApiService.getSavedIp();
    if (!mounted) {
      return;
    }

    if (savedIp == null || savedIp.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _goToIpSetup();
        }
      });
      return;
    }

    setState(() => _savedIp = savedIp);
    await _refreshDashboard(showLoader: true, syncControls: true);
    if (!mounted) {
      return;
    }

    _timer?.cancel();
    _timer = Timer.periodic(_pollingInterval, (_) {
      _refreshDashboard();
    });
  }

  Future<void> _refreshDashboard({
    bool showLoader = false,
    bool syncControls = false,
  }) async {
    if (showLoader && mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    final sensorData = await ApiService.getData();
    final controlState = syncControls ? await ApiService.getControl() : null;

    if (sensorData != null) {
      await HistoryStorageService.saveSensorData(sensorData);
    }

    if (!mounted) {
      return;
    }

    final hasPayload = sensorData != null || controlState != null;

    setState(() {
      if (sensorData != null) {
        _sensorData = sensorData;
        _lastUpdated = DateTime.now();
      }
      if (controlState != null) {
        _controls = controlState;
      }

      _isLoading = false;
      _errorMessage = hasPayload
          ? null
          : 'Unable to reach the ESP right now. Check the IP, Wi-Fi, and endpoint response.';
    });
  }

  Future<void> _changeIp() async {
    _timer?.cancel();
    if (!mounted) {
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const IpScreen(editMode: true)),
    );
  }

  Future<void> _clearIp() async {
    _timer?.cancel();
    await ApiService.clearIp();
    if (!mounted) {
      return;
    }

    _goToIpSetup();
  }

  void _goToIpSetup() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const IpScreen()));
  }

  Future<void> _updateMode(bool isAuto) async {
    if (_busyControls.contains('mode')) {
      return;
    }

    final nextMode = isAuto ? 'AUTO' : 'MANUAL';
    final previousControls = _controls;
    final previousSensor = _sensorData;

    setState(() {
      _busyControls.add('mode');
      _controls = _controls.copyWith(mode: nextMode);
      _sensorData = _sensorData?.copyWith(mode: nextMode);
    });

    final success = await ApiService.sendControl(
      mode: isAuto ? 'auto' : 'manual',
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _busyControls.remove('mode');
      if (!success) {
        _controls = previousControls;
        _sensorData = previousSensor;
      }
    });

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mode change failed. The device may be offline.'),
        ),
      );
    }
  }

  Future<void> _updateControl(String key, bool value) async {
    if (_isAutoMode || _busyControls.contains(key)) {
      return;
    }

    final previousState = _controls;

    setState(() {
      _busyControls.add(key);
      _controls = _nextControlState(key, value);
    });

    final success = await ApiService.sendControl(
      led: key == 'led' ? (value ? 1 : 0) : null,
      fan: key == 'fan' ? (value ? 1 : 0) : null,
      buzzer: key == 'buzzer' ? (value ? 1 : 0) : null,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _busyControls.remove(key);
      if (!success) {
        _controls = previousState;
      }
    });

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Control request failed. The device may be offline.'),
        ),
      );
    }
  }

  ControlStateModel _nextControlState(String key, bool value) {
    switch (key) {
      case 'led':
        return _controls.copyWith(led: value);
      case 'fan':
        return _controls.copyWith(fan: value);
      case 'buzzer':
        return _controls.copyWith(buzzer: value);
      default:
        return _controls;
    }
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value.toStringAsFixed(1);
  }

  String _lastUpdatedText() {
    if (_lastUpdated == null) {
      return 'Waiting for first reading';
    }

    final hour = _lastUpdated!.hour.toString().padLeft(2, '0');
    final minute = _lastUpdated!.minute.toString().padLeft(2, '0');
    final second = _lastUpdated!.second.toString().padLeft(2, '0');
    return 'Updated at $hour:$minute:$second';
  }

  String _statusText(bool value, String label) {
    if (_isAutoMode) {
      return '$label is controlled by ESP in AUTO';
    }

    return value ? '$label is ON' : '$label is OFF';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Monitor'),
        actions: [
          IconButton(
            tooltip: 'Analytics',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
              );
            },
            icon: const Icon(Icons.insights_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _changeIp();
              } else if (value == 'clear') {
                _clearIp();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Change IP')),
              PopupMenuItem(value: 'clear', child: Text('Clear saved IP')),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => _refreshDashboard(syncControls: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _buildHeroCard(theme),
                  const SizedBox(height: 16),
                  _buildAlertCard(theme),
                  const SizedBox(height: 18),
                  Text(
                    'Live Sensors',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.95,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      SensorCard(
                        title: 'Temperature',
                        value: _sensorData == null
                            ? '--'
                            : _formatNumber(_sensorData!.temperature),
                        unit: '\u00B0C',
                        icon: Icons.thermostat_rounded,
                        subtitle: _sensorData == null
                            ? 'No reading yet'
                            : '${_formatNumber(_sensorData!.temperature)} \u00B0C inside',
                        accentColor: const Color(0xFFF97316),
                      ),
                      SensorCard(
                        title: 'Humidity',
                        value: _sensorData == null
                            ? '--'
                            : _formatNumber(_sensorData!.humidity),
                        unit: '%',
                        icon: Icons.water_drop_rounded,
                        subtitle: _sensorData == null
                            ? 'No reading yet'
                            : 'Relative humidity in the room',
                        accentColor: const Color(0xFF38BDF8),
                      ),
                      SensorCard(
                        title: 'Light (LDR)',
                        value: _sensorData == null
                            ? '--'
                            : _sensorData!.lightLabel,
                        unit: '',
                        icon: _sensorData?.isNight ?? false
                            ? Icons.nightlight_round
                            : Icons.wb_sunny_rounded,
                        subtitle: _sensorData == null
                            ? 'No reading yet'
                            : _sensorData!.lightSubtitle,
                        accentColor: const Color(0xFFFACC15),
                      ),
                      SensorCard(
                        title: 'Air Quality',
                        value: _sensorData == null
                            ? '--'
                            : '${_sensorData!.gas}',
                        unit: 'PPM',
                        icon: Icons.warning_amber_rounded,
                        subtitle: _sensorData == null
                            ? 'No reading yet'
                            : _sensorData!.gasAlert
                            ? 'High gas level detected'
                            : 'Normal gas reading',
                        isAlert: _sensorData?.gasAlert ?? false,
                        accentColor: const Color(0xFFFB7185),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Mode Control',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ControlTile(
                    title: 'Auto Mode',
                    subtitle: _isAutoMode
                        ? 'ESP controls fan, buzzer, and LED automatically'
                        : 'Manual mode lets Flutter control the outputs',
                    icon: _isAutoMode
                        ? Icons.auto_awesome_rounded
                        : Icons.tune_rounded,
                    value: _isAutoMode,
                    isBusy: _busyControls.contains('mode'),
                    accentColor: const Color(0xFF34D399),
                    onChanged: _updateMode,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Device Controls',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ControlTile(
                    title: 'LED',
                    subtitle: _statusText(_controls.led, 'Lighting'),
                    icon: Icons.lightbulb_rounded,
                    value: _controls.led,
                    isBusy: _busyControls.contains('led'),
                    enabled: !_isAutoMode,
                    accentColor: const Color(0xFFFACC15),
                    onChanged: (value) => _updateControl('led', value),
                  ),
                  ControlTile(
                    title: 'Fan',
                    subtitle: _statusText(_controls.fan, 'Cooling'),
                    icon: Icons.toys_rounded,
                    value: _controls.fan,
                    isBusy: _busyControls.contains('fan'),
                    enabled: !_isAutoMode,
                    accentColor: const Color(0xFF38BDF8),
                    onChanged: (value) => _updateControl('fan', value),
                  ),
                  ControlTile(
                    title: 'Buzzer',
                    subtitle: _statusText(_controls.buzzer, 'Alarm'),
                    icon: Icons.notifications_active_rounded,
                    value: _controls.buzzer,
                    isBusy: _busyControls.contains('buzzer'),
                    enabled: !_isAutoMode,
                    accentColor: const Color(0xFFFB7185),
                    onChanged: (value) => _updateControl('buzzer', value),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeroCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12304C), Color(0xFF0C4A6E), Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ESP Base URL',
            style: theme.textTheme.labelLarge?.copyWith(
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _savedIp == null ? 'Not configured' : 'http://$_savedIp',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildInfoChip(
                icon: Icons.wifi_tethering_rounded,
                label: _errorMessage == null
                    ? 'Live connection'
                    : 'Connection issue',
              ),
              _buildInfoChip(
                icon: Icons.memory_rounded,
                label: 'Mode: $_modeLabel',
              ),
              _buildInfoChip(
                icon: Icons.sync_rounded,
                label: 'Polling every 2 seconds',
              ),
              _buildInfoChip(
                icon: Icons.schedule_rounded,
                label: _lastUpdatedText(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard(ThemeData theme) {
    final gasAlert = _sensorData?.gasAlert ?? false;
    final hasError = _errorMessage != null;

    final background = hasError
        ? const Color(0xFF3F1D1D)
        : gasAlert
        ? const Color(0xFF4C1D1D)
        : const Color(0xFF0F2B25);

    final border = hasError
        ? Colors.redAccent
        : gasAlert
        ? const Color(0xFFFB7185)
        : const Color(0xFF34D399);

    final title = hasError
        ? _errorMessage!
        : _isAutoMode
        ? 'AUTO mode active. ESP now handles the temperature, gas, and light rules.'
        : gasAlert
        ? 'Gas leakage detected. Alarm attention is recommended.'
        : 'Manual mode active. Flutter controls the outputs directly.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            hasError
                ? Icons.portable_wifi_off_rounded
                : _isAutoMode
                ? Icons.auto_awesome_rounded
                : gasAlert
                ? Icons.warning_rounded
                : Icons.verified_rounded,
            color: border,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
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
