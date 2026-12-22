import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:madebyhands/features/admin/presentation/widgets/admin_stat_grid.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/admin/domain/entities/visitor_stats.dart';
import 'package:madebyhands/features/admin/presentation/widgets/admin_stat_card.dart';

/// "How many people visit us" block on the admin Overview.
class VisitorStatsSection extends StatefulWidget {
  const VisitorStatsSection({super.key});

  /// Says why the numbers are missing, so the fix is obvious.
  @visibleForTesting
  static String loadErrorMessage(Object error) {
    final code = error is FirebaseException ? error.code : '';
    return switch (code) {
      'permission-denied' =>
        'Visitor numbers are blocked by the Firestore rules. Deploy the latest '
            'rules (firebase deploy --only firestore:rules) and reopen this page.',
      'unavailable' =>
        'Visitor numbers could not be loaded. Check your internet connection.',
      '' => 'Visitor numbers could not be loaded.',
      _ => 'Visitor numbers could not be loaded ($code).',
    };
  }

  @override
  State<VisitorStatsSection> createState() => _VisitorStatsSectionState();
}

class _VisitorStatsSectionState extends State<VisitorStatsSection> {
  final Stream<DocumentSnapshot<Map<String, dynamic>>> _total =
      FirebaseFirestore.instance
          .collection('site_stats')
          .doc('total')
          .snapshots();
  // Day documents are named YYYY-MM-DD, so an ascending range on the id
  // selects the last 30 days without needing any Firestore index.
  final Stream<QuerySnapshot<Map<String, dynamic>>> _daily = FirebaseFirestore
      .instance
      .collection('site_stats_daily')
      .where(
        FieldPath.documentId,
        isGreaterThanOrEqualTo: VisitorStats.dayKey(
          DateTime.now().subtract(const Duration(days: 29)),
        ),
      )
      .snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _total,
      builder: (context, totalSnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _daily,
          builder: (context, dailySnapshot) {
            final error = totalSnapshot.error ?? dailySnapshot.error;
            if (error != null) {
              return Text(
                VisitorStatsSection.loadErrorMessage(error),
                style: const TextStyle(color: AppColors.mutedText),
              );
            }
            final stats = VisitorStats.from(
              total: totalSnapshot.data?.data(),
              daily: {
                for (final doc in dailySnapshot.data?.docs ?? const [])
                  doc.id: doc.data(),
              },
              now: DateTime.now(),
            );
            final platforms = stats.platformsLast30Days.entries
                .where((entry) => entry.value > 0)
                .map((entry) => '${_platformLabel(entry.key)} ${entry.value}')
                .join(' · ');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Visitors',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                AdminStatGrid(
                  children: [
                    AdminStatCard(
                      title: 'People who ever visited',
                      value: '${stats.totalVisitors}',
                      icon: Icons.groups,
                      color: Colors.indigo,
                    ),
                    AdminStatCard(
                      title: 'Visitors today (${stats.newToday} new)',
                      value: '${stats.today}',
                      icon: Icons.today,
                      color: AppColors.accent,
                    ),
                    AdminStatCard(
                      title: 'Visitors, last 7 days',
                      value: '${stats.last7Days}',
                      icon: Icons.date_range,
                      color: Colors.deepOrange,
                    ),
                    AdminStatCard(
                      title: 'Visitors, last 30 days',
                      value: '${stats.last30Days}',
                      icon: Icons.calendar_month,
                      color: Colors.purple,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  platforms.isEmpty
                      ? 'A returning person counts once per day.'
                      : 'Last 30 days by device: $platforms. A returning person counts once per day.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static String _platformLabel(String key) => switch (key) {
    'android' => 'Android',
    'ios' => 'iOS',
    'web' => 'Web',
    _ => key,
  };
}
