import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:madebyhands/core/widgets/page_width.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/web/web_icons.dart';

/// Forces the website design on or off in tests; null follows the platform.
@visibleForTesting
bool? debugWebDesign;

/// Whether to show the website design: buyers and creators in a browser on a
/// tablet or laptop. Phones, and the Android and iOS apps, keep the app look.
bool useWebDesign(BuildContext context) =>
    (debugWebDesign ?? kIsWeb) && isWideScreen(context);

/// Colours only the website uses; the rest come from [BuyerColors].
abstract final class WebColors {
  static const pink = Color(0xFFEF7790);
  static const heroText = Color(0xFFFFF6E9);
  static const footer = Color(0xFF5C1A1A);
  static const green = Color(0xFF3F6B33);
  static const verified = Color(0xFF4EA1F3);

  static Color paper(double opacity) =>
      BuyerColors.paper.withValues(alpha: opacity);
}

/// "₹12,34,567", grouped the Indian way.
String rupees(num amount) {
  final digits = amount.round().abs().toString();
  var head = digits.length > 3 ? digits.substring(0, digits.length - 3) : '';
  final tail = digits.length > 3 ? digits.substring(digits.length - 3) : digits;
  final groups = <String>[];
  while (head.length > 2) {
    groups.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) groups.insert(0, head);
  return '${amount < 0 ? '−' : ''}₹${[...groups, tail].join(',')}';
}

/// "1 piece", "3 pieces".
String counted(int count, String noun) =>
    '$count $noun${count == 1 ? '' : 's'}';

String webDate(DateTime date) => DateFormat('d MMM yyyy').format(date);

String webDateTime(DateTime date) =>
    DateFormat('d MMM yyyy, h:mm a').format(date);

/// The end of an order's id, as the rest of the app shows it.
String webOrderNumber(String id) =>
    (id.length > 8 ? id.substring(id.length - 8) : id).toUpperCase();

/// Playfair Display, used for every heading on the website.
TextStyle webDisplay(
  double size, {
  Color color = BuyerColors.maroonDeep,
  double height = 1.25,
  FontWeight weight = FontWeight.w400,
}) =>
    GoogleFonts.playfairDisplay(
      fontSize: size,
      color: color,
      height: height,
      fontWeight: weight,
      letterSpacing: -0.01 * size,
    ).copyWith(
      leadingDistribution: TextLeadingDistribution.even,
      // Playfair Display has no rupee sign.
      fontFamilyFallback: [?webSans(size, weight: weight).fontFamily],
    );

/// Montserrat, used for everything else.
TextStyle webSans(
  double size, {
  Color color = BuyerColors.body,
  double height = 1.5,
  FontWeight weight = FontWeight.w400,
  double spacing = 0,
}) => GoogleFonts.montserrat(
  fontSize: size,
  color: color,
  height: height,
  fontWeight: weight,
  letterSpacing: spacing,
).copyWith(leadingDistribution: TextLeadingDistribution.even);

/// The small gold capitals above headings and fields.
class WebEyebrow extends StatelessWidget {
  final String text;
  final double size;

  /// Letter spacing as a share of the font size.
  final double tracking;
  final Color color;

  const WebEyebrow(
    this.text, {
    super.key,
    this.size = 11,
    this.tracking = 0.26,
    this.color = BuyerColors.gold,
  });

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: webSans(
      size,
      color: color,
      weight: FontWeight.w700,
      spacing: size * tracking,
    ),
  );
}

/// Eyebrow, big title and a line of text at the top of a page.
class WebPageTitle extends StatelessWidget {
  final String? eyebrow;
  final String title;
  final String? subtitle;
  final double size;
  final Widget? action;

