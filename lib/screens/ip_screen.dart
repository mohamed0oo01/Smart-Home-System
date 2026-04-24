import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'home_screen.dart';

class IpScreen extends StatefulWidget {
  const IpScreen({super.key, this.editMode = false});

  final bool editMode;

  @override
  State<IpScreen> createState() => _IpScreenState();
}

class _IpScreenState extends State<IpScreen> {
  final TextEditingController controller = TextEditingController();
  bool _isCheckingSavedIp = true;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _loadSavedIp();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _loadSavedIp() async {
    final savedIp = await ApiService.getSavedIp();
    if (!mounted) {
      return;
    }

    if (savedIp != null && savedIp.isNotEmpty) {
      controller.text = savedIp;
      if (!widget.editMode) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _openHome();
          }
        });
        return;
      }
    }

    setState(() => _isCheckingSavedIp = false);
  }

  Future<void> _saveIp() async {
    final normalizedIp = _normalizeIp(controller.text);
    if (!_isValidIp(normalizedIp)) {
      setState(() {
        _errorText = 'Please enter a valid IP address like 192.168.1.12';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    await ApiService.saveIp(normalizedIp);
    if (!mounted) {
      return;
    }

    _openHome();
  }

  void _openHome() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  String _normalizeIp(String value) {
    var normalized = value.trim();

    if (normalized.startsWith('http://')) {
      normalized = normalized.substring(7);
    } else if (normalized.startsWith('https://')) {
      normalized = normalized.substring(8);
    }

    return normalized.replaceAll(RegExp(r'/$'), '');
  }

  bool _isValidIp(String value) {
    return RegExp(
      r'^(?:(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)(?::\d{1,5})?$',
    ).hasMatch(value);
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSavedIp) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: widget.editMode
          ? AppBar(title: const Text('Update ESP IP'))
          : null,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF07111F), Color(0xFF0C1F35), Color(0xFF12304C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xCC0D1727),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white12),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 28,
                        offset: Offset(0, 20),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF143250),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.router_rounded,
                          size: 30,
                          color: Color(0xFF7DD3FC),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        widget.editMode ? 'Update ESP IP' : 'ESP Connect',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Enter the ESP board IP so the app can use it as the base URL for /data and /control.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: controller,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _saveIp(),
                        decoration: InputDecoration(
                          labelText: 'ESP IP Address',
                          hintText: '192.168.1.12',
                          errorText: _errorText,
                          prefixIcon: const Icon(Icons.language_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'The app will save this IP locally and reconnect automatically next time.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white54,
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveIp,
                          child: _isSaving
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(widget.editMode ? 'Update IP' : 'Save IP'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
