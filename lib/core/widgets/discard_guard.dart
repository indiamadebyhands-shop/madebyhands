import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';

/// Asks before throwing away what the person typed. True means discard it.
Future<bool> confirmDiscard(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Theme(
        data: BuyerTheme.data,
        child: AlertDialog(
          title: const Text('Discard changes?'),
          content: const Text('Your changes are not saved yet.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Discard'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep editing'),
            ),
          ],
        ),
      ),
    ) ??
    false;

/// Wraps a form, so that back, the back gesture or a tap outside a sheet asks
/// before unsaved changes are lost. Code that closes the page itself with
/// `Navigator.pop`, such as after saving, is not stopped.
class DiscardGuard extends StatefulWidget {
  /// Whether anything would be lost by leaving now.
  final bool Function() hasChanges;

  /// While true the page cannot be left, because it is being saved.
  final bool Function()? isBusy;
  final Widget child;

  const DiscardGuard({
    super.key,
    required this.hasChanges,
    this.isBusy,
    required this.child,
  });

  static final _open = <_DiscardGuardState>[];

  /// Runs [leave] for links that close every page at once, such as the menu of
  /// the website, asking first when an open form has unsaved changes.
  static void leave(BuildContext context, VoidCallback leave) {
    if (_open.any((guard) => guard._isBusy)) return;
    if (!_open.any((guard) => guard.widget.hasChanges())) return leave();
    confirmDiscard(context).then((discard) {
      if (discard) leave();
    });
  }

  @override
  State<DiscardGuard> createState() => _DiscardGuardState();
}

class _DiscardGuardState extends State<DiscardGuard> {
  bool get _isBusy => widget.isBusy?.call() ?? false;

  @override
  void initState() {
    super.initState();
    DiscardGuard._open.add(this);
  }

  @override
  void dispose() {
    DiscardGuard._open.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop || _isBusy) return;
      final navigator = Navigator.of(context);
      if (widget.hasChanges() && !await confirmDiscard(context)) return;
      if (mounted) navigator.pop(result);
    },
    child: widget.child,
  );
}

/// Closes a sheet the way back does, so a [DiscardGuard] around it can ask.
class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Close',
    icon: const Icon(Icons.close),
    onPressed: () => Navigator.maybePop(context),
  );
}
