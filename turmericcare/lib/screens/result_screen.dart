import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import 'ask_screen.dart';

class ResultScreen extends StatefulWidget {
  final AnalysisResult result;
  final File image;
  final String? heroTag;
  final bool fromHistory;
  const ResultScreen({super.key, required this.result, required this.image, this.heroTag, this.fromHistory = false});
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

enum _View { original, cutout, heatmap, damage }

class _ResultScreenState extends State<ResultScreen> {
  _View _view = _View.original;
  double _opacity = 0.75;

  AnalysisResult get r => widget.result;

  Widget _b64(String? s) => s == null || s.isEmpty
      ? const Center(child: Text('Not available for this result', style: TextStyle(color: Colors.black45)))
      : Image.memory(base64Decode(s), fit: BoxFit.contain, gaplessPlayback: true);

  @override
  Widget build(BuildContext context) {
    final noLeaf = r.status == 'no_leaf_found';
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [const Text('Result'), if (r.demo) ...[const SizedBox(width: 8), const DemoBadge()]]),
        actions: [
          IconButton(tooltip: 'Copy summary', icon: const Icon(Icons.copy_all_outlined), onPressed: () => _copy(context)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        if (noLeaf) ..._noLeaf(context) else ...[
          _header(),
          const SizedBox(height: 10),
          ..._statusBanners(),
          const SizedBox(height: 10),
          _viewer(),
          if (!r.isHealthy && r.status == 'ok') ...[const SizedBox(height: 10), _severityCard()],
          const SizedBox(height: 10),
          _probabilities(),
          const SizedBox(height: 10),
          _advice(context),
        ],
        const SizedBox(height: 14),
        Text(r.disclaimer, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
    );
  }

  void _copy(BuildContext context) {
    final st = StatusStyle.of(r);
    final b = StringBuffer('TurmericCare result\n')
      ..writeln('Result: ${st.label}${r.status == 'ok' ? ' (${(r.confidence * 100).round()}% confidence)' : ''}');
    if (r.status == 'ok' && !r.isHealthy) {
      b.writeln(r.severity.isCount
          ? 'Feeding scars found: ${r.severity.lesionCount}'
          : 'Damaged leaf area (estimate): ${r.severity.percent.toStringAsFixed(1)}%');
    }
    final m = r.management;
    if (m.status == 'found') {
      for (final a in m.recommendations.take(3)) {
        b.writeln('- ${a.activeIngredient} ${a.dose} ${a.doseUnit} ${a.schedule}'.trim() + ' [${m.titleOf(a.sourceId)}, p.${a.page}]');
      }
    } else if (m.message.isNotEmpty) {
      b.writeln(m.message);
    }
    b.writeln(r.disclaimer);
    Clipboard.setData(ClipboardData(text: b.toString()));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Summary copied - paste it in WhatsApp or SMS')));
  }

  List<Widget> _noLeaf(BuildContext context) => [
        ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.file(widget.image, height: 260, fit: BoxFit.cover)),
        const SizedBox(height: 16),
        const Banner2(
            icon: Icons.search_off,
            title: 'No leaf found',
            text: 'We could not find a turmeric leaf in this photo. Place one leaf in the centre, fill the frame and try again.',
            color: kDanger),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.photo_camera), label: const Text('Retake photo')),
      ];

  Widget _header() {
    final st = StatusStyle.of(r);
    final color = r.status == 'unknown' ? kWarn : (r.isHealthy ? kLeaf : (r.disease == 'Aphids_Disease' ? kWarn : kDanger));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [st.color.withValues(alpha: 0.14), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: st.color.withValues(alpha: 0.25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Hero(
              tag: widget.heroTag ?? 'res_${widget.image.path}',
              child: Image.file(widget.image, width: 84, height: 84, fit: BoxFit.cover, cacheWidth: 252),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Align(alignment: Alignment.centerLeft, child: StatusPill(st))),
          ConfidenceRing(value: r.confidence, size: 78),
        ]),
        const SizedBox(height: 12),
        Text(r.status == 'unknown' ? 'Unknown problem' : (r.isHealthy ? 'Healthy leaf' : diseaseName(r.disease)),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color, height: 1.15)),
        if (r.status == 'unknown')
          Text('Closest class: ${diseaseName(r.disease)} (not reliable)', style: const TextStyle(fontSize: 13, color: kMuted)),
        if (r.disease == 'Aphids_Disease' && r.status != 'unknown')
          const Text('Pest not confirmed - show to an expert', style: TextStyle(fontSize: 13, color: kWarn)),
      ]),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic);
  }

  List<Widget> _statusBanners() {
    final out = <Widget>[];
    if (r.status == 'low_confidence') {
      out.add(const Banner2(
          icon: Icons.photo_camera_back_outlined,
          title: 'Not sure - please retake',
          text: 'The model is not confident. Retake the photo in daylight with the whole leaf in view.',
          color: kWarn));
    } else if (r.status == 'unknown') {
      out.add(const Banner2(
          icon: Icons.help_center_outlined,
          title: 'Unknown problem',
          text: 'This leaf does not look like leaf blotch, leaf spot, aphid-like damage or a healthy leaf. '
              'It may be another disease, a nutrient problem or sun scorch. Show it to an agriculture officer.',
          color: kWarn));
    } else if (r.status == 'uncertain_pair') {
      out.add(const Banner2(
          icon: Icons.compare_arrows,
          title: 'Leaf blotch or leaf spot?',
          text: 'These two diseases look alike when spots merge. Check the disease library or ask an expert. Advice is not shown.',
          color: kWarn));
    }
    return out.map((w) => w.animate().fadeIn(delay: 150.ms)).toList();
  }

  Widget _viewer() {
    final views = <_View, String>{
      _View.original: 'Photo',
      _View.cutout: 'Leaf',
      if (r.heatmap != null) _View.heatmap: 'Grad-CAM',
      if (r.lesion != null) _View.damage: 'Damage',
    };
    Widget body;
    switch (_view) {
      case _View.original:
        body = Image.file(widget.image, fit: BoxFit.contain);
        break;
      case _View.cutout:
        body = _b64(r.cutout);
        break;
      case _View.heatmap:
        body = Stack(fit: StackFit.expand, children: [
          _b64(r.cutout),
          Opacity(opacity: _opacity, child: _b64(r.heatmap)),
        ]);
        break;
      case _View.damage:
        body = _b64(r.lesion);
        break;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          SegmentedButton<_View>(
            showSelectedIcon: false,
            segments: views.entries.map((e) => ButtonSegment(value: e.key, label: Text(e.value))).toList(),
            selected: {_view},
            onSelectionChanged: (s) => setState(() => _view = s.first),
          ),
          const SizedBox(height: 10),
          AspectRatio(
            aspectRatio: 1,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: KeyedSubtree(key: ValueKey(_view), child: body),
            ),
          ),
          if (_view == _View.heatmap) ...[
            Row(children: [
              const Text('Heatmap', style: TextStyle(fontSize: 12)),
              Expanded(child: Slider(value: _opacity, onChanged: (v) => setState(() => _opacity = v))),
            ]),
            const Text('Red areas influenced the decision most (Grad-CAM). It is an explanation, not a damage map.',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
          if (_view == _View.damage)
            const Text('Magenta = detected damaged area (automatic estimate).', style: TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
      ),
    ).animate().fadeIn(delay: 150.ms, duration: 350.ms);
  }

  Widget _severityCard() {
    final s = r.severity;
    final note = s.note.isNotEmpty ? s.note : 'Automatic estimate of the damaged leaf area.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          if (s.isCount)
            Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: kWarn.withValues(alpha: 0.12), border: Border.all(color: kWarn, width: 3)),
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text('${s.lesionCount}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kWarn)),
                ),
              ),
            )
          else
            SeverityGauge(percent: s.percent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.isCount ? 'Feeding scars found' : 'Damaged leaf area', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(s.isCount
                  ? '${s.lesionCount} scar${s.lesionCount == 1 ? '' : 's'} on this leaf'
                  : '${s.lesionCount} damaged region${s.lesionCount == 1 ? '' : 's'}'),
              const SizedBox(height: 4),
              Text(note, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
        ]),
      ),
    ).animate().fadeIn(delay: 250.ms, duration: 350.ms);
  }

  (double, double)? get _ood {
    final o = r.raw['ood'];
    if (o is Map && o['distance'] is num && o['threshold'] is num) return ((o['distance'] as num).toDouble(), (o['threshold'] as num).toDouble());
    return null;
  }

  Widget _probabilities() {
    final entries = r.probabilities.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('All classes', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...entries.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(width: 120, child: Text(diseaseName(e.key), style: const TextStyle(fontSize: 13))),
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: e.value),
                      duration: const Duration(milliseconds: 800),
                      builder: (_, v, __) => LinearProgressIndicator(
                          value: v, minHeight: 8, borderRadius: BorderRadius.circular(4), backgroundColor: Colors.black12),
                    ),
                  ),
                  SizedBox(width: 48, child: Text('${(e.value * 100).toStringAsFixed(1)}%', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
                ]),
              )),
          if (_ood != null) ...[
            const Divider(height: 22),
            Row(children: [
              Icon(_ood!.$1 <= _ood!.$2 ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                  size: 18, color: _ood!.$1 <= _ood!.$2 ? kLeaf : kWarn),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _ood!.$1 <= _ood!.$2
                      ? 'Looks like the leaves the model was trained on'
                      : 'Unusual photo for the model (distance ${_ood!.$1.toStringAsFixed(1)} > limit ${_ood!.$2.toStringAsFixed(1)})',
                  style: const TextStyle(fontSize: 12, color: kMuted),
                ),
              ),
            ]),
          ],
        ]),
      ),
    ).animate().fadeIn(delay: 300.ms, duration: 350.ms);
  }

  Widget _advice(BuildContext context) {
    final m = r.management;
    final children = <Widget>[
      Row(children: [
        const Icon(Icons.menu_book, color: kLeaf),
        const SizedBox(width: 8),
        Text('Management advice', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 8),
    ];
    if (m.status == 'found') {
      if (m.plan != null) {
        children.add(_PlanCard(plan: m.plan!, m: m));
        children.add(const Padding(
            padding: EdgeInsets.only(top: 14, bottom: 4),
            child: Text('All options from the sources', style: TextStyle(fontWeight: FontWeight.w700))));
      }
      for (final a in m.recommendations) {
        children.add(_AdviceCard(item: a, sourceTitle: m.titleOf(a.sourceId), chemical: true));
      }
      if (m.practices.isNotEmpty) {
        children.add(const Padding(
            padding: EdgeInsets.only(top: 8, bottom: 4), child: Text('Practices', style: TextStyle(fontWeight: FontWeight.w700))));
        for (final p in m.practices) {
          children.add(_AdviceCard(item: p, sourceTitle: m.titleOf(p.sourceId), chemical: false));
        }
      }
      if (m.sourcesDiffer.isNotEmpty) {
        children.add(const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Banner2(
              icon: Icons.rule,
              title: 'Sources give different doses',
              text: 'Each source is shown separately. Follow the product label and your local agriculture officer.',
              color: kWarn),
        ));
      }
      children.add(const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Banner2(
            icon: Icons.health_and_safety_outlined,
            title: 'Safety',
            text: 'Wear gloves and a mask when spraying. Follow the product label and the waiting period before harvest.',
            color: kLeaf),
      ));
    } else {
      final text = m.message.isNotEmpty ? m.message : 'No verified advice available.';
      children.add(Banner2(
          icon: m.status == 'not_needed' ? Icons.check_circle_outline : Icons.info_outline,
          title: m.status == 'not_needed' ? 'No treatment needed' : (r.status == 'unknown' ? 'Ask an expert' : (m.status == 'withheld' ? 'Advice withheld' : 'No verified advice')),
          text: text,
          color: m.status == 'not_needed' ? kLeaf : Colors.blueGrey));
    }
    if (!r.isHealthy && r.status != 'no_leaf_found') {
      children.add(const SizedBox(height: 10));
      children.add(OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => AskScreen(
                initialQuestion: m.plan != null
                    ? 'How should ${m.plan!.label.toLowerCase()} ${diseaseName(r.disease).toLowerCase()} of turmeric be managed? About ${m.plan!.percent.toStringAsFixed(0)}% of the leaf is damaged.'
                    : 'How can ${diseaseName(r.disease).toLowerCase()} of turmeric be managed?'))),
        icon: const Icon(Icons.question_answer_outlined),
        label: const Text('Ask the documents a question'),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children).animate().fadeIn(delay: 350.ms, duration: 400.ms);
  }
}

