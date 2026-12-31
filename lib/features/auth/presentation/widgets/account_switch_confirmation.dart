import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

Future<bool> confirmAccountSwitch(
  BuildContext context, {
  required String targetSide,
  Color? confirmColor,
  bool isCreatingAccount = false,
  String displayName = '',
  String email = '',
}) async {
  final actionColor = confirmColor ?? const Color(0xFF8B261D);
  if (!isCreatingAccount) {
    return await _showAccountChooser(
          context,
          targetSide: targetSide,
          actionColor: actionColor,
          displayName: displayName,
          email: email,
        ) ??
        false;
  }

  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: const Color(0xFFFFF3E2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          title: Text(
            'Create $targetSide account?',
            maxLines: 1,
            style: GoogleFonts.montserrat(
              color: actionColor,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          content: Text(
            'This will add a $targetSide account to the same email address. Continue?',
          ),
          actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 22),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: actionColor,
                      side: BorderSide(color: actionColor, width: 1.3),
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    child: const Text('No'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: actionColor,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    child: Text('Yes create', maxLines: 1),
                  ),
                ),
              ],
            ),
          ],
        ),
      ) ??
      false;
}

Future<bool?> _showAccountChooser(
  BuildContext context, {
  required String targetSide,
  required Color actionColor,
  required String displayName,
  required String email,
}) {
  final normalizedTarget = targetSide.trim().toLowerCase();
  final currentSide = normalizedTarget == 'buyer' ? 'creator' : 'buyer';
  final name = displayName.trim().isEmpty
      ? 'MadeByHands user'
      : displayName.trim();

  return showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFFFF8EE),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        24 + MediaQuery.viewPaddingOf(sheetContext).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            child: Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD7C9BA),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Switch accounts',
            style: GoogleFonts.montserrat(
              color: const Color(0xFF2B211D),
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose how you want to use MadeByHands.',
            style: GoogleFonts.montserrat(
              color: const Color(0xFF75665F),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: actionColor.withValues(alpha: 0.22)),
            ),
            child: Column(
              children: [
                _AccountChoiceTile(
                  side: 'buyer',
                  name: name,
                  email: email,
                  isCurrent: currentSide == 'buyer',
                  actionColor: actionColor,
                  onTap: () =>
                      Navigator.pop(sheetContext, normalizedTarget == 'buyer'),
                ),
                const Divider(height: 1, indent: 76, endIndent: 16),
                _AccountChoiceTile(
                  side: 'creator',
                  name: name,
                  email: email,
                  isCurrent: currentSide == 'creator',
                  actionColor: actionColor,
                  onTap: () => Navigator.pop(
                    sheetContext,
                    normalizedTarget == 'creator',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _AccountChoiceTile extends StatelessWidget {
  final String side;
  final String name;
  final String email;
  final bool isCurrent;
  final Color actionColor;
  final VoidCallback onTap;

  const _AccountChoiceTile({
    required this.side,
    required this.name,
    required this.email,
    required this.isCurrent,
    required this.actionColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCreator = side == 'creator';
    return Material(
      color: isCurrent
          ? actionColor.withValues(alpha: 0.07)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCreator
                      ? actionColor.withValues(alpha: 0.14)
                      : const Color(0xFFF5DDD8),
                ),
                child: Icon(
                  isCreator
                      ? Icons.storefront_outlined
                      : Icons.shopping_bag_outlined,
                  color: actionColor,
                  size: 23,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(
                        color: const Color(0xFF2B211D),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${isCreator ? 'Creator' : 'Buyer'} account${email.trim().isEmpty ? '' : ' · $email'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(
                        color: const Color(0xFF75665F),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (isCurrent)
                Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: actionColor,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 18),
                )
              else
                Icon(Icons.chevron_right_rounded, color: actionColor),
            ],
          ),
        ),
      ),
    );
  }
}
