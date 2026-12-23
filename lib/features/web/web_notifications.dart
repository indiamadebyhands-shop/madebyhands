import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/web/web_kit.dart';

/// One notification on the website; unread ones have a gold edge.
class WebNotificationCard extends StatelessWidget {
  final String title;
  final String message;
  final DateTime time;
  final bool isRead;

  /// Text of the link under the message; the whole card is clickable too.
  final String? linkLabel;
  final VoidCallback? onTap;

  const WebNotificationCard({
    super.key,
    required this.title,
    required this.message,
    required this.time,
    required this.isRead,
    this.linkLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: WebCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderColor: isRead ? BuyerColors.line : BuyerColors.gold,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: webSans(
                    13,
                    color: BuyerColors.ink,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                webDateTime(time),
                style: webSans(11, color: BuyerColors.muted),
              ),
            ],
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(message, style: webSans(12.5, height: 1.625)),
          ],
          if (linkLabel != null) ...[
            const SizedBox(height: 8),
            WebLink(linkLabel!, size: 11.5, underline: true, onTap: onTap),
          ],
        ],
      ),
    ),
  );
}
