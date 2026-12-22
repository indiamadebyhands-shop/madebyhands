import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_back_button.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_heading.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';

/// "How to use the app" as a full screen, for buyers, creators and people who
/// have not signed in yet.
class UserGuidePage extends StatelessWidget {
  final GuideAudience initialAudience;

  const UserGuidePage({
    super.key,
    this.initialAudience = GuideAudience.buyer,
  });

  @override
  Widget build(BuildContext context) => BuyerBackground(
    child: Scaffold(
      appBar: AppBar(
        leading: const BuyerBackButton(),
        title: const Text('How to use the app'),
      ),
      body: UserGuideView(
        audiences: const [GuideAudience.buyer, GuideAudience.creator],
        initialAudience: initialAudience,
      ),
    ),
  );
}

/// The guide itself: a switch between [audiences], a search box, and topics
/// that open when tapped. The admin panel hosts it as one of its sections.
class UserGuideView extends StatefulWidget {
  final List<GuideAudience> audiences;
  final GuideAudience initialAudience;

  const UserGuideView({
    super.key,
    required this.audiences,
    required this.initialAudience,
  });

  @override
  State<UserGuideView> createState() => _UserGuideViewState();
}

class _UserGuideViewState extends State<UserGuideView> {
  final _searchController = TextEditingController();
  late GuideAudience _audience = widget.initialAudience;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sections = searchGuide(_audience, _query);
    return Theme(
      data: BuyerTheme.data,
      child: ListView(
        // A new list per guide, so switching starts at the top again.
        key: ValueKey(_audience),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final audience in widget.audiences)
                ChoiceChip(
                  label: Text(audience.label),
                  selected: audience == _audience,
                  showCheckmark: false,
                  selectedColor: BuyerColors.maroon,
                  backgroundColor: BuyerColors.card,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: audience == _audience
                        ? Colors.white
                        : BuyerColors.maroon,
                  ),
                  onSelected: (_) => setState(() => _audience = audience),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search the guide',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              isDense: true,
            ),
          ),
          if (sections.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text(
                'Nothing in this guide matches your search. Try another word.',
                textAlign: TextAlign.center,
                style: TextStyle(color: BuyerColors.body),
              ),
            ),
          for (final section in sections) ...[
            const SizedBox(height: 22),
            Row(
              children: [
                Icon(section.icon, size: 20, color: BuyerColors.maroonDeep),
                const SizedBox(width: 8),
                Expanded(child: BuyerHeading(section.title)),
              ],
            ),
            const SizedBox(height: 8),
            for (final topic in section.topics)
              _TopicCard(
                key: ValueKey('${_audience.name}/${section.title}/${topic.title}'),
                topic: topic,
              ),
          ],
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  final GuideTopic topic;

  const _TopicCard({super.key, required this.topic});

  @override
  Widget build(BuildContext context) {
    const bodyStyle = TextStyle(
      fontSize: 13.5,
      height: 1.5,
      color: BuyerColors.body,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: BuyerColors.maroon,
          collapsedIconColor: BuyerColors.maroon,
          title: Text(
            topic.title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: BuyerColors.ink,
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final step in topic.steps)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 7, right: 10),
                      child: Icon(
                        Icons.circle,
                        size: 6,
                        color: BuyerColors.maroon,
                      ),
                    ),
                    Expanded(child: Text(step, style: bodyStyle)),
                  ],
                ),
              ),
            if (topic.note != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: BuyerColors.sand,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(topic.note!, style: bodyStyle),
              ),
          ],
        ),
      ),
    );
  }
}