  const WebPageTitle({
    super.key,
    this.eyebrow,
    required this.title,
    this.subtitle,
    this.size = 36,
    this.action,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (eyebrow != null) ...[
              WebEyebrow(eyebrow!),
              const SizedBox(height: 8),
            ],
            Text(title, style: webDisplay(size, height: 1.11)),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 576),
                child: Text(subtitle!, style: webSans(14, height: 1.6)),
              ),
            ],
          ],
        ),
      ),
      if (action != null) ...[const SizedBox(width: 16), action!],
    ],
  );
}

/// Heading of a section inside a page, with an optional link on the right.
class WebSectionHead extends StatelessWidget {
  final String eyebrow;
  final String title;
  final Widget? action;

  const WebSectionHead({
    super.key,
    required this.eyebrow,
    required this.title,
    this.action,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WebEyebrow(eyebrow, tracking: 0.24),
              const SizedBox(height: 4),
              Text(title, style: webDisplay(28, height: 1.3)),
            ],
          ),
        ),
        ?action,
      ],
    ),
  );
}

enum WebButtonStyle { primary, outline, ghost, pink, light, paper, danger }

enum WebButtonSize {
  small(16, 8, 13),
  medium(24, 10, 14),
  large(28, 14, 15);

  final double horizontal;
  final double vertical;
  final double font;
  const WebButtonSize(this.horizontal, this.vertical, this.font);
}

/// The website's pill button.
class WebButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final WebButtonStyle style;
  final WebButtonSize size;
  final WebGlyph? icon;

  /// Icon before the label instead of after it.
  final WebGlyph? leading;
  final bool expand;
  final bool busy;

  const WebButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = WebButtonStyle.primary,
    this.size = WebButtonSize.small,
    this.icon,
    this.leading,
    this.expand = false,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final (
      Color fill,
      Color text,
      Color hover,
      Color? border,
    ) = switch (style) {
      WebButtonStyle.primary => (
        BuyerColors.maroon,
        Colors.white,
        BuyerColors.maroonDeep,
        null,
      ),
      WebButtonStyle.outline => (
        BuyerColors.card,
        BuyerColors.maroonDeep,
        BuyerColors.sand,
        BuyerColors.gold,
      ),
      WebButtonStyle.ghost => (
        Colors.transparent,
        BuyerColors.maroonDeep,
        BuyerColors.sand,
        null,
      ),
      WebButtonStyle.pink => (
        WebColors.pink,
        Colors.white,
        const Color(0xFFE5677F),
        null,
      ),
      WebButtonStyle.light => (
        Colors.transparent,
        BuyerColors.paper,
        WebColors.paper(0.1),
        WebColors.paper(0.5),
      ),
      WebButtonStyle.paper => (
        BuyerColors.paper,
        BuyerColors.maroonDeep,
        BuyerColors.card,
        null,
      ),
      WebButtonStyle.danger => (
        Colors.transparent,
        const Color(0xFF96302A),
        const Color(0xFFFBE3E2),
        const Color(0xFFEFC7C4),
      ),
    };
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: TextButton(
        onPressed: onPressed,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(
            expand ? const Size(double.infinity, 0) : Size.zero,
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: size.horizontal,
              vertical: size.vertical,
            ),
          ),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: border == null
              ? null
              : WidgetStatePropertyAll(BorderSide(color: border)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.hovered) ? hover : fill,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy) ...[
              SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: text),
              ),
              const SizedBox(width: 8),
            ] else if (leading != null) ...[
              WebIcon(leading!, size: 16, color: text),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: webSans(
                  size.font,
                  color: text,
                  weight: FontWeight.w600,
                  spacing: size.font * 0.025,
                ),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 8),
              WebIcon(
                icon!,
                size: size == WebButtonSize.small ? 14 : 16,
                color: text,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Rebuilds with whether the mouse is over it, and handles taps.
class WebHover extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget Function(BuildContext context, bool hovering) builder;
  final String? label;

  const WebHover({super.key, this.onTap, required this.builder, this.label});

  @override
  State<WebHover> createState() => _WebHoverState();
}

class _WebHoverState extends State<WebHover> {
  bool _hovering = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final child = widget.builder(context, _hovering);
    if (widget.onTap == null) {
      return MouseRegion(
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: child,
      );
    }
    return Semantics(
      button: true,
      label: widget.label,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (value) => setState(() => _hovering = value),
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.onTap!(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: _focused
                  ? Border.all(color: BuyerColors.gold, width: 2)
                  : null,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A text link that underlines on hover.
class WebLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double size;
  final Color color;
  final Color? hoverColor;
  final FontWeight weight;
  final bool underline;
  final WebGlyph? icon;

  /// Puts an arrow that points left in front of the label.
  final bool back;

  const WebLink(
    this.label, {
    super.key,
    required this.onTap,
    this.size = 13,
    this.color = BuyerColors.maroon,
    this.hoverColor,
    this.weight = FontWeight.w600,
    this.underline = false,
    this.icon,
    this.back = false,
  });

  @override
  Widget build(BuildContext context) => WebHover(
    onTap: onTap,
    builder: (_, hovering) {
      final shown = hovering ? hoverColor ?? color : color;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (back) ...[
            RotatedBox(
              quarterTurns: 2,
              child: WebIcon(WebGlyph.arrow, size: size + 1, color: shown),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: webSans(size, color: shown, weight: weight).copyWith(
                decoration: underline || (hovering && hoverColor == null)
                    ? TextDecoration.underline
                    : null,
                decorationColor: shown,
              ),
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 4),
            WebIcon(icon!, size: size + 1, color: shown),
          ],
        ],
      );
    },
  );
}

/// An ivory card with a gold outline. Cards that can be tapped lift a little
/// under the mouse.
class WebCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;

  const WebCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 20,
    this.onTap,
    this.color = BuyerColors.card,
    this.borderColor = BuyerColors.line,
  });

  @override
  Widget build(BuildContext context) {
    Widget card(bool lifted) => AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      transform: Matrix4.translationValues(0, lifted ? -2 : 0, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: lifted
            ? [
                BoxShadow(
                  color: BuyerColors.maroonDeep.withValues(alpha: 0.45),
                  blurRadius: 30,
                  spreadRadius: -22,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      padding: padding,
      child: child,
    );
    return onTap == null
        ? card(false)
        : WebHover(onTap: onTap, builder: (_, hovering) => card(hovering));
  }
}

/// Dashed box for "nothing here yet".
class WebEmpty extends StatelessWidget {
  final String title;
  final String? body;
  final WebGlyph? icon;
  final Widget? action;

  const WebEmpty({
    super.key,
    required this.title,
    this.body,
    this.icon,
    this.action,
  });

  @override
  Widget build(BuildContext context) => WebDashedBox(
    radius: 26,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
    child: Column(
      children: [
        if (icon != null) ...[
          WebIcon(icon!, size: 32, color: BuyerColors.gold),
          const SizedBox(height: 12),
        ],
        Text(title, textAlign: TextAlign.center, style: webDisplay(20)),
        if (body != null) ...[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Text(
              body!,
              textAlign: TextAlign.center,
              style: webSans(14, height: 1.6),
            ),
          ),
        ],
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    ),
  );
}

/// A one-line note in a dashed box.
class WebNote extends StatelessWidget {
  final String text;

  const WebNote(this.text, {super.key});

  @override
  Widget build(BuildContext context) => WebDashedBox(
    child: Text(text, textAlign: TextAlign.center, style: webSans(13)),
  );
}

class WebDashedBox extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  const WebDashedBox({
    super.key,
    required this.child,
    this.radius = 16,
    this.padding = const EdgeInsets.all(32),
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedBorder(radius),
    child: Container(
      width: double.infinity,
      alignment: Alignment.center,
      padding: padding,
      child: child,
    ),
  );
}

class _DashedBorder extends CustomPainter {
  final double radius;

  const _DashedBorder(this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(
      box,
      Paint()..color = BuyerColors.card.withValues(alpha: 0.6),
    );
    final pen = Paint()
      ..color = BuyerColors.line
      ..style = PaintingStyle.stroke;
    for (final edge in (Path()..addRRect(box.deflate(0.5))).computeMetrics()) {
      for (var at = 0.0; at < edge.length; at += 6) {
        canvas.drawPath(edge.extractPath(at, at + 3), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder oldDelegate) => oldDelegate.radius != radius;
}

/// A coloured pill for a status.
class WebPill extends StatelessWidget {
  final String text;
  final Color background;
  final Color color;
  final double size;

  const WebPill(
    this.text, {
    super.key,
    this.background = BuyerColors.sand,
    this.color = BuyerColors.maroonDeep,
    this.size = 11,
  });

  /// Colours a pill by what the order status means.
  factory WebPill.order(String label) {
    final text = label.toLowerCase();
    if (text.contains(RegExp('cancel|reject|refund'))) {
      return WebPill(label, background: BuyerColors.blush);
    }
    if (text == 'delivered') {
      return WebPill(
        label,
        background: const Color(0xFFE7EFE3),
        color: WebColors.green,
      );
    }
    if (text.contains(RegExp('dispatch|ship|transit|out for'))) {
      return WebPill(
        label,
        background: const Color(0xFFE6EDF3),
        color: const Color(0xFF2F5570),
      );
    }
    return WebPill(label);
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: size >= 11 ? 12 : 10,
      vertical: size >= 11 ? 4 : 3,
    ),
    decoration: ShapeDecoration(
      color: background,
      shape: const StadiumBorder(),
    ),
    child: Text(
      text.toUpperCase(),
      maxLines: 1,
      style: webSans(
        size,
        color: color,
        weight: FontWeight.w700,
        spacing: size * 0.05,
      ),
    ),
  );
}

/// A pill that can be switched on, used for filters and options.
class WebChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Filled maroon when on, instead of a blush tint.
  final bool solid;

  const WebChoice(
    this.label, {
    super.key,
    required this.selected,
    required this.onTap,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: WebHover(
      onTap: onTap,
      builder: (_, hovering) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: ShapeDecoration(
          color: selected
              ? (solid ? BuyerColors.maroon : BuyerColors.blush)
              : (solid ? BuyerColors.card : BuyerColors.field),
          shape: StadiumBorder(
            side: BorderSide(
              color: selected
                  ? BuyerColors.maroon
                  : hovering
                  ? BuyerColors.gold
                  : BuyerColors.line,
            ),
          ),
        ),
        child: Text(
          label,
          style: webSans(
            solid ? 12 : 12.5,
            weight: solid ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? (solid ? Colors.white : BuyerColors.maroonDeep)
                : BuyerColors.body,
          ),
        ),
      ),
    ),
  );
}

/// Round icon on a sand-coloured disc.
class WebBadgeIcon extends StatelessWidget {
  final WebGlyph glyph;
  final double size;

  const WebBadgeIcon(this.glyph, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: BuyerColors.sand,
      shape: BoxShape.circle,
    ),
    child: WebIcon(glyph, size: size / 2, color: BuyerColors.maroon),
  );
}

/// A round photo that falls back to the first letter of a name.
class WebAvatar extends StatelessWidget {
  final String url;
  final String name;
  final double size;
  final BoxBorder? border;
  final Color color;

  const WebAvatar({
    super.key,
    required this.url,
    required this.name,
    required this.size,
    this.border,
    this.color = BuyerColors.blush,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final letter = Center(
      child: Text(
        trimmed.isEmpty ? 'M' : trimmed.characters.first.toUpperCase(),
        style: size < 32
            ? webSans(
                size * 0.45,
                height: 1,
                color: BuyerColors.maroonDeep,
                weight: FontWeight.w700,
              )
            : webDisplay(size * 0.32, height: 1),
      ),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: border,
      ),
      child: url.isEmpty
          ? letter
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => letter,
            ),
    );
  }
}

