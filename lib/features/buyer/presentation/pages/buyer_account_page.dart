import 'package:flutter/material.dart';
import 'package:madebyhands/core/widgets/discard_guard.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/domain/repositories/auth_repository.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_back_button.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_heading.dart';
import 'package:madebyhands/features/safety/presentation/blocked_people_page.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';

part 'buyer_account_web.dart';

class BuyerAccountPage extends StatelessWidget {
  final UserEntity user;
  final AuthRepository repository;
  final ValueChanged<UserEntity> onProfileUpdated;

  const BuyerAccountPage({
    super.key,
    required this.user,
    required this.repository,
    required this.onProfileUpdated,
  });

  @override
  Widget build(BuildContext context) => BuyerBackground(
    maxWidth: webMaxWidth(context),
    child: _BuyerAccountBody(page: this),
  );
}

/// Holds the page state below [BuyerBackground], so dialogs and sheets opened
/// from the state's own context inherit the buyer theme.
class _BuyerAccountBody extends StatefulWidget {
  final BuyerAccountPage page;

  const _BuyerAccountBody({required this.page});

  @override
  State<_BuyerAccountBody> createState() => _BuyerAccountPageState();
}

class _BuyerAccountPageState extends State<_BuyerAccountBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.page.user.name,
  );
  late final TextEditingController _phone = TextEditingController(
    text: widget.page.user.phone,
  );
  bool _busy = false;
  late (String, String) _saved;

  (String, String) get _details => (_name.text.trim(), _phone.text.trim());

  @override
  void initState() {
    super.initState();
    _saved = _details;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final result = await widget.page.repository.updateProfile(
      uid: widget.page.user.uid,
      name: _name.text,
      phone: _phone.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold((failure) => _message(failure.message), (user) {
      _saved = _details;
      widget.page.onProfileUpdated(user);
      _message('Profile updated.');
    });
  }

  Future<void> _confirmAccountDeletion() async {
    final reasonController = TextEditingController();
    final reasonFormKey = GlobalKey<FormState>();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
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
                'Your account is hidden and you are signed out now. After 30 days it is deleted for good, with your addresses, wishlist and details. If you also sell here, your studio and products go too.\n\n'
                'Changed your mind? Sign in again within 30 days and everything comes back.\n\n'
                'We keep order and payment records for as long as the law asks.',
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
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!reasonFormKey.currentState!.validate()) return;
              Navigator.pop(context, reasonController.text.trim());
            },
            style: FilledButton.styleFrom(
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
        AuthDeleteAccountRequested(widget.page.user.uid, reason: reason),
      );
      Navigator.pop(context); // Close account settings page
    }
  }

  Future<void> _confirmDeactivation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate account?'),
        content: const Text(
          'Your account is paused and you are signed out. Your orders, saved '
          'addresses and favourites are kept, and you stop getting reminders. '
          'Sign in again any time to switch it back on.\n\n'
          'You cannot deactivate while an order is still in progress.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<AuthBloc>().add(
        AuthDeactivateAccountRequested(widget.page.user.uid),
      );
      Navigator.pop(context); // Close account settings page
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _openBlocked() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => BlockedPeoplePage(userId: widget.page.user.uid),
    ),
  );

  Widget _nameField() => TextFormField(
    controller: _name,
    textCapitalization: TextCapitalization.words,
    decoration: const InputDecoration(
      labelText: 'Name',
      prefixIcon: Icon(Icons.person_outline, size: 20),
    ),
    validator: (value) =>
        value == null || value.trim().length < 2 ? 'Enter your name.' : null,
  );

  Widget _phoneField() => TextFormField(
    controller: _phone,
    keyboardType: TextInputType.phone,
    decoration: const InputDecoration(
      labelText: 'Phone number',
      prefixIcon: Icon(Icons.phone_outlined, size: 20),
    ),
    validator: (value) {
      final digits = value?.replaceAll(RegExp(r'\D'), '') ?? '';
      return digits.length < 10 ? 'Enter a valid phone number.' : null;
    },
  );

  Widget _emailField() => TextFormField(
    initialValue: widget.page.user.email,
    enabled: false,
    style: const TextStyle(color: BuyerColors.muted),
    decoration: const InputDecoration(
      labelText: 'Email',
      prefixIcon: Icon(Icons.email_outlined, size: 20),
    ),
  );

  @override
  Widget build(BuildContext context) => DiscardGuard(
    hasChanges: () => _details != _saved,
    isBusy: () => _busy,
    child: isWebPage(context) ? _WebAccountSettings(page: this) : _appLayout(),
  );

  Widget _appLayout() => Scaffold(
    appBar: AppBar(
      leading: const BuyerBackButton(),
      title: const Text('Account settings'),
    ),
    body: AbsorbPointer(
      absorbing: _busy,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const BuyerHeading('Your details'),
            const SizedBox(height: 12),
            _nameField(),
            const SizedBox(height: 14),
            _phoneField(),
            const SizedBox(height: 14),
            _emailField(),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _save,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save profile'),
            ),
            const SizedBox(height: 24),
            const Divider(height: 1),
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: const Icon(Icons.block),
                title: const Text('Blocked people'),
                subtitle: const Text('See who you blocked, or unblock them.'),
                onTap: _openBlocked,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: const Icon(Icons.pause_circle_outline),
                title: const Text('Deactivate Account'),
                subtitle: const Text(
                  'Take a break. Sign in again to switch it back on.',
                ),
                onTap: _confirmDeactivation,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: Colors.red.withValues(alpha: 0.5)),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text(
                  'Delete Account',
                  style: TextStyle(color: Colors.red),
                ),
                subtitle: const Text('Deletes your account after 30 days.'),
                onTap: _confirmAccountDeletion,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
