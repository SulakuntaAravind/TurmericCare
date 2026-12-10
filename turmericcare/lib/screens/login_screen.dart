import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/auth.dart';
import '../services/cloud.dart';
import '../theme.dart';
import '../widgets/brand.dart';

/// Sign in / create account / continue as guest. If [upgrade] is true, a guest is turned into a normal account.
class LoginScreen extends StatefulWidget {
  final bool upgrade;
  const LoginScreen({super.key, this.upgrade = false});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController(), _pass = TextEditingController();
  late bool _register = widget.upgrade;
  bool _busy = false, _hide = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _go(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (widget.upgrade && mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = AuthService.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await _go(() async {
      if (widget.upgrade) {
        await AuthService.upgradeGuest(_email.text, _pass.text, _name.text);
        await CloudStore.saveProfile({'name': _name.text.trim()});
      } else if (_register) {
        await AuthService.register(_email.text, _pass.text, _name.text);
        await CloudStore.saveProfile({'name': _name.text.trim()});
      } else {
        await AuthService.signIn(_email.text, _pass.text);
      }
    });
  }

  Future<void> _forgot() async {
    if (!_email.text.contains('@')) {
      setState(() => _error = 'Type your email above first, then tap "Forgot password".');
      return;
    }
    await _go(() => AuthService.resetPassword(_email.text));
    if (mounted && _error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email sent. Check your inbox.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.upgrade ? 'Create your account' : (_register ? 'Create account' : 'Welcome back');
    return Scaffold(
      appBar: widget.upgrade ? AppBar(title: const Text('Save your account')) : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (!widget.upgrade) ...[
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: kBrandGradient, boxShadow: softShadow(kLeaf)),
                      child: const Center(child: LeafLogo(size: 60)),
                    ),
                  ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                  const SizedBox(height: 8),
                  const Text('TurmericCare', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                  const Text('Sign in to keep your scans and profile', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
                  const SizedBox(height: 24),
                ],
                Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                if (_register || widget.upgrade) ...[
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Your name', prefixIcon: Icon(Icons.person_outline)),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Please enter your name' : null,
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                  validator: (v) => (v == null || !v.contains('@')) ? 'Please enter a valid email' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pass,
                  obscureText: _hide,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _hide = !_hide)),
                  ),
                  validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
                if (!_register && !widget.upgrade)
                  Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?'))),
                if (_error != null)
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: kDanger))),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(widget.upgrade || _register ? 'Create account' : 'Sign in'),
                ),
                if (!widget.upgrade) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy ? null : () => setState(() { _register = !_register; _error = null; }),
                    child: Text(_register ? 'I already have an account - sign in' : 'New here? Create an account'),
                  ),
                  const Divider(height: 32),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _go(AuthService.guest),
                    icon: const Icon(Icons.person_off_outlined),
                    label: const Text('Continue as guest'),
                  ),
                  const SizedBox(height: 8),
                  const Text('Guests can use every feature. Create an account later to keep your profile.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
