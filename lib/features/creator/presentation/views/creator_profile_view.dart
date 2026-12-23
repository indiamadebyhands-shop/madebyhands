import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/auth/presentation/widgets/account_switch_confirmation.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_onboarding_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_verification_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/manage_bank_account_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/privacy_policy_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/terms_and_conditions_page.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/presentation/user_guide_page.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';
import 'package:madebyhands/features/web/web_studio.dart';

part 'creator_storefront_web.dart';

/// Asks first, then moves the person to their buyer side.
Future<void> switchCreatorToBuyer(
  BuildContext context,
  UserEntity user,
  CreatorProfile profile,
) async {
  final confirmed = await confirmAccountSwitch(
    context,
    targetSide: 'buyer',
    confirmColor: const Color(0xFF8B261D),
    isCreatingAccount: !user.hasBuyerRole,
    displayName: profile.name.isEmpty ? user.name : profile.name,
    email: user.email,
  );
  if (!confirmed || !context.mounted) return;
  context.read<AuthBloc>().add(
    AuthSignUpWithRoleRequested(
      uid: user.uid,
      email: user.email,
      name: user.name,
      phone: user.phone,
      role: 'buyer',
    ),
  );
}

class CreatorProfileView extends StatefulWidget {
  final CreatorProfile profile;
  final UserEntity user;

  /// Opens the store as buyers see it. Only the website offers this.
  final VoidCallback? onViewStorefront;

  const CreatorProfileView({
    super.key,
    required this.profile,
    required this.user,
    this.onViewStorefront,
  });

  @override
  State<CreatorProfileView> createState() => _CreatorProfileViewState();
}

class _CreatorProfileViewState extends State<CreatorProfileView> {
  void _push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  Future<void> _switchToBuyer() =>
      switchCreatorToBuyer(context, widget.user, widget.profile);

