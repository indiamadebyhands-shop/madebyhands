import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/core/widgets/list_search_field.dart';
import 'package:madebyhands/features/admin/domain/entities/admin_log_entry.dart';
import 'package:madebyhands/features/admin/domain/repositories/admin_log_repository.dart';
import 'package:madebyhands/features/admin/presentation/bloc/admin_cubit.dart';
import 'package:madebyhands/features/safety/domain/content_report.dart';
import 'package:madebyhands/features/safety/domain/safety_repository.dart';
import 'package:madebyhands/init_dependencies.dart';

/// What people have reported, open reports first.
class AdminReportsView extends StatefulWidget {
  const AdminReportsView({super.key});

  @override
  State<AdminReportsView> createState() => _AdminReportsViewState();
}

class _AdminReportsViewState extends State<AdminReportsView> {
  final _repository = serviceLocator<SafetyRepository>();
  late final Stream<List<ContentReport>> _reports = _repository.watchReports();
  final Set<String> _busy = {};
  String _query = '';

  Future<void> _run(
    ContentReport report,
    Future<void> Function() action, {
    required String done,
    required String logAction,
    required String logSummary,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy.add(report.id));
    String message = done;
    try {
      await action();
      serviceLocator<AdminLogRepository>().log(
        category: report.target.kind == ReportKind.creator
            ? AdminLogCategory.user
            : AdminLogCategory.product,
        action: logAction,
        summary: logSummary,
        targetId: report.id,
      );
    } catch (error) {
      message = friendlyErrorMessage(error);
    }
    if (mounted) setState(() => _busy.remove(report.id));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _removeReview(ContentReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this review?'),
        content: const Text('It is deleted for everyone and cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      report,
      () => _repository.removeReview(report),
      done: 'Review removed.',
      logAction: 'review.removed',
      logSummary: 'Removed a reported review: ${report.target.title}.',
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ContentReport>>(
    stream: _reports,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Text(
            'Could not load reports: '
            '${friendlyErrorMessage(snapshot.error!)}',
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
      }
      final matching = snapshot.data!
          .where(
            (report) => matchesSearch(_query, [
              report.target.title,
              report.target.excerpt,
              report.reason,
              report.details,
              report.reporterName,
            ]),
          )
          .toList();
      final shown = [
        ...matching.where((report) => report.isOpen),
        ...matching.where((report) => !report.isOpen),
      ];
      return Column(
        children: [
          ListSearchField(
            hint: 'Search reports',
            onChanged: (value) => setState(() => _query = value),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(
                      snapshot.data!.isEmpty
                          ? 'Nothing has been reported.'
                          : 'No reports match your search.',
                      style: const TextStyle(color: AppColors.mutedText),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) => _card(shown[index]),
                  ),
          ),
        ],
      );
    },
  );

  /// The theme's buttons fill the row; these sit side by side.
  static const _buttonSize = Size(0, 42);

  Widget _card(ContentReport report) {
    final target = report.target;
    final busy = _busy.contains(report.id);
    final isProduct = target.kind == ReportKind.product;
    final date = report.createdAt;
    const muted = TextStyle(color: AppColors.mutedText, fontSize: 12);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${target.kind.label} · ${report.reason}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  report.isOpen ? 'Open' : 'Resolved',
                  style: TextStyle(
                    color: report.isOpen
                        ? Colors.orange.shade800
                        : Colors.green.shade700,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              target.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            if (target.excerpt.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('"${target.excerpt}"'),
            ],
            if (report.details.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Note: ${report.details}'),
            ],
            const SizedBox(height: 6),
            Text(
              [
                'Reported by '
                    '${report.reporterName.isEmpty ? 'a user' : report.reporterName}',
                if (date != null) DateFormat('dd MMM yyyy').format(date),
              ].join(' · '),
              style: muted,
            ),
            if (report.isOpen) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (target.kind == ReportKind.review)
                    OutlinedButton(
                      onPressed: busy ? null : () => _removeReview(report),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        minimumSize: _buttonSize,
                      ),
                      child: const Text('Remove review'),
                    ),
                  // Taking a product off sale and warning or suspending
                  // someone already have their own screens.
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: _buttonSize),
                    onPressed: () => context.read<AdminCubit>().changePage(
                      isProduct ? 2 : 5,
                    ),
                    child: Text(isProduct ? 'Open Products' : 'Open Users'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: _buttonSize),
                    onPressed: busy
                        ? null
                        : () => _run(
                            report,
                            () => _repository.resolveReport(report.id),
                            done: 'Report marked as resolved.',
                            logAction: 'report.resolved',
                            logSummary:
                                'Resolved a report about ${target.title}.',
                          ),
                    child: const Text('Mark as resolved'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
