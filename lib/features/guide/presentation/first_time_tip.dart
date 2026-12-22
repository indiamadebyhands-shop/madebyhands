import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';

/// A short tip shown at the top of a screen until "Got it" is tapped. It
/// never comes back on this device after that.
class FirstTimeTip extends StatefulWidget {
  final String id;
  final String text;
  final EdgeInsets margin;

  const FirstTimeTip({
    super.key,
    required this.id,
    required this.text,
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  @override
  State<FirstTimeTip> createState() => _FirstTimeTipState();
}

class _FirstTimeTipState extends State<FirstTimeTip> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    GuideMemory.isSeen(widget.id).then((seen) {
      if (mounted && !seen) setState(() => _visible = true);
    });
  }

  void _dismiss() {
    GuideMemory.markSeen(widget.id);
    setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Container(
      margin: widget.margin,
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 4),
      decoration: BoxDecoration(
        color: BuyerColors.sand,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BuyerColors.gold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lightbulb_outline,
                size: 20,
                color: BuyerColors.maroon,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    widget.text,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: BuyerColors.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: _dismiss,
            style: TextButton.styleFrom(foregroundColor: BuyerColors.maroon),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
