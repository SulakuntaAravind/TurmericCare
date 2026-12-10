import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models.dart';
import '../services/api.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AskScreen extends StatefulWidget {
  final String? initialQuestion;
  const AskScreen({super.key, this.initialQuestion});
  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  late final _ctrl = TextEditingController(text: widget.initialQuestion ?? '');
  bool _loading = false;
  AskResult? _result;
  String? _error;

  static const _suggestions = [
    'How can leaf blotch be controlled?',
    'Which fungicide is used for leaf spot?',
    'How should seed rhizomes be treated?',
    'How are thrips managed in turmeric?',
  ];

  Future<void> _ask([String? q]) async {
    final question = (q ?? _ctrl.text).trim();
    if (question.length < 3) return;
    _ctrl.text = question;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _result = null;
      _error = null;
    });
    try {
      final r = await Api.ask(question);
      if (mounted) setState(() => _result = r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Row(children: [const Text('Ask the documents'), if (AppSettings.demoMode) ...[const SizedBox(width: 8), const DemoBadge()]])),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _ctrl,
          minLines: 1,
          maxLines: 3,
          maxLength: 400,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _ask(),
          decoration: InputDecoration(
            hintText: 'e.g. How often should mancozeb be sprayed?',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            suffixIcon: IconButton(icon: const Icon(Icons.send), onPressed: _loading ? null : _ask),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: _suggestions.map((s) => ActionChip(label: Text(s, style: const TextStyle(fontSize: 12)), onPressed: _loading ? null : () => _ask(s))).toList(),
        ),
        const SizedBox(height: 16),
        if (_loading)
          Column(children: [
            const SizedBox(height: 20),
            const Icon(Icons.manage_search, size: 56, color: kLeaf)
                .animate(onPlay: (c) => c.repeat())
                .shimmer(duration: 1200.ms, color: kTurmeric),
            const SizedBox(height: 10),
            const Text('Searching ICAR-IISR, KAU, TNAU, DPPQS and NIPHM documents...'),
            const SizedBox(height: 4),
            const Text('This can take up to a minute.', style: TextStyle(color: Colors.black54, fontSize: 12)),
          ]),
        if (_error != null) Banner2(icon: Icons.wifi_off, title: 'Could not get an answer', text: _error!, color: kDanger),
        if (_result != null) ..._answer(),
      ]),
    );
  }

  List<Widget> _answer() {
    final r = _result!;
    if (r.status != 'found') {
      return [
        Banner2(
            icon: Icons.search_off,
            title: r.status == 'unavailable' ? 'Not available' : 'Not found in the documents',
            text: r.message.isNotEmpty ? r.message : 'No verified answer was found. Please consult your local agriculture officer.',
            color: Colors.blueGrey),
      ];
    }
    return [
      ...r.items.asMap().entries.map((e) {
        final it = e.value;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(it.statement, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF1F4EC), borderRadius: BorderRadius.circular(10)),
                child: Text('"${it.quote}"', style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13)),
              ),
              const SizedBox(height: 8),
              if (it.labelClaim.isNotEmpty) ...[LabelChip(it.labelClaim), const SizedBox(height: 6)],
              SourceLine(it.sourceTitle.isNotEmpty ? it.sourceTitle : it.sourceId, it.page.toString()),
            ]),
          ),
        ).animate().fadeIn(delay: (120 * e.key).ms, duration: 350.ms).slideY(begin: 0.06, end: 0);
      }),
      const SizedBox(height: 8),
      Text(r.disclaimer, style: const TextStyle(fontSize: 12, color: Colors.black54)),
    ];
  }
}
