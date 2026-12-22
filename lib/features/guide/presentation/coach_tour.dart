import 'dart:async';

import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';

/// One stop of the first-time tour. Without a [target] the text is shown in
/// the middle of the screen.
class TourStop {
  final GlobalKey? target;
  final String title;
  final String text;

  const TourStop(this.title, this.text, {this.target});
}

/// Wraps a dashboard and runs its tour: by itself the first time the
/// dashboard is seen on this device, and again whenever [tourReplays] changes.
class TourHost extends StatefulWidget {
  final String id;
  final List<TourStop> stops;

  /// Brings the dashboard to the tab the tour talks about.
  final VoidCallback onBeforeStart;
  final Widget child;

  const TourHost({
    super.key,
    required this.id,
    required this.stops,
    required this.onBeforeStart,
    required this.child,
  });

  @override
  State<TourHost> createState() => _TourHostState();
}

class _TourHostState extends State<TourHost> {
  Timer? _autoStart;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    tourReplays.addListener(_start);
    GuideMemory.isSeen(widget.id).then((seen) {
      if (!mounted || seen) return;
      // Let the first screen settle, so people see it before it dims.
      _autoStart = Timer(const Duration(milliseconds: 700), () {
        // Something else is open (a shared product, a warning): try again
        // the next time the app starts.
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _start();
      });
    });
  }

  @override
  void dispose() {
    _autoStart?.cancel();
    tourReplays.removeListener(_start);
    super.dispose();
  }

  void _start() {
    if (_running) return;
    _running = true;
    _autoStart?.cancel();
    GuideMemory.markSeen(widget.id);
    widget.onBeforeStart();
    WidgetsBinding.instance
      ..addPostFrameCallback((_) async {
        if (mounted) {
          await Navigator.of(context).push(
            PageRouteBuilder<void>(
              opaque: false,
              transitionDuration: const Duration(milliseconds: 200),
              reverseTransitionDuration: const Duration(milliseconds: 150),
              pageBuilder: (_, _, _) => _CoachTour(stops: widget.stops),
              transitionsBuilder: (_, animation, _, child) =>
                  FadeTransition(opacity: animation, child: child),
            ),
          );
        }
        _running = false;
      })
      ..ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _CoachTour extends StatefulWidget {
  final List<TourStop> stops;

  const _CoachTour({required this.stops});

  @override
  State<_CoachTour> createState() => _CoachTourState();
}

class _CoachTourState extends State<_CoachTour> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The screen turned or resized: measure again once it has been laid out.
  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  Rect? _targetRect(Size screen) {
    final box = widget.stops[_index].target?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    return (Offset.zero & screen).overlaps(rect) ? rect.inflate(5) : null;
  }

  void _next() {
    if (_index == widget.stops.length - 1) {
      Navigator.of(context).pop();
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final hole = _targetRect(screen);
    // The bubble goes wherever there is more room, above or below.
    final below = hole != null && hole.center.dy < screen.height / 2;
    final bubble = Center(
      heightFactor: hole == null ? null : 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: _bubble(),
      ),
    );
    return Theme(
      data: BuyerTheme.data,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: _next,
                child: CustomPaint(painter: _ScrimPainter(hole)),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              top: hole == null
                  ? safe.top + 12
                  : below
                  ? hole.bottom + 14
                  : safe.top + 12,
              bottom: hole == null
                  ? safe.bottom + 12
                  : below
                  ? safe.bottom + 12
                  : screen.height - hole.top + 14,
              child: Align(
                alignment: hole == null
                    ? Alignment.center
                    : below
                    ? Alignment.topCenter
                    : Alignment.bottomCenter,
                child: bubble,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble() {
    final stop = widget.stops[_index];
    final isLast = _index == widget.stops.length - 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 14, 10),
      decoration: BoxDecoration(
        color: BuyerColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BuyerColors.gold),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              stop.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: BuyerColors.maroonDeep,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              stop.text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: BuyerColors.body,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  if (!isLast)
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Skip'),
                    ),
                  Text(
                    '${_index + 1} of ${widget.stops.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: BuyerColors.muted,
                    ),
                  ),
                  FilledButton(
                    onPressed: _next,
                    child: Text(
                      _index == 0
                          ? 'Show me'
                          : isLast
                          ? 'Done'
                          : 'Next',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScrimPainter extends CustomPainter {
  final Rect? hole;

  const _ScrimPainter(this.hole);

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Paint()..color = const Color(0xC7201010);
    final hole = this.hole;
    if (hole == null) {
      canvas.drawRect(Offset.zero & size, scrim);
      return;
    }
    final window = RRect.fromRectAndRadius(hole, const Radius.circular(16));
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRRect(window),
        scrim,
      )
      ..drawRRect(
        window,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = BuyerColors.star,
      );
  }

  @override
  bool shouldRepaint(_ScrimPainter oldDelegate) => oldDelegate.hole != hole;
}
