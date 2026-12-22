import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_product.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/init_dependencies.dart';

/// "Get ready to sell" on the creator Dashboard: the setup steps, ticked off
/// as they are done. Each step opens its screen. Once everything is done, or
/// while the answers are still unknown, [doneChild] is shown instead.
class CreatorChecklist extends StatefulWidget {
  final CreatorProfile profile;
  final Widget doneChild;

  const CreatorChecklist({
    super.key,
    required this.profile,
    required this.doneChild,
  });

  @override
  State<CreatorChecklist> createState() => _CreatorChecklistState();
}

class _CreatorChecklistState extends State<CreatorChecklist> {
  late final Stream<List<CreatorProduct>> _products =
      serviceLocator<CreatorRepository>().watchCreatorProducts(
        widget.profile.uid,
      );

  /// Null until known (or when it could not be read).
  bool? _hasPayoutDetails;

  @override
  void initState() {
    super.initState();
    _loadPayoutDetails();
  }

  Future<void> _loadPayoutDetails() async {
    final result = await serviceLocator<CreatorRepository>()
        .getCreatorBankAccount(widget.profile.uid);
    if (!mounted) return;
    result.fold(
      (_) {},
      (account) => setState(() => _hasPayoutDetails = account != null),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CreatorBloc, CreatorState>(
      listenWhen: (previous, current) =>
          previous.actionId != current.actionId &&
          current.action == CreatorAction.saveBankAccount &&
          current.actionStatus == CreatorActionStatus.success,
      listener: (_, _) => _loadPayoutDetails(),
      child: StreamBuilder<List<CreatorProduct>>(
        stream: _products,
        builder: (context, snapshot) {
          final hasPayoutDetails = _hasPayoutDetails;
          final products = snapshot.data;
          if (hasPayoutDetails == null || products == null) {
            return widget.doneChild;
          }
          final profile = widget.profile;
          final hasProduct = products.isNotEmpty;
          final done = [
            true,
            profile.isVerified,
            hasPayoutDetails,
            hasProduct,
          ].where((step) => step).length;
          if (done == 4) return widget.doneChild;
          return Card(
            elevation: 1,
            color: BuyerColors.card,
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: BuyerColors.gold),
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Get ready to sell',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: BuyerColors.maroonDeep,
                            ),
                          ),
                        ),
                        Text(
                          '$done of 4 done',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: BuyerColors.body,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: done / 4,
                        minHeight: 6,
                        color: BuyerColors.maroon,
                        backgroundColor: BuyerColors.sand,
                      ),
                    ),
                  ),
                  const _Step(
                    title: 'Create your studio',
                    subtitle: 'Buyers can read your story here.',
                    done: true,
                  ),
                  _Step(
                    title: 'Get verified',
                    subtitle: profile.isVerified
                        ? 'You can add products now.'
                        : profile.isUnderReview
                        ? 'We are checking your documents.'
                        : profile.isVerificationRejected
                        ? 'Not approved${profile.verificationNote.isEmpty ? '' : ': ${profile.verificationNote}'}. Tap to send again.'
                        : 'Send your photo and ID. You need this to add products.',
                    done: profile.isVerified,
                    waiting: profile.isUnderReview,
                    destination: GuideDestination.verification,
                  ),
                  _Step(
                    title: 'Add payout details',
                    subtitle: hasPayoutDetails
                        ? 'We know where to send your money.'
                        : 'So we can pay you after a sale.',
                    done: hasPayoutDetails,
                    destination: GuideDestination.payoutDetails,
                  ),
                  _Step(
                    title: 'Add your first product',
                    subtitle: hasProduct
                        ? 'Your shop has started.'
                        : profile.isVerified
                        ? 'Photos, price and a short description.'
                        : 'Opens once you are verified.',
                    done: hasProduct,
                    destination: profile.isVerified
                        ? GuideDestination.addProduct
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool done;
  final bool waiting;
  final GuideDestination? destination;

  const _Step({
    required this.title,
    required this.subtitle,
    required this.done,
    this.waiting = false,
    this.destination,
  });

  @override
  Widget build(BuildContext context) {
    final canTap = !done && destination != null;
    return ListTile(
      dense: true,
      leading: Icon(
        done
            ? Icons.check_circle
            : waiting
            ? Icons.hourglass_top
            : Icons.radio_button_unchecked,
        color: done || waiting || canTap
            ? BuyerColors.maroon
            : BuyerColors.muted,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: done ? BuyerColors.muted : BuyerColors.ink,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: BuyerColors.body),
      ),
      trailing: canTap
          ? const Icon(Icons.chevron_right, color: BuyerColors.maroon)
          : null,
      onTap: canTap ? () => guideRequests.value = destination : null,
    );
  }
}
