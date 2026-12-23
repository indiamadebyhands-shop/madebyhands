import 'package:flutter/material.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_back_button.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_empty_state.dart';
import 'package:madebyhands/features/safety/domain/content_report.dart';
import 'package:madebyhands/features/safety/domain/safety_repository.dart';
import 'package:madebyhands/init_dependencies.dart';

/// Everyone the buyer has blocked, with a button to undo it.
class BlockedPeoplePage extends StatefulWidget {
  final String userId;

  const BlockedPeoplePage({super.key, required this.userId});

  @override
  State<BlockedPeoplePage> createState() => _BlockedPeoplePageState();
}

class _BlockedPeoplePageState extends State<BlockedPeoplePage> {
  final _repository = serviceLocator<SafetyRepository>();
  late final Stream<List<BlockedPerson>> _blocked = _repository.watchBlocked(
    widget.userId,
  );

  Future<void> _unblock(BlockedPerson person) async {
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      await _repository.unblock(person.uid);
      message = '${person.name} is unblocked.';
    } catch (error) {
      message = 'Could not unblock them: ${friendlyErrorMessage(error)}';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => BuyerBackground(
    child: Scaffold(
      appBar: AppBar(
        leading: const BuyerBackButton(),
        title: const Text('Blocked people'),
      ),
      body: StreamBuilder<List<BlockedPerson>>(
        stream: _blocked,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(friendlyErrorMessage(snapshot.error!)));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final people = snapshot.data!;
          if (people.isEmpty) {
            return const BuyerEmptyState(
              icon: Icons.block,
              title: 'Nobody is blocked',
              message:
                  'To block someone, tap the three dots on their store or '
                  'review.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              for (final person in people)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(person.name),
                    trailing: TextButton(
                      onPressed: () => _unblock(person),
                      child: const Text('Unblock'),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
