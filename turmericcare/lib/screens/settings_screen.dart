import 'package:flutter/material.dart';
import '../services/api.dart';
import '../services/history.dart';
import '../services/settings.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _url = TextEditingController(text: AppSettings.serverUrl);
  bool _demo = AppSettings.demoMode;
  bool _testing = false;
  String? _status;
  bool _ok = false;

  Future<void> _test() async {
    await AppSettings.setServerUrl(_url.text);
    setState(() {
      _testing = true;
      _status = null;
    });
    try {
      final h = await Api.health();
      _ok = true;
      _status = 'Connected (${h['model_version'] ?? 'ok'}). Advice rows: ${h['advice_rows'] ?? 0}, '
          'documents: ${h['rag_chunks'] ?? 0} chunks, AI answers: ${h['rag_llm'] == true ? 'on' : 'off'}';
    } on ApiException catch (e) {
      _ok = false;
      _status = e.message;
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _clear() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text('All saved scans and photos on this phone will be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;
    await HistoryStore.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('History cleared')));
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Server', style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'Server address',
            helperText: 'Emulator: http://10.0.2.2:8080 - Phone: http://<laptop-IP>:8080',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onSubmitted: (_) => _test(),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
            onPressed: _testing ? null : _test,
            icon: _testing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.wifi_tethering),
            label: const Text('Save & test'),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () {
              _url.text = AppSettings.defaultServer;
              _test();
            },
            child: const Text('Reset'),
          ),
        ]),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              Icon(_ok ? Icons.check_circle : Icons.error_outline, color: _ok ? kLeaf : kDanger, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(_status!, style: TextStyle(color: _ok ? kLeaf : kDanger))),
            ]),
          ),
        const Divider(height: 32),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Demo mode'),
          subtitle: const Text('Show sample results without a server. Results are marked DEMO.'),
          value: _demo,
          onChanged: (v) async {
            await AppSettings.setDemoMode(v);
            setState(() => _demo = v);
          },
        ),
        const Divider(height: 32),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.delete_sweep_outlined, color: kDanger),
          title: const Text('Clear history'),
          onTap: _clear,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.info_outline),
          title: const Text('About TurmericCare'),
          onTap: () => showAboutDialog(
            context: context,
            applicationName: 'TurmericCare',
            applicationVersion: '1.0.0',
            applicationIcon: const Icon(Icons.eco, color: kLeaf, size: 40),
            children: const [
              Text('Turmeric leaf disease detection with an explanation (Grad-CAM), an estimate of damaged area, '
                  'and management advice taken only from cited ICAR-IISR, KAU, TNAU, DPPQS and NIPHM documents.\n\n'
                  'This is a decision-support tool. Always follow the product label and your local agriculture officer.'),
            ],
          ),
        ),
      ]),
    );
  }
}