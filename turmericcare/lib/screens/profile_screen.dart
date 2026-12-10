import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/auth.dart';
import '../services/cloud.dart';
import '../theme.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _c = {for (final k in ['name', 'phone', 'village', 'district', 'state', 'farmSizeAcres']) k: TextEditingController()};
  bool _loading = true, _saving = false;
  int _scans = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await CloudStore.loadProfile();
      _c['name']!.text = (p['name'] ?? AuthService.user?.displayName ?? '').toString();
      for (final k in ['phone', 'village', 'district', 'state']) {
        _c[k]!.text = (p[k] ?? '').toString();
      }
      _c['farmSizeAcres']!.text = p['farmSizeAcres'] == null ? '' : p['farmSizeAcres'].toString();
      _scans = await CloudStore.scanCount();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await CloudStore.saveProfile({
        'name': _c['name']!.text.trim(),
        'phone': _c['phone']!.text.trim(),
        'village': _c['village']!.text.trim(),
        'district': _c['district']!.text.trim(),
        'state': _c['state']!.text.trim(),
        'farmSizeAcres': double.tryParse(_c['farmSizeAcres']!.text.trim()),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sign out?'),
        content: Text(AuthService.isGuest
            ? 'You are a guest. Your cloud profile will be lost after signing out. Scans on this phone stay.'
            : 'Your scans on this phone stay. Sign in again to see your profile.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (yes != true) return;
    await AuthService.signOut();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String k, String label, IconData icon, {TextInputType? type, String? Function(String?)? validator}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: _c[k],
          keyboardType: type,
          textCapitalization: type == null ? TextCapitalization.words : TextCapitalization.none,
          decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
          validator: validator,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final u = AuthService.user;
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 110), children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(gradient: kBrandGradient, borderRadius: BorderRadius.circular(24)),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: kTurmeric,
                      child: Text(
                        (_c['name']!.text.trim().isEmpty ? (AuthService.isGuest ? 'G' : 'F') : _c['name']!.text.trim()[0]).toUpperCase(),
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kInk),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_c['name']!.text.trim().isEmpty ? (AuthService.isGuest ? 'Guest user' : 'Your name') : _c['name']!.text.trim(),
                            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                        Text(AuthService.isGuest ? 'Guest account' : (u?.email ?? ''), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                          child: Text('$_scans scan${_scans == 1 ? '' : 's'} in your account', style: const TextStyle(color: Colors.white, fontSize: 12)),
                        ),
                      ]),
                    ),
                  ]),
                ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.06, end: 0),
                if (AuthService.isGuest)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen(upgrade: true)));
                        if (ok == true && mounted) setState(() {});
                      },
                      icon: const Icon(Icons.upgrade),
                      label: const Text('Create an account (keep this data)'),
                    ),
                  ),
                const SizedBox(height: 16),
                _field('name', 'Name', Icons.person_outline,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter your name' : null),
                _field('phone', 'Phone (optional)', Icons.phone_outlined, type: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty || RegExp(r'^[0-9+ ]{10,15}$').hasMatch(v.trim())) ? null : 'Enter a valid phone number'),
                _field('village', 'Village / town', Icons.home_outlined),
                _field('district', 'District', Icons.map_outlined),
                _field('state', 'State', Icons.flag_outlined),
                _field('farmSizeAcres', 'Turmeric area (acres, optional)', Icons.grass, type: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => (v == null || v.trim().isEmpty || double.tryParse(v.trim()) != null) ? null : 'Enter a number'),
                const SizedBox(height: 4),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined),
                  label: const Text('Save profile'),
                ),
                const SizedBox(height: 8),
                const Text('Your profile and scan results (not the photos) are stored in Firebase and only you can see them.',
                    style: TextStyle(fontSize: 12, color: Colors.black54)),
                const Divider(height: 32),
                OutlinedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout, color: kDanger),
                  label: const Text('Sign out', style: TextStyle(color: kDanger)),
                ),
              ]),
            ),
    );
  }
}