/// A photo that fills its box, with a warm placeholder.
class WebPhoto extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final Widget? fallback;

  const WebPhoto(this.url, {super.key, this.fit = BoxFit.cover, this.fallback});

  @override
  Widget build(BuildContext context) {
    final empty = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.4, -0.6),
          radius: 1.2,
          colors: [BuyerColors.blush, BuyerColors.clay],
        ),
      ),
      child: Center(
        child:
            fallback ??
            WebIcon(
              WebGlyph.spark,
              size: 28,
              color: BuyerColors.maroon.withValues(alpha: 0.4),
            ),
      ),
    );
    return SizedBox.expand(
      child: url.isEmpty
          ? empty
          : Image.network(url, fit: fit, errorBuilder: (_, _, _) => empty),
    );
  }
}

/// A rounded, outlined photo of a fixed size.
class WebThumb extends StatelessWidget {
  final String url;
  final double width;
  final double height;
  final double radius;

  const WebThumb(
    this.url, {
    super.key,
    required this.width,
    required this.height,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: BuyerColors.sand,
      borderRadius: BorderRadius.circular(radius),
    ),
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: BuyerColors.line),
    ),
    child: WebPhoto(
      url,
      fallback: WebIcon(
        WebGlyph.spark,
        size: math.min(20, width * 0.4),
        color: BuyerColors.maroon.withValues(alpha: 0.4),
      ),
    ),
  );
}

/// Five small stars.
class WebStars extends StatelessWidget {
  final double value;
  final double size;

  const WebStars(this.value, {super.key, this.size = 14});

  @override
  Widget build(BuildContext context) => Semantics(
    label: value > 0 ? '${value.toStringAsFixed(1)} stars' : 'Not rated yet',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: WebIcon(
              WebGlyph.star,
              size: size,
              color: BuyerColors.star,
              filled: star <= value.round(),
            ),
          ),
      ],
    ),
  );
}

/// "Label ........ value" in a summary card.
class WebAmountRow extends StatelessWidget {
  final String label;
  final String value;

  /// The bold last line, with a rule above it.
  final bool total;

  const WebAmountRow(this.label, this.value, {super.key, this.total = false});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: EdgeInsets.only(top: total ? 10 : 0),
    decoration: total
        ? const BoxDecoration(
            border: Border(top: BorderSide(color: BuyerColors.line)),
          )
        : null,
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: total
                ? webSans(13, color: BuyerColors.ink, weight: FontWeight.w600)
                : webSans(13),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: webSans(
            total ? 16 : 13,
            color: total ? BuyerColors.maroon : BuyerColors.ink,
            weight: total ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// The website's search box: a cream pill with a gold outline.
class WebSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final double vertical;

  const WebSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onSubmitted,
    this.onChanged,
    this.vertical = 10,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder outline(double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: BuyerColors.gold, width: width),
    );
    return TextField(
      controller: controller,
      onSubmitted: onSubmitted,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: webSans(13, color: BuyerColors.ink),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: BuyerColors.field,
        hintText: hint,
        hintMaxLines: 1,
        hintStyle: webSans(13, color: BuyerColors.muted),
        contentPadding: EdgeInsets.symmetric(vertical: vertical),
        prefixIconConstraints: const BoxConstraints(minWidth: 36),
        prefixIcon: const Center(
          widthFactor: 1,
          heightFactor: 1,
          child: WebIcon(WebGlyph.search, size: 16, color: BuyerColors.gold),
        ),
        suffixIconConstraints: const BoxConstraints(minWidth: 38),
        suffixIcon: ValueListenableBuilder(
          valueListenable: controller,
          builder: (_, value, _) => value.text.isEmpty
              ? const SizedBox(width: 14)
              : IconButton(
                  tooltip: 'Clear search',
                  iconSize: 16,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  onPressed: () {
                    controller.clear();
                    onChanged?.call('');
                    onSubmitted?.call('');
                  },
                  icon: const WebIcon(
                    WebGlyph.close,
                    size: 14,
                    color: BuyerColors.maroon,
                  ),
                ),
        ),
        enabledBorder: outline(1),
        focusedBorder: outline(2),
        border: outline(1),
      ),
    );
  }
}

