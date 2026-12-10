import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'ask_screen.dart';

/// Short disease descriptions. Each entry names where it comes from.
/// Keep these in line with the verified sources used by the backend.
class _Disease {
  final String name, pathogen, symptoms, source;
  final Color color;
  final IconData icon;
  final String? caution;
  const _Disease(this.name, this.pathogen, this.symptoms, this.source, this.color, this.icon, {this.caution});
}

const _diseases = [
  _Disease(
    'Leaf blotch',
    'Fungus: Taphrina maculans',
    'Many small, pale yellow to brown spots on both sides of the leaf, often in rows between the veins. '
        'Spots can merge and the leaf turns reddish brown and dries.',
    'TNAU Agritech Portal, turmeric diseases; ICAR-IISR Good Agricultural Practices, p. 26',
    kDanger,
    Icons.blur_on,
  ),
  _Disease(
    'Leaf spot',
    'Fungus: Colletotrichum capsici',
    'Large oval or irregular brown spots with a grey-white centre, often with a yellow halo. '
        'Spots can join and dry out large parts of the leaf.',
    'TNAU Agritech Portal, turmeric diseases; ICAR-IISR Good Agricultural Practices, p. 26',
    kDanger,
    Icons.circle_outlined,
  ),
  _Disease(
    'Aphid-like damage',
    'Pest: not confirmed in the dataset',
    'The dataset calls this class "aphids". The sources used do not describe aphids as a major turmeric pest, '
        'so the app only reports the visible damage.',
    'Dataset label; no turmeric-specific source found',
    kWarn,
    Icons.bug_report_outlined,
    caution: 'Show the plant to an agriculture officer to confirm the pest before spraying.',
  ),
  _Disease(
    'Healthy leaf',
    '-',
    'Uniform green colour, no spots, no yellowing, no dry patches.',
    'Dataset label',
    kLeaf,
    Icons.eco_outlined,
  ),
];

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Disease library')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ..._diseases.asMap().entries.map((e) {
          final d = e.value;
          return Card(
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: CircleAvatar(backgroundColor: d.color.withValues(alpha: 0.12), child: Icon(d.icon, color: d.color)),
                title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(d.pathogen, style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.symptoms, style: const TextStyle(height: 1.4)),
                  if (d.caution != null) ...[
                    const SizedBox(height: 10),
                    Banner2(icon: Icons.warning_amber, title: 'Caution', text: d.caution!, color: kWarn),
                  ],
                  const SizedBox(height: 10),
                  SourceLine(d.source, ''),
                  if (d.name != 'Healthy leaf') ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        icon: const Icon(Icons.question_answer_outlined, size: 18),
                        label: const Text('Ask about management'),
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => AskScreen(initialQuestion: 'How can ${d.name.toLowerCase()} of turmeric be managed?'))),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ).animate().fadeIn(delay: (80 * e.key).ms, duration: 300.ms).slideY(begin: 0.05, end: 0);
        }),
        const SizedBox(height: 8),
        const Banner2(
          icon: Icons.compare_arrows,
          title: 'Blotch vs spot',
          text: 'Blotch = many small spots. Leaf spot = fewer, larger spots with a pale centre. When spots merge they can look alike, so the app may ask you to check.',
          color: Colors.blueGrey,
        ),
      ]),
    );
  }
}