class _AdviceCard extends StatelessWidget {
  final AdviceItem item;
  final String sourceTitle;
  final bool chemical;
  const _AdviceCard({required this.item, required this.sourceTitle, required this.chemical});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (chemical && item.activeIngredient.isNotEmpty)
            Text(item.activeIngredient[0].toUpperCase() + item.activeIngredient.substring(1),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          if (chemical && item.dose.isNotEmpty) Text('Dose: ${item.dose} ${item.doseUnit}'.trim()),
          if (item.schedule.isNotEmpty) Text('When: ${item.schedule}', style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 6),
          Text('"${item.text}"', style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13, color: Colors.black87)),
          const SizedBox(height: 8),
          if (chemical) LabelChip(item.labelClaim),
          const SizedBox(height: 6),
          SourceLine(sourceTitle, item.page),
        ]),
      ),
    );
  }
}


/// Severity-based action plan: stage, short summary and numbered steps (each step cites its source).
class _PlanCard extends StatelessWidget {
  final ActionPlan plan;
  final Management m;
  const _PlanCard({required this.plan, required this.m});
  @override
  Widget build(BuildContext context) {
    final c = plan.stage == 'early' ? kLeaf : (plan.stage == 'moderate' ? kWarn : kDanger);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c.withValues(alpha: 0.12), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(20)),
            child: Text('${plan.label} • grade ${plan.grade}/6', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${plan.percent.toStringAsFixed(1)}% of leaf damaged',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ]),
        const SizedBox(height: 10),
        const Text('What to do now', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 2),
        Text(plan.summary, style: const TextStyle(color: kMuted, fontSize: 13)),
        const SizedBox(height: 12),
        for (var i = 0; i < plan.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.withValues(alpha: 0.15), shape: BoxShape.circle),
                child: Text('${i + 1}', style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(plan.steps[i].title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(plan.steps[i].text, style: const TextStyle(fontSize: 13, height: 1.35)),
                  for (final ref in plan.steps[i].refs)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: SourceLine(m.titleOf((ref['source_id'] ?? '').toString()), (ref['page'] ?? '').toString()),
                    ),
                ]),
              ),
            ]),
          ).animate().fadeIn(delay: (120 * i).ms, duration: 300.ms).slideX(begin: 0.05, end: 0),
        Text(plan.ruleNote, style: const TextStyle(fontSize: 11, color: kMuted, fontStyle: FontStyle.italic)),
      ]),
    );
  }
}
