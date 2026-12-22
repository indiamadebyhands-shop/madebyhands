import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_back_button.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/domain/guide_tasks.dart';
import 'package:madebyhands/features/guide/presentation/phone_sketch.dart';

/// One picture guide: swipe or tap "Next" through its steps.
class GuideTaskPage extends StatefulWidget {
  final GuideTask task;
  final GuideAudience audience;

  /// Whether the person is signed in as the role this task belongs to, so
  /// "Take me there" can open the screen.
  final bool canOpen;

  const GuideTaskPage({
    super.key,
    required this.task,
    required this.audience,
    required this.canOpen,
  });

  @override
  State<GuideTaskPage> createState() => _GuideTaskPageState();
}

class _GuideTaskPageState extends State<GuideTaskPage> {
  final _controller = PageController();
  int _step = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int step) => _controller.animateToPage(
    step,
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOut,
  );

  void _takeMeThere() {
    // Back to the dashboard first: it is what opens the screen.
    Navigator.of(context).popUntil((route) => route.isFirst);
    guideRequests.value = widget.task.destination;
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.task.steps;
    final isLast = _step == steps.length - 1;
    final showOpen =
        isLast && widget.canOpen && widget.task.destination != null;
    return BuyerBackground(
      child: Scaffold(
        appBar: AppBar(
          leading: const BuyerBackButton(),
          title: Text(widget.task.title),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: steps.length,
                  onPageChanged: (step) => setState(() => _step = step),
                  itemBuilder: (context, index) => Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 400,
                            child: FittedBox(
                              child: PhoneSketch(
                                sketch: steps[index].sketch,
                                audience: widget.audience,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Text(
                              steps[index].text,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15.5,
                                height: 1.45,
                                fontWeight: FontWeight.w600,
                                color: BuyerColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                'Step ${_step + 1} of ${steps.length}',
                style: const TextStyle(fontSize: 12.5, color: BuyerColors.body),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: showOpen
                            ? () => Navigator.of(context).pop()
                            : _step == 0
                            ? null
                            : () => _go(_step - 1),
                        child: Text(showOpen ? 'Done' : 'Back'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: showOpen
                            ? _takeMeThere
                            : isLast
                            ? () => Navigator.of(context).pop()
                            : () => _go(_step + 1),
                        child: Text(
                          showOpen
                              ? 'Take me there'
                              : isLast
                              ? 'Done'
                              : 'Next',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
