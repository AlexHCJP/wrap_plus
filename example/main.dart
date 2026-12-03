import 'package:flutter/widgets.dart';
import 'package:wrap_plus/wrap_plus.dart';

void main() => runApp(const ExampleApp());

/// Shows every sample in a scrollable list.
class ExampleApp extends StatelessWidget {
  /// Creates the example app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF6366F1),
    textStyle: const TextStyle(color: Color(0xFF111827), fontSize: 14),
    builder: (context, _) => ColoredBox(
      color: const Color(0xFFF3F4F6),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            SampleCard(title: 'Interests', child: InterestsSample()),
            SampleCard(title: 'Show all', child: ShowAllSample()),
            SampleCard(title: 'Wrap vs WrapPlus', child: ComparisonSample()),
            SampleCard(title: 'Avatars', child: AvatarsSample()),
          ],
        ),
      ),
    ),
  );
}

/// A titled white card around a sample.
class SampleCard extends StatelessWidget {
  /// Creates a card with [title] above [child].
  const SampleCard({required this.title, required this.child, super.key});

  /// The card title.
  final String title;

  /// The sample.
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    ),
  );
}

/// A small grey caption above a sample row.
class Caption extends StatelessWidget {
  /// Creates a caption.
  const Caption(this.text, {super.key});

  /// The caption text.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
    ),
  );
}

const _interests = [
  'Psychology',
  'Philosophy',
  'History',
  'Art',
  'Neuroscience',
  'Music',
  'Economics',
  'Literature',
  'Space',
  'Design',
  'Biology',
  'Travel',
];

/// Interest chips with a "..." chip, limited to one and two lines.
class InterestsSample extends StatelessWidget {
  /// Creates the interests sample.
  const InterestsSample({super.key});

  Widget _chips(int? maxLines) => WrapPlus(
    spacing: 4,
    runSpacing: 4,
    maxLines: maxLines,
    overflowWidget: const InterestChip('...'),
    children: [for (final interest in _interests) InterestChip(interest)],
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Caption('maxLines: 1'),
      _chips(1),
      const Caption('maxLines: 2'),
      _chips(2),
      const Caption('maxLines: null'),
      _chips(null),
    ],
  );
}

/// A lime chip with one sharp corner.
class InterestChip extends StatelessWidget {
  /// Creates a chip with [label].
  const InterestChip(this.label, {super.key});

  /// The chip text.
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFFDAF780),
      border: Border.all(color: const Color(0xFFD3EF7C)),
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(4),
        bottomLeft: Radius.circular(16),
        bottomRight: Radius.circular(16),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          height: 18 / 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

const _tags = [
  '#flutter',
  '#dart',
  '#layout',
  '#widgets',
  '#rendering',
  '#animation',
  '#testing',
  '#performance',
  '#accessibility',
  '#packages',
  '#web',
];

/// Tags collapsed to two lines with a "Show all" button that expands them.
class ShowAllSample extends StatefulWidget {
  /// Creates the show-all sample.
  const ShowAllSample({super.key});

  @override
  State<ShowAllSample> createState() => _ShowAllSampleState();
}

class _ShowAllSampleState extends State<ShowAllSample> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => WrapPlus(
    spacing: 6,
    runSpacing: 6,
    maxLines: _expanded ? null : 2,
    overflowWidget: GestureDetector(
      onTap: () => setState(() => _expanded = true),
      child: const Tag('Show all', accent: true),
    ),
    children: [for (final tag in _tags) Tag(tag)],
  );
}

/// A rounded tag; [accent] paints it as a button.
class Tag extends StatelessWidget {
  /// Creates a tag with [label].
  const Tag(this.label, {super.key, this.accent = false});

  /// The tag text.
  final String label;

  /// Whether to use the accent colors.
  final bool accent;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: accent ? const Color(0xFF6366F1) : const Color(0xFFE0E7FF),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: accent ? const Color(0xFFFFFFFF) : const Color(0xFF312E81),
        ),
      ),
    ),
  );
}

/// The same tags in a plain [Wrap] and in a [WrapPlus] with `maxLines: 2`.
class ComparisonSample extends StatelessWidget {
  /// Creates the comparison sample.
  const ComparisonSample({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Caption('Wrap'),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [for (final tag in _tags) Tag(tag)],
      ),
      const Caption('WrapPlus(maxLines: 2)'),
      WrapPlus(
        spacing: 6,
        runSpacing: 6,
        maxLines: 2,
        overflowWidget: const Tag('...', accent: true),
        children: [for (final tag in _tags) Tag(tag)],
      ),
    ],
  );
}

const _people = [
  ('AB', Color(0xFFF59E0B)),
  ('KM', Color(0xFF10B981)),
  ('JS', Color(0xFF3B82F6)),
  ('LT', Color(0xFFEF4444)),
  ('OP', Color(0xFF8B5CF6)),
  ('DR', Color(0xFFEC4899)),
  ('NV', Color(0xFF14B8A6)),
  ('EH', Color(0xFFF97316)),
  ('YG', Color(0xFF6366F1)),
  ('WC', Color(0xFF84CC16)),
  ('RS', Color(0xFF0EA5E9)),
  ('MF', Color(0xFFD946EF)),
];

/// A single centered line of avatars that ends with a "+" circle.
class AvatarsSample extends StatelessWidget {
  /// Creates the avatars sample.
  const AvatarsSample({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: WrapPlus(
      alignment: WrapAlignment.center,
      spacing: 8,
      maxLines: 1,
      overflowWidget: const Avatar('+', Color(0xFF9CA3AF)),
      children: [
        for (final (initials, color) in _people) Avatar(initials, color),
      ],
    ),
  );
}

/// A colored circle with initials.
class Avatar extends StatelessWidget {
  /// Creates an avatar.
  const Avatar(this.initials, this.color, {super.key});

  /// The text inside the circle.
  final String initials;

  /// The circle color.
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Text(
      initials,
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
