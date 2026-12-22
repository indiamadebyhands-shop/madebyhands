import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_back_button.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_heading.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/domain/guide_tasks.dart';
import 'package:madebyhands/features/guide/presentation/guide_task_page.dart';

/// "How to use the app" as a full screen, for buyers, creators and people who
/// have not signed in yet.
class UserGuidePage extends StatelessWidget {
  /// The role the person is using now, or null before they sign in.
  final GuideAudience? activeAudience;

  const UserGuidePage({super.key, this.activeAudience});

  @override
  Widget build(BuildContext context) => BuyerBackground(
    child: Scaffold(
      appBar: AppBar(
        leading: const BuyerBackButton(),
        title: const Text('How to use the app'),
      ),
      body: UserGuideView(
        audiences: const [GuideAudience.buyer, GuideAudience.creator],
        activeAudience: activeAudience,
      ),
    ),
  );
}

/// The guide itself: a switch between [audiences], a search box, picture
/// guides for the common jobs, and every other question below them. The admin
/// panel hosts it as one of its sections.
class UserGuideView extends StatefulWidget {
  final List<GuideAudience> audiences;
  final GuideAudience? activeAudience;

  const UserGuideView({
    super.key,
    required this.audiences,
    required this.activeAudience,
  });

  @override
  State<UserGuideView> createState() => _UserGuideViewState();
}

class _UserGuideViewState extends State<UserGuideView> {
  final _searchController = TextEditingController();
  late GuideAudience _audience =
      widget.activeAudience ?? widget.audiences.first;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _replayTour() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    tourReplays.value++;
  }

  void _openTask(GuideTask task) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => GuideTaskPage(
        task: task,
        audience: _audience,
        canOpen: _audience == widget.activeAudience,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final searching = _query.trim().isNotEmpty;
    final tasks = searchTasks(_audience, _query);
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
              hintText: 'What do you want to do?',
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
          if (tasks.isEmpty && sections.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text(
                'Nothing in this guide matches your search. Try another word.',
                textAlign: TextAlign.center,
                style: TextStyle(color: BuyerColors.body),
              ),
            ),
          if (tasks.isNotEmpty) ...[
            const SizedBox(height: 20),
            const BuyerHeading('Show me how to'),
            const SizedBox(height: 10),
            for (var i = 0; i < tasks.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _taskCard(tasks[i])),
                      const SizedBox(width: 10),
                      Expanded(
                        child: i + 1 < tasks.length
                            ? _taskCard(tasks[i + 1])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          if (!searching && _audience == widget.activeAudience)
            Card(
              child: ListTile(
                leading: const Icon(Icons.explore_outlined),
                title: const Text('Take the quick tour again'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _replayTour,
              ),
            ),
          if (sections.isNotEmpty) ...[
            const SizedBox(height: 20),
            const BuyerHeading('More questions'),
            const SizedBox(height: 10),
          ],
          for (final section in sections)
            if (searching)
              for (final topic in section.topics)
                _TopicCard(
                  key: ValueKey('${_audience.name}/${topic.title}'),
                  topic: topic,
                )
            else
              Card(
                key: ValueKey('${_audience.name}/${section.title}'),
                margin: const EdgeInsets.only(bottom: 8),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  shape: const Border(),
                  leading: Icon(section.icon, color: BuyerColors.maroon),
                  iconColor: BuyerColors.maroon,
                  collapsedIconColor: BuyerColors.maroon,
                  title: Text(
                    section.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: BuyerColors.ink,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                  children: [
                    for (final topic in section.topics)
                      _TopicCard(topic: topic),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _taskCard(GuideTask task) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => _openTask(task),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: BuyerColors.blush,
              child: Icon(task.icon, size: 21, color: BuyerColors.maroon),
            ),
            const SizedBox(height: 10),
            Text(
              task.title,
              style: const TextStyle(
                fontSize: 14,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: BuyerColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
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
