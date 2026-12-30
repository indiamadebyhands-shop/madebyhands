import 'package:flutter/material.dart';
import 'package:madebyhands/core/widgets/page_width.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_privacy_policy_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_terms_and_conditions_page.dart';

class RoleSelectionPage extends StatefulWidget {
  final UserEntity tempUser;
  const RoleSelectionPage({super.key, required this.tempUser});

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.tempUser.phone.isNotEmpty) {
      final digits = widget.tempUser.phone.replaceAll(RegExp(r'\D'), '');
      if (digits.length >= 10) {
        _phone.text = digits.substring(digits.length - 10);
      } else {
        _phone.text = digits;
      }
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _submit(String role) {
    if (!_formKey.currentState!.validate()) return;
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    final fullPhone = '+91$digits';
    context.read<AuthBloc>().add(
      AuthSignUpWithRoleRequested(
        uid: widget.tempUser.uid,
        email: widget.tempUser.email,
        name: widget.tempUser.name,
        phone: fullPhone,
        role: role,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Join the Community',
          style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () =>
                context.read<AuthBloc>().add(AuthLogoutRequested()),
            icon: const Icon(Icons.logout_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: PageWidth(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthFailure) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.message)));
            }
          },
          builder: (context, state) {
            if (state is AuthLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Text(
                    widget.tempUser.name.trim().isEmpty
                        ? 'Welcome'
                        : 'Welcome, ${widget.tempUser.name.trim().split(' ').first}',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ).animate().fadeIn().slideX(begin: -0.1),
                  const SizedBox(height: 12),
                  Text(
                    'How would you like to experience MADEBYHANDS?',
                    style: GoogleFonts.montserrat(
                      fontSize: 16,
                      color: AppColors.mutedText,
                      height: 1.4,
                    ),
                  ).animate().fadeIn(delay: 200.ms),

                  const SizedBox(height: 28),
                  Form(
                    key: _formKey,
                    child: TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Phone number *',
                        hintText: '10-digit mobile number',
                        prefixIcon: Icon(Icons.phone_outlined),
                        prefixText: '+91 ',
                        prefixStyle: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.text,
                        ),
                      ),
                      validator: (value) {
                        final digits =
                            value?.replaceAll(RegExp(r'\D'), '') ?? '';
                        if (digits.isEmpty) {
                          return 'Phone number is required.';
                        }
                        if (digits.length != 10) {
                          return 'Enter a valid 10-digit phone number.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 28),

                  _RoleCard(
                    title: 'I am a Buyer',
                    subtitle: 'Explore authentic handmade treasures',
                    description:
                        'Discover unique pieces directly from artisans and support local craftsmanship.',
                    icon: Icons.shopping_bag_outlined,
                    onPressed: () => _submit('buyer'),
                  ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),

                  const SizedBox(height: 20),

                  _RoleCard(
                    title: 'I am a Creator',
                    subtitle: 'Share your craft with the world',
                    description:
                        'Set up your studio, showcase your portfolio, and sell your handmade products.',
                    icon: Icons.palette_outlined,
                    onPressed: () => _submit('creator'),
                  ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.1),

                  const SizedBox(height: 28),

                  const _LegalNotice(),

                  const SizedBox(height: 20),

                  Center(
                    child: Text(
                      'Need to switch later? Contact support from your account.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        color: AppColors.mutedText,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ).animate().fadeIn(delay: 1000.ms),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Choosing a role creates the account, so this is where people agree to the
/// terms (and confirm they are 18 or older, as the terms require).
class _LegalNotice extends StatelessWidget {
  const _LegalNotice();

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.montserrat(
      fontSize: 12,
      color: AppColors.mutedText,
      height: 1.5,
    );
    final linkStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: GoogleFonts.montserrat(
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
    return Column(
      children: [
        Text(
          'By continuing, you confirm you are 18 or older and you agree to our Terms and Conditions and Privacy Policy.',
          textAlign: TextAlign.center,
          style: style,
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              style: linkStyle,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BuyerTermsAndConditionsPage(),
                ),
              ),
              child: const Text('Terms and Conditions'),
            ),
            TextButton(
              style: linkStyle,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BuyerPrivacyPolicyPage(),
                ),
              ),
              child: const Text('Privacy Policy'),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final VoidCallback onPressed;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.outline, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: AppColors.primary, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    description,
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      color: AppColors.mutedText,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.outline),
          ],
        ),
      ),
    );
  }
}