/// A checkbox line in the shop's filter panel.
class WebCheck extends StatelessWidget {
  final String label;
  final bool value;
  final VoidCallback onTap;

  const WebCheck(
    this.label, {
    super.key,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    checked: value,
    child: WebHover(
      onTap: onTap,
      builder: (_, _) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 16,
            height: 16,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: value ? BuyerColors.maroon : Colors.white,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: value ? BuyerColors.maroon : const Color(0xFF8A7F73),
              ),
            ),
            child: value
                ? const WebIcon(WebGlyph.check, size: 14, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: value
                  ? webSans(
                      13,
                      color: BuyerColors.maroonDeep,
                      weight: FontWeight.w600,
                    )
                  : webSans(13),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Children side by side in equal columns, wrapping onto as many rows as
/// needed. Cells in a row share the height of the tallest.
class WebGrid extends StatelessWidget {
  final int columns;
  final double gap;
  final double? rowGap;
  final List<Widget> children;

  const WebGrid({
    super.key,
    required this.columns,
    this.gap = 16,
    this.rowGap,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var row = 0; row < children.length; row += columns) ...[
        if (row > 0) SizedBox(height: rowGap ?? gap),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var column = 0; column < columns; column++) ...[
                if (column > 0) SizedBox(width: gap),
                Expanded(
                  child: row + column < children.length
                      ? children[row + column]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}

/// The pink band behind page headers, with a soft glow and a scalloped edge
/// that bites into the cream page below.
class WebHero extends StatelessWidget {
  final Widget child;
  final bool glow;
  final bool scallops;

  /// The creator studio header: a darker wash, over [photo] when there is one.
  final bool studio;
  final String photo;

  const WebHero({
    super.key,
    required this.child,
    this.glow = false,
    this.scallops = true,
    this.studio = false,
    this.photo = '',
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _HeroPainter(glow: glow),
    foregroundPainter: scallops ? const _ScallopPainter() : null,
    child: Stack(
      children: [
        if (photo.isNotEmpty)
          Positioned.fill(
            child: Opacity(
              opacity: 0.45,
              child: Image.network(
                photo,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        if (studio)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x408B261D), Color(0xB85C1A1A)],
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: scallops ? 24 : 0),
          child: child,
        ),
      ],
    ),
  );
}

class _HeroPainter extends CustomPainter {
  final bool glow;

  const _HeroPainter({required this.glow});

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(box, Paint()..color = WebColors.pink);
    if (!glow) return;
    canvas.clipRect(box);
    // An ellipse of light: a circle drawn on a stretched canvas.
    void light(Offset center, Size radius, Color color, double end) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(radius.width, radius.height)
        ..drawCircle(
          Offset.zero,
          end,
          Paint()
            ..shader = RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: end)),
        )
        ..restore();
    }

    light(
      Offset(size.width * 0.92, 0),
      Size(size.width * 0.9, size.height * 0.7),
      const Color(0x599C2F52),
      0.6,
    );
    light(
      Offset(size.width * 0.12, size.height * -0.1),
      Size(size.width * 1.2, size.height * 0.9),
      const Color(0x80FFE3E8),
      0.55,
    );
  }

  @override
  bool shouldRepaint(_HeroPainter oldDelegate) => oldDelegate.glow != glow;
}

class _ScallopPainter extends CustomPainter {
  const _ScallopPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final cream = Paint()..color = BuyerColors.paper;
    for (var x = 8.0; x < size.width + 8; x += 16) {
      canvas.drawCircle(Offset(x, size.height + 1), 7.75, cream);
    }
  }

  @override
  bool shouldRepaint(_ScallopPainter oldDelegate) => false;
}
