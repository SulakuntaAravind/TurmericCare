// Data models matching the TurmericCare backend JSON.

const diseaseNames = {
  'Aphids_Disease': 'Aphid-like damage',
  'Blotch': 'Leaf blotch',
  'Healthy_Leaf': 'Healthy leaf',
  'Leaf_Spot': 'Leaf spot',
};

String diseaseName(String? key) => diseaseNames[key] ?? (key ?? 'Unknown');

double _d(dynamic v) => v == null ? 0.0 : (v as num).toDouble();
int _i(dynamic v) => v == null ? 0 : (v as num).toInt();
String _s(dynamic v) => v == null ? '' : v.toString();

class Severity {
  final double percent;
  final int lesionCount;
  final String note;
  final String measure; // 'area' (Blotch / Leaf Spot) or 'scar_count' (aphid damage)
  Severity(this.percent, this.lesionCount, this.note, [this.measure = 'area']);
  bool get isCount => measure == 'scar_count';
  factory Severity.fromJson(Map<String, dynamic>? j) =>
      Severity(_d(j?['percent']), _i(j?['lesion_count']), _s(j?['note']), (j?['measure'] ?? 'area').toString());
}

class AdviceItem {
  final String text, activeIngredient, dose, doseUnit, schedule, sourceId, page, labelClaim, notes, type;
  AdviceItem(this.text, this.activeIngredient, this.dose, this.doseUnit, this.schedule, this.sourceId, this.page,
      this.labelClaim, this.notes, this.type);
  factory AdviceItem.fromJson(Map<String, dynamic> j) => AdviceItem(
        _s(j['text']), _s(j['active_ingredient']), _s(j['dose']), _s(j['dose_unit']), _s(j['schedule']),
        _s(j['source_id']), _s(j['page']), _s(j['label_claim']), _s(j['notes']), _s(j['type']));
}

class SourceRef {
  final String id, title, publisher, year, url;
  SourceRef(this.id, this.title, this.publisher, this.year, this.url);
  factory SourceRef.fromJson(Map<String, dynamic> j) =>
      SourceRef(_s(j['source_id']), _s(j['title']), _s(j['publisher']), _s(j['year_edition']), _s(j['url']));
}

class PlanStep {
  final String title, text;
  final List<Map<String, dynamic>> refs;
  PlanStep(this.title, this.text, this.refs);
}

/// Severity-based action plan from the server (stage cut-offs are TurmericCare's own rule).
class ActionPlan {
  final String stage, label, summary, ruleNote;
  final double percent;
  final int grade; // 0-6 leaf-area scale
  final List<PlanStep> steps;
  ActionPlan(this.stage, this.label, this.summary, this.ruleNote, this.percent, this.steps, [this.grade = 0]);
  static ActionPlan? fromJson(dynamic j) {
    if (j is! Map) return null;
    final steps = ((j['steps'] as List?) ?? []).whereType<Map>().map((e) => PlanStep(
          (e['title'] ?? '').toString(),
          (e['text'] ?? '').toString(),
          ((e['refs'] as List?) ?? []).whereType<Map>().map((r) => Map<String, dynamic>.from(r)).toList(),
        ));
    return ActionPlan((j['stage'] ?? '').toString(), (j['label'] ?? '').toString(), (j['summary'] ?? '').toString(),
        (j['rule_note'] ?? '').toString(), (j['percent'] is num) ? (j['percent'] as num).toDouble() : 0.0, steps.toList(),
        (j['grade'] is num) ? (j['grade'] as num).toInt() : 0);
  }
}

class Management {
  final String status, message;
  final List<AdviceItem> recommendations, practices;
  final List<SourceRef> sources;
  final List<dynamic> sourcesDiffer;
  final ActionPlan? plan;
  Management(this.status, this.message, this.recommendations, this.practices, this.sources, this.sourcesDiffer, [this.plan]);
  factory Management.fromJson(Map<String, dynamic>? j) {
    List<Map<String, dynamic>> list(String k) =>
        ((j?[k] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    return Management(
      _s(j?['status']),
      _s(j?['message']),
      list('recommendations').map(AdviceItem.fromJson).toList(),
      list('practices').map(AdviceItem.fromJson).toList(),
      list('sources').map(SourceRef.fromJson).toList(),
      (j?['sources_differ'] as List?) ?? [],
      ActionPlan.fromJson(j?['plan']),
    );
  }
  String titleOf(String id) {
    for (final s in sources) {
      if (s.id == id) return s.title;
    }
    return id;
  }
}

class AnalysisResult {
  final String status; // ok | low_confidence | uncertain_pair | unknown | no_leaf_found
  final String? disease;
  final double confidence;
  final Map<String, double> probabilities;
  final Severity severity;
  final String? cutout, heatmap, lesion; // base64 JPEG
  final Management management;
  final String disclaimer;
  final bool demo;
  final Map<String, dynamic> raw;

  AnalysisResult({
    required this.status,
    required this.disease,
    required this.confidence,
    required this.probabilities,
    required this.severity,
    required this.cutout,
    required this.heatmap,
    required this.lesion,
    required this.management,
    required this.disclaimer,
    required this.demo,
    required this.raw,
  });

  bool get isHealthy => disease == 'Healthy_Leaf';

  factory AnalysisResult.fromJson(Map<String, dynamic> j) {
    final probs = <String, double>{};
    ((j['probabilities'] as Map?) ?? {}).forEach((k, v) => probs[k.toString()] = _d(v));
    final imgs = Map<String, dynamic>.from((j['images'] as Map?) ?? {});
    return AnalysisResult(
      status: _s(j['status']),
      disease: j['disease']?.toString(),
      confidence: _d(j['confidence']),
      probabilities: probs,
      severity: Severity.fromJson(j['severity'] == null ? null : Map<String, dynamic>.from(j['severity'])),
      cutout: imgs['cutout']?.toString(),
      heatmap: imgs['heatmap']?.toString(),
      lesion: imgs['lesion']?.toString(),
      management: Management.fromJson(j['management'] == null ? null : Map<String, dynamic>.from(j['management'])),
      disclaimer: _s(j['disclaimer']),
      demo: j['demo'] == true,
      raw: j,
    );
  }
}

class AskItem {
  final String statement, quote, sourceId, sourceTitle, labelClaim, labelNote;
  final int page;
  AskItem(this.statement, this.quote, this.sourceId, this.sourceTitle, this.page, this.labelClaim, this.labelNote);
  factory AskItem.fromJson(Map<String, dynamic> j) => AskItem(_s(j['statement']), _s(j['quote']), _s(j['source_id']),
      _s(j['source_title']), _i(j['page']), _s(j['label_claim']), _s(j['label_note']));
}

class AskResult {
  final String status, message, disclaimer;
  final List<AskItem> items;
  AskResult(this.status, this.message, this.disclaimer, this.items);
  factory AskResult.fromJson(Map<String, dynamic> j) => AskResult(
        _s(j['status']),
        _s(j['message']),
        _s(j['disclaimer']),
        ((j['items'] as List?) ?? []).whereType<Map>().map((e) => AskItem.fromJson(Map<String, dynamic>.from(e))).toList(),
      );
}
