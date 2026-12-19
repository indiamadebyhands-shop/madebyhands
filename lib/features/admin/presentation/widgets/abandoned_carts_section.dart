import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/admin/domain/entities/cart_stats.dart';
import 'package:madebyhands/features/admin/presentation/widgets/admin_stat_card.dart';

/// "Carts left behind" block on the admin Overview. Counts only; it never
/// shows who a cart belongs to.
class AbandonedCartsSection extends StatefulWidget {
  const AbandonedCartsSection({super.key});

  @visibleForTesting
  static String loadErrorMessage(Object error) {
    final code = error is FirebaseException ? error.code : '';
    return switch (code) {
      'permission-denied' =>
        'Cart numbers are blocked by the Firestore rules. Deploy the latest '
            'rules (firebase deploy --only firestore:rules) and reopen this page.',
      'unavailable' =>
        'Cart numbers could not be loaded. Check your internet connection.',
      '' => 'Cart numbers could not be loaded.',
      _ => 'Cart numbers could not be loaded ($code).',
    };
  }

  @override
  State<AbandonedCartsSection> createState() => _AbandonedCartsSectionState();
}

class _AbandonedCartsSectionState extends State<AbandonedCartsSection> {
  // Cached so the stream is not recreated on every rebuild.
  final Stream<QuerySnapshot<Map<String, dynamic>>> _carts = FirebaseFirestore
      .instance
      .collection('cart_snapshots')
      .limit(1000)
      .snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _carts,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            AbandonedCartsSection.loadErrorMessage(snapshot.error!),
            style: const TextStyle(color: AppColors.mutedText),
          );
        }
        final stats = CartStats.from(
          [for (final doc in snapshot.data?.docs ?? const []) doc.data()],
          now: DateTime.now(),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Carts left behind',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              childAspectRatio: 1.25,
              children: [
                AdminStatCard(
                  title: 'Carts with items',
                  value: '${stats.withItems}',
                  icon: Icons.shopping_cart_outlined,
                  color: AppColors.primary,
                ),
                AdminStatCard(
                  title: 'Used in the last 24 hours',
                  value: '${stats.activeToday}',
                  icon: Icons.schedule,
                  color: AppColors.accent,
                ),
                AdminStatCard(
                  title: 'Forgotten (${stats.forgottenItems} items)',
                  value: '${stats.forgotten}',
                  icon: Icons.remove_shopping_cart_outlined,
                  color: AppColors.primaryDark,
                ),
                AdminStatCard(
                  title: 'Reminder sent',
                  value: '${stats.reminded}',
                  icon: Icons.notifications_active_outlined,
                  color: AppColors.sienna,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Forgotten = nothing touched for a day, up to a week. Each forgotten '
              'cart gets one reminder push (sent around 7 pm).',
              style: TextStyle(fontSize: 11, color: AppColors.mutedText),
            ),
            if (stats.forgottenCarts.isNotEmpty)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Who left a cart (${stats.forgottenCarts.length}'
                    '${stats.forgotten > stats.forgottenCarts.length ? ' of ${stats.forgotten}' : ''})',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  children: [
                    for (final cart in stats.forgottenCarts)
                      _ForgottenCartTile(
                        key: ValueKey(cart.buyerId),
                        cart: cart,
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One row of the list: the buyer's name and email (looked up once), what is in
/// the cart and how long it has been idle.
class _ForgottenCartTile extends StatefulWidget {
  final ForgottenCart cart;

  const _ForgottenCartTile({super.key, required this.cart});

  @override
  State<_ForgottenCartTile> createState() => _ForgottenCartTileState();
}

class _ForgottenCartTileState extends State<_ForgottenCartTile> {
  late final Future<Map<String, dynamic>?> _owner = FirebaseFirestore.instance
      .collection('users')
      .doc(widget.cart.buyerId)
      .get()
      .then((doc) => doc.data());

  static String _idle(Duration idle) => idle.inDays >= 1
      ? '${idle.inDays} ${idle.inDays == 1 ? 'day' : 'days'} idle'
      : '${idle.inHours} hours idle';

  @override
  Widget build(BuildContext context) {
    final cart = widget.cart;
    final what = cart.firstItemName.isEmpty
        ? '${cart.itemCount} ${cart.itemCount == 1 ? 'item' : 'items'}'
        : cart.itemCount > 1
        ? '${cart.firstItemName} and ${cart.itemCount - 1} more'
        : cart.firstItemName;
    return FutureBuilder<Map<String, dynamic>?>(
      future: _owner,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final name = (data?['name'] as String? ?? '').trim();
        final email = (data?['email'] as String? ?? '').trim();
        final who = name.isNotEmpty
            ? (email.isNotEmpty ? '$name · $email' : name)
            : email.isNotEmpty
            ? email
            : snapshot.connectionState == ConnectionState.waiting
            ? 'Loading…'
            : 'Unknown buyer';
        return ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: const Icon(
            Icons.shopping_cart_outlined,
            color: AppColors.primaryDark,
          ),
          title: Text(who, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            '$what · ${_idle(cart.idle)}'
            '${cart.reminded ? ' · reminder sent' : ''}',
          ),
        );
      },
    );
  }
}
