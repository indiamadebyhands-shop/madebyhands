import 'package:flutter/material.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_heading.dart';
import 'package:madebyhands/features/safety/domain/content_report.dart';
import 'package:madebyhands/features/safety/domain/safety_repository.dart';
import 'package:madebyhands/init_dependencies.dart';

void _showMessage(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// The three-dot menu on a review or storefront: report it, or block the
/// person behind it.
class SafetyMenu extends StatelessWidget {
  final ReportTarget target;

  /// Name used on the "Block" button.
  final String personName;

  /// Runs after the person has been blocked.
  final VoidCallback? onBlocked;

  const SafetyMenu({
    super.key,
    required this.target,
    required this.personName,
    this.onBlocked,
  });

  Future<void> _block(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Block $personName?'),
        content: const Text(
          'You will no longer see their products, store or reviews, and their '
          'items leave your cart. They are not told. Orders you already '
          'placed carry on as normal.\n\n'
          'You can unblock them in Account settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await serviceLocator<SafetyRepository>().block(
        BlockedPerson(uid: target.reportedUserId, name: personName),
      );
      _showMessage(messenger, '$personName is blocked.');
      onBlocked?.call();
    } catch (error) {
      _showMessage(
        messenger,
        'Could not block them: ${friendlyErrorMessage(error)}',
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<bool>(
    tooltip: 'Report or block',
    icon: const Icon(Icons.more_vert, size: 20, color: BuyerColors.maroon),
    onSelected: (report) =>
        report ? showReportSheet(context, target) : _block(context),
    itemBuilder: (_) => [
      PopupMenuItem(
        value: true,
        child: Text('Report ${target.kind.label.toLowerCase()}'),
      ),
      PopupMenuItem(value: false, child: Text('Block $personName')),
    ],
  );
}

/// Asks what is wrong with [target] and sends it to the admin team.
Future<void> showReportSheet(BuildContext context, ReportTarget target) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ReportSheet(target: target, messenger: messenger),
  );
}

class _ReportSheet extends StatefulWidget {
  final ReportTarget target;
  final ScaffoldMessengerState messenger;

  const _ReportSheet({required this.target, required this.messenger});

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _details = TextEditingController();
  String? _reason;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await serviceLocator<SafetyRepository>().submitReport(
        target: widget.target,
        reason: _reason!,
        details: _details.text,
      );
      if (mounted) Navigator.pop(context);
      _showMessage(
        widget.messenger,
        'Thank you. Our team will check this report.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'Could not send the report: ${friendlyErrorMessage(error)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      20 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BuyerHeading('Report ${widget.target.kind.label.toLowerCase()}'),
        const SizedBox(height: 4),
        Text(
          widget.target.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: BuyerColors.body),
        ),
        const SizedBox(height: 8),
        RadioGroup<String>(
          groupValue: _reason,
          onChanged: (value) => setState(() => _reason = value),
          child: Column(
            children: [
              for (final reason in reportReasons)
                RadioListTile<String>(
                  value: reason,
                  title: Text(reason),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _details,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Tell us more (optional)',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _reason == null || _sending ? null : _send,
            child: Text(_sending ? 'Sending…' : 'Send report'),
          ),
        ),
      ],
    ),
  );
}
