import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:madebyhands/core/services/push_api.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/admin/domain/entities/admin_log_entry.dart';
import 'package:madebyhands/features/admin/domain/repositories/admin_log_repository.dart';
import 'package:madebyhands/init_dependencies.dart';

/// Lets an admin send a phone notification to everyone who has the app
/// installed, and shows what was sent before.
class AnnouncementsView extends StatefulWidget {
  /// Replaced in tests.
  final PushApi? pushApi;
  final Stream<List<Announcement>>? history;

  const AnnouncementsView({super.key, this.pushApi, this.history});

  @override
  State<AnnouncementsView> createState() => _AnnouncementsViewState();
}

class Announcement {
  final String title;
  final String message;
  final String sentByName;
  final DateTime? sentAt;

  const Announcement({
    required this.title,
    required this.message,
    this.sentByName = '',
    this.sentAt,
  });
}

class _AnnouncementsViewState extends State<AnnouncementsView> {
  static const _maxTitle = 100;
  static const _maxMessage = 400;

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _message = TextEditingController();
  late final PushApi _pushApi = widget.pushApi ?? PushApi();
  late final Stream<List<Announcement>> _history =
      widget.history ?? _firestoreHistory();
  bool _sending = false;
  String? _error;

  static Stream<List<Announcement>> _firestoreHistory() => FirebaseFirestore
      .instance
      .collection('broadcasts')
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          return Announcement(
            title: data['title'] as String? ?? '',
            message: data['message'] as String? ?? '',
            sentByName: data['sentByName'] as String? ?? '',
            sentAt: (data['createdAt'] as Timestamp?)?.toDate(),
          );
        }).toList(),
      );

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _confirmAndSend() async {
    if (!_formKey.currentState!.validate()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send to everyone?'),
        content: const Text(
          'This goes to every phone that has the app and to everyone\'s notifications. It cannot be recalled.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _sending = true;
      _error = null;
    });
    final title = _title.text.trim();
    try {
      await _pushApi.broadcast(title: title, message: _message.text.trim());
      if (serviceLocator.isRegistered<AdminLogRepository>()) {
        serviceLocator<AdminLogRepository>().log(
          category: AdminLogCategory.announcement,
          action: 'announcement.sent',
          summary: 'Sent the announcement "$title" to all app users',
        );
      }
      _title.clear();
      _message.clear();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Announcement sent.')));
      }
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not send the announcement. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // A plain scroll view (not a lazy ListView) so the history stream keeps
    // its listener while the form is scrolled.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Send an announcement',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Appears as a notification on every phone with the app, and in '
            'everyone\'s notifications inside the app and on the website.',
            style: TextStyle(color: AppColors.mutedText),
          ),
          const SizedBox(height: 14),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _title,
                  enabled: !_sending,
                  maxLength: _maxTitle,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Please enter a title'
                      : null,
                ),
                TextFormField(
                  controller: _message,
                  enabled: !_sending,
                  maxLength: _maxMessage,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Please enter a message'
                      : null,
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _sending ? null : _confirmAndSend,
              icon: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.campaign_outlined),
              label: const Text('Send to everyone'),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Sent before',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<Announcement>>(
            stream: _history,
            builder: (context, snapshot) {
              final items = snapshot.data ?? const <Announcement>[];
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Nothing sent yet.',
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    Card(
                      child: ListTile(
                        title: Text(item.title),
                        subtitle: Text(item.message),
                        trailing: item.sentAt == null
                            ? null
                            : Text(
                                DateFormat(
                                  'd MMM, h:mm a',
                                ).format(item.sentAt!),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.mutedText,
                                ),
                              ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