  void _editProfile() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: webFormPage),
      builder: (_) => CreatorOnboardingPage(
        user: widget.user,
        existingProfile: widget.profile,
      ),
    ),
  );

  void _openVerification() =>
      _push(CreatorVerificationPage(profile: widget.profile));

  void _openPayoutDetails() =>
      _push(ManageBankAccountPage(profile: widget.profile));

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    if (isWebPage(context)) return _WebStorefront(page: this);
    return ListView(
      padding: const EdgeInsets.all(20.0),
      children: [
        const SizedBox(height: 10),
        _buildProfileCard(profile),
        const SizedBox(height: 24),
        _buildActionItem(
          icon: Icons.edit_outlined,
          title: 'Edit creator profile',
          subtitle: 'Update bio, craft category, story, links and banner',
          onTap: _editProfile,
        ),
        if (!profile.isVerified && !profile.isUnderReview)
          _buildActionItem(
            icon: Icons.verified_user_outlined,
            title: 'Get verified',
            subtitle: 'Submit your documents to start selling',
            onTap: _openVerification,
          ),
        _buildActionItem(
          icon: Icons.account_balance_outlined,
          title: 'Payout details',
          subtitle: 'Bank account and UPI used for your earnings',
          onTap: _openPayoutDetails,
        ),
        _buildActionItem(
          icon: Icons.menu_book_outlined,
          title: 'How to use the app',
          subtitle: 'Picture guides for everything you can do',
          onTap: () => _push(
            const UserGuidePage(activeAudience: GuideAudience.creator),
          ),
        ),
        _buildActionItem(
          icon: Icons.description_outlined,
          title: 'Terms & conditions',
          subtitle: 'Read artisan platform terms and rules',
          onTap: () => _push(const TermsAndConditionsPage()),
        ),
        _buildActionItem(
          icon: Icons.privacy_tip_outlined,
          title: 'Privacy policy',
          subtitle: 'How we protect your data',
          onTap: () => _push(const PrivacyPolicyPage()),
        ),
        _buildActionItem(
          icon: Icons.pause_circle_outline,
          title: 'Deactivate account',
          subtitle:
              'Hide your studio and products. Sign in again to switch them back on',
          onTap: () => _confirmDeactivation(profile),
        ),
        _buildActionItem(
          icon: Icons.delete_forever_outlined,
          title: 'Delete account',
          subtitle:
              'Deletes your studio, products and account after 30 days',
          badgeColor: Colors.red,
          onTap: () => _confirmAccountDeletion(profile),
        ),
        const SizedBox(height: 30),
        ElevatedButton.icon(
          onPressed: _switchToBuyer,
          icon: Icon(
            widget.user.hasBuyerRole
                ? Icons.swap_horiz_rounded
                : Icons.shopping_bag_outlined,
          ),
          label: Text(
            widget.user.hasBuyerRole
                ? 'Switch to buyer account'
                : 'Make a buyer account',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8B261D),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
          icon: const Icon(Icons.logout, color: Color(0xFF8B261D)),
          label: const Text(
            'Log out',
            style: TextStyle(color: Color(0xFF8B261D)),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF8B261D)),
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildProfileCard(CreatorProfile profile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6EE).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: const Color(0xFF8B261D), width: 1.0),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 46,
            backgroundColor: const Color(0xFFF2DEDD),
            backgroundImage: profile.profileImage.isNotEmpty
                ? NetworkImage(profile.profileImage)
                : null,
            child: profile.profileImage.isEmpty
                ? const Icon(Icons.person, size: 46, color: Color(0xFF8B261D))
                : null,
          ),
          const SizedBox(height: 12),
          Text(
            profile.displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF8B261D),
            ),
          ),
          if (profile.location.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              profile.location,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF8A8F82), fontSize: 13),
            ),
          ],
          const SizedBox(height: 6),
          _VerificationBadge(profile: profile),
        ],
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? badgeColor,
  }) {
    return Card(
      elevation: 1,
      color: const Color(0xFFFAF6EE).withValues(alpha: 0.95),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: (badgeColor ?? const Color(0xFF8B261D)).withValues(alpha: 0.3),
        ),
      ),
      child: ListTile(
        leading: Icon(icon, color: badgeColor ?? const Color(0xFF8B261D)),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: badgeColor ?? const Color(0xFF8B261D),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: Color(0xFF8A8F82)),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          size: 20,
          color: Color(0xFF8B261D),
        ),
        onTap: onTap,
      ),
    );
  }

  Future<void> _confirmDeactivation(CreatorProfile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF6EE),
        title: const Text(
          'Deactivate account?',
          style: TextStyle(color: Color(0xFF8B261D)),
        ),
        content: const Text(
          'Your studio and live products are hidden from buyers and you are '
          'signed out. Nothing is deleted. Sign in again any time and your '
          'studio and the products that were live come back.\n\n'
          'You cannot deactivate while an order is still in progress.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B261D),
              foregroundColor: Colors.white,
            ),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<AuthBloc>().add(AuthDeactivateAccountRequested(profile.uid));
    }
  }

  Future<void> _confirmAccountDeletion(CreatorProfile profile) async {
    final reasonController = TextEditingController();
    final reasonFormKey = GlobalKey<FormState>();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF6EE),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Delete your account?',
                style: TextStyle(color: Colors.red, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Form(
          key: reasonFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your studio and products are hidden and you are signed out now. After 30 days your account is deleted for good, with your studio, products and photos. If you also buy here, that side goes too.\n\n'
                'Changed your mind? Sign in again within 30 days and everything comes back.\n\n'
                'You cannot delete while an order is still in progress. We keep order, tax and payout records for as long as the law asks.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: reasonController,
                autofocus: true,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Why are you leaving? *',
                  hintText: 'Help us improve MadeByHands',
                ),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Please tell us why' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!reasonFormKey.currentState!.validate()) return;
              Navigator.pop(dialogCtx, reasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );

    if (reason != null && mounted) {
      context.read<AuthBloc>().add(
        AuthDeleteAccountRequested(profile.uid, reason: reason),
      );
    }
  }
}

class _VerificationBadge extends StatelessWidget {
  final CreatorProfile profile;

  const _VerificationBadge({required this.profile});

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = profile.isVerified
        ? ('Verified', Colors.green.shade700)
        : profile.isUnderReview
        ? ('Under review', Colors.orange.shade800)
        : profile.isVerificationRejected
        ? ('Verification rejected', Colors.red)
        : ('Not verified', Colors.red);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
