import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:madebyhands/core/constants/support_contact.dart';
import 'package:madebyhands/core/widgets/page_width.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/entities/public_creator.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/web/web_icons.dart';
import 'package:madebyhands/features/web/web_kit.dart';

/// Names of pages that must not be lost when the window becomes too narrow
/// for the website: a payment, and forms that are being filled in.
const webCheckoutPage = 'checkout';
const webFormPage = 'form';

/// Whether this page should use its website layout: the window is wide enough
/// and the page sits under the website header.
///
/// In a window that became too narrow only the page being kept changes to the
/// app's layout. The ones below it are out of sight and are closed with it.
bool isWebPage(BuildContext context) =>
    WebNav._isAround(context) &&
    (useWebDesign(context) ||
        !const {
          webCheckoutPage,
          webFormPage,
        }.contains(ModalRoute.settingsOf(context)?.name));

/// Page width for screens that fill the window on the website and are kept
/// narrow in the app.
double webMaxWidth(BuildContext context, [double app = PageWidth.reading]) =>
    isWebPage(context) ? double.infinity : app;

/// Where the header, footer and page links lead. The buyer and creator
/// dashboards and the signed-out landing page each supply their own.
class WebNav {
  final VoidCallback home;
  final void Function({String? category, String? query}) shop;
  final VoidCallback creators;
  final VoidCallback stories;
  final VoidCallback about;
  final VoidCallback wishlist;
  final VoidCallback cart;
  final VoidCallback notifications;
  final VoidCallback account;
  final VoidCallback orders;
  final VoidCallback addresses;
  final VoidCallback support;
  final VoidCallback terms;
  final VoidCallback privacy;
  final VoidCallback guide;
  final ValueChanged<Product> product;
  final ValueChanged<PublicCreator> creator;

  const WebNav({
    required this.home,
    required this.shop,
    required this.creators,
    required this.stories,
    required this.about,
    required this.wishlist,
    required this.cart,
    required this.notifications,
    required this.account,
    required this.orders,
    required this.addresses,
    required this.support,
    required this.terms,
    required this.privacy,
    required this.guide,
    required this.product,
    required this.creator,
  });

  static bool _isAround(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_WebNavScope>() != null;

  static WebNav of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WebNavScope>()!.nav;
}

class _WebNavScope extends InheritedWidget {
  final WebNav nav;

  const _WebNavScope({required this.nav, required super.child});

  @override
  bool updateShouldNotify(_WebNavScope oldWidget) => oldWidget.nav != nav;
}

/// Quick fade between website pages. [name] marks the page for the header.
class WebRoute<T> extends PageRouteBuilder<T> {
  WebRoute({String? name, required WidgetBuilder builder})
    : super(
        settings: RouteSettings(name: name),
        transitionDuration: const Duration(milliseconds: 180),
        reverseTransitionDuration: const Duration(milliseconds: 120),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      );
}

/// Knows which page is on top, for the highlighted link in the header.
class WebPageObserver extends NavigatorObserver {
  final ValueNotifier<String?> current = ValueNotifier(null);

  void _show(Route<dynamic>? route) {
    if (route is! PageRoute) return;
    final name = route.settings.name;
    // Navigator callbacks can run during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) => current.value = name);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _show(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _show(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _show(previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _show(newRoute);
}

/// Header on top, and below it a navigator of its own, so the header stays in
/// place while pages change.
class WebShell extends StatelessWidget {
  final WebNav nav;
  final Widget header;
  final WidgetBuilder home;
  final GlobalKey<NavigatorState> navigatorKey;
  final WebPageObserver observer;

  const WebShell({
    super.key,
    required this.nav,
    required this.header,
    required this.home,
    required this.navigatorKey,
    required this.observer,
  });

  @override
  Widget build(BuildContext context) => _WebNavScope(
    nav: nav,
    child: Theme(
      data: BuyerTheme.data.copyWith(
        snackBarTheme: BuyerTheme.data.snackBarTheme.copyWith(width: 460),
      ),
      child: Scaffold(
        backgroundColor: BuyerColors.paper,
        body: Column(
          children: [
            // Hidden while a page is kept open in a window that has become
            // too narrow for the website.
            if (useWebDesign(context)) header,
            Expanded(
              // The browser's back button closes the page on top first.
              child: NavigatorPopHandler<Object?>(
                onPopWithResult: (_) => navigatorKey.currentState?.maybePop(),
                child: Navigator(
                  key: navigatorKey,
                  observers: [observer],
                  onGenerateRoute: (_) =>
                      WebRoute<void>(name: 'home', builder: home),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Centres content the way every page of the site does.
class WebWidth extends StatelessWidget {
  final double max;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const WebWidth({
    super.key,
    this.max = 1240,
    this.padding = EdgeInsets.zero,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: max),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Padding(
          padding: padding,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}

/// A scrolling page that ends with the footer.
class WebPage extends StatefulWidget {
  /// Full-width band above the content.
  final Widget? hero;
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  const WebPage({
    super.key,
    this.hero,
    required this.child,
    this.maxWidth = 1240,
    this.padding = const EdgeInsets.symmetric(vertical: 40),
  });

  @override
  State<WebPage> createState() => _WebPageState();
}

class _WebPageState extends State<WebPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: BuyerTheme.data,
    child: Scaffold(
      backgroundColor: BuyerColors.paper,
      body: LayoutBuilder(
        builder: (context, window) => Scrollbar(
          controller: _scroll,
          child: SingleChildScrollView(
            controller: _scroll,
            // On a short page the footer sits at the bottom of the window.
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: window.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ?widget.hero,
                      WebWidth(
                        max: widget.maxWidth,
                        padding: widget.padding,
                        child: widget.child,
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: WebFooter(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The top of a form that opens over the studio: a way back and a title.
class WebFormTitle extends StatelessWidget {
  final String backLabel;
  final String title;
  final String subtitle;

  const WebFormTitle({
    super.key,
    required this.backLabel,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      WebLink(
        backLabel,
        back: true,
        size: 12,
        onTap: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(height: 8),
      Text(title, style: webDisplay(30, height: 1.2)),
      const SizedBox(height: 4),
      Text(subtitle, style: webSans(13)),
    ],
  );
}

/// Two columns where the shorter one stays in view while the page scrolls.
class WebColumns extends StatefulWidget {
  final Widget main;
  final Widget side;

  /// Fixed width of [side]; null splits the space by [mainFlex]/[sideFlex].
  final double? sideWidth;
  final int mainFlex;
  final int sideFlex;
  final double gap;
  final bool sideFirst;
  final bool sticky;

  const WebColumns({
    super.key,
    required this.main,
    required this.side,
    this.sideWidth,
    this.mainFlex = 105,
    this.sideFlex = 95,
    this.gap = 32,
    this.sideFirst = false,
    this.sticky = true,
  });

  @override
  State<WebColumns> createState() => _WebColumnsState();
}

class _WebColumnsState extends State<WebColumns> {
  final _row = GlobalKey();
  final _side = GlobalKey();
  final _shift = ValueNotifier<double>(0);
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_follow);
    _position = Scrollable.maybeOf(context)?.position;
    if (widget.sticky) _position?.addListener(_follow);
  }

  @override
  void dispose() {
    _position?.removeListener(_follow);
    _shift.dispose();
    super.dispose();
  }

  void _follow() {
    final row = _row.currentContext?.findRenderObject();
    final side = _side.currentContext?.findRenderObject();
    final view = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (row is! RenderBox ||
        side is! RenderBox ||
        view is! RenderBox ||
        !row.hasSize ||
        !side.hasSize) {
      return;
    }
    final top = row.localToGlobal(Offset.zero, ancestor: view).dy;
    final room = math.max(0.0, row.size.height - side.size.height);
    _shift.value = (24 - top).clamp(0.0, room);
  }

  @override
  Widget build(BuildContext context) {
    final child = ValueListenableBuilder(
      valueListenable: _shift,
      builder: (_, shift, child) =>
          Transform.translate(offset: Offset(0, shift), child: child),
      child: KeyedSubtree(key: _side, child: widget.side),
    );
    final side = widget.sideWidth == null
        ? Expanded(flex: widget.sideFlex, child: child)
        : SizedBox(width: widget.sideWidth, child: child);
    final main = Expanded(flex: widget.mainFlex, child: widget.main);
    return Row(
      key: _row,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widget.sideFirst
          ? [side, SizedBox(width: widget.gap), main]
          : [main, SizedBox(width: widget.gap), side],
    );
  }
}

/// One entry of the menu under the person's name.
typedef WebMenuItem = ({String label, VoidCallback onTap});

/// The bar at the top of every page.
class WebHeader extends StatefulWidget {
  final WebNav nav;
  final ValueNotifier<String?>? page;

  /// Null while signed out: a "Sign in" button takes the menu's place.
  final String? userName;
  final String userEmail;
  final List<WebMenuItem> menu;
  final VoidCallback? onSignOut;
  final VoidCallback? onSignIn;
  final int unread;
  final int wishlistCount;
  final int cartCount;

  /// Creators have no cart or wishlist.
  final bool showShopping;

  /// Lets the first-time tour point at parts of the header, by name: search,
  /// Shop, Notifications, Wishlist, Cart, menu.
  final Map<String, GlobalKey> keys;

  const WebHeader({
    super.key,
    required this.nav,
    this.page,
    this.userName,
    this.userEmail = '',
    this.menu = const [],
    this.onSignOut,
    this.onSignIn,
    this.unread = 0,
    this.wishlistCount = 0,
    this.cartCount = 0,
    this.showShopping = true,
    this.keys = const {},
  });

  @override
  State<WebHeader> createState() => _WebHeaderState();
}

class _WebHeaderState extends State<WebHeader> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nav = widget.nav;
    final width = MediaQuery.sizeOf(context).width;
    return Theme(
      data: BuyerTheme.data,
      child: Material(
        color: BuyerColors.paper,
        shape: const Border(bottom: BorderSide(color: BuyerColors.line)),
        child: SizedBox(
          height: 72,
          child: WebWidth(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                WebLogo(onTap: nav.home),
                // Shrinks when the browser shows larger text.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ListenableBuilder(
                      listenable: widget.page ?? _search,
                      builder: (_, _) => Row(
                        children: [
                          for (final (label, page, open) in [
                            ('Shop', 'shop', () => nav.shop()),
                            ('Creators', 'creators', nav.creators),
                            ('Stories', 'stories', nav.stories),
                            ('About', 'about', nav.about),
                          ])
                            Padding(
                              key: widget.keys[label],
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: WebHover(
                                onTap: open,
                                builder: (_, hovering) => Text(
                                  label.toUpperCase(),
                                  style: webSans(
                                    12,
                                    weight: FontWeight.w700,
                                    spacing: 12 * 0.16,
                                    color:
                                        hovering || widget.page?.value == page
                                        ? BuyerColors.maroon
                                        : BuyerColors.body,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (width >= 1280)
                  SizedBox(
                    key: widget.keys['search'],
                    width: 240,
                    child: WebSearchField(
                      controller: _search,
                      hint: 'Search products, categories or creators',
                      onSubmitted: (text) {
                        if (text.trim().isEmpty) return;
                        nav.shop(query: text.trim());
                        _search.clear();
                      },
                    ),
                  ),
                Row(
                  children: [
                    _HeaderIcon(
                      key: widget.keys['Notifications'],
                      glyph: WebGlyph.bell,
                      label: 'Notifications',
                      count: widget.unread,
                      onTap: nav.notifications,
                    ),
                    if (widget.showShopping) ...[
                      _HeaderIcon(
                        key: widget.keys['Wishlist'],
                        glyph: WebGlyph.heart,
                        label: 'Wishlist',
                        count: widget.wishlistCount,
                        color: WebColors.pink,
                        onTap: nav.wishlist,
                      ),
                      _HeaderIcon(
                        key: widget.keys['Cart'],
                        glyph: WebGlyph.bag,
                        label: 'Cart',
                        count: widget.cartCount,
                        onTap: nav.cart,
                      ),
                    ],
                    const SizedBox(width: 12),
                    if (widget.userName == null)
                      WebButton(
                        'Sign in',
                        leading: WebGlyph.person,
                        onPressed: widget.onSignIn,
                      )
                    else
                      _UserMenu(key: widget.keys['menu'], header: widget),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final WebGlyph glyph;
  final String label;
  final int count;
  final Color color;
  final VoidCallback onTap;

  const _HeaderIcon({
    super.key,
    required this.glyph,
    required this.label,
    required this.count,
    this.color = BuyerColors.maroon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: IconButton(
      tooltip: label,
      onPressed: onTap,
      hoverColor: BuyerColors.sand,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: color,
        label: Text(count > 99 ? '99+' : '$count'),
        child: WebIcon(glyph, color: BuyerColors.maroonDeep),
      ),
    ),
  );
}

class _UserMenu extends StatelessWidget {
  final WebHeader header;

  const _UserMenu({super.key, required this.header});

  @override
  Widget build(BuildContext context) {
    final name = header.userName!.trim();
    final first = name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Account menu',
      offset: const Offset(0, 48),
      color: BuyerColors.card,
      constraints: const BoxConstraints.tightFor(width: 240),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: BuyerColors.line),
      ),
      onSelected: (open) => open(),
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? 'Signed in' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: webSans(
                  13,
                  color: BuyerColors.ink,
                  weight: FontWeight.w600,
                ),
              ),
              Text(
                header.userEmail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: webSans(11, color: BuyerColors.muted),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        for (final item in header.menu)
          PopupMenuItem(
            value: item.onTap,
            height: 36,
            child: Text(item.label, style: webSans(13)),
          ),
        if (header.onSignOut != null) ...[
          const PopupMenuDivider(height: 1),
          PopupMenuItem(
            value: header.onSignOut,
            child: Text(
              'Sign out',
              style: webSans(
                13,
                color: BuyerColors.maroon,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
        decoration: const ShapeDecoration(
          color: BuyerColors.card,
          shape: StadiumBorder(side: BorderSide(color: BuyerColors.line)),
        ),
        child: Row(
          children: [
            WebAvatar(url: '', name: name.isEmpty ? 'U' : name, size: 28),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 90),
              child: Text(
                first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: webSans(
                  12,
                  color: BuyerColors.maroonDeep,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round mark, name and tagline.
class WebLogo extends StatelessWidget {
  final VoidCallback? onTap;

  /// On a dark or pink background.
  final bool light;

  const WebLogo({super.key, this.onTap, this.light = false});

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: light ? 44 : 40,
          height: light ? 44 : 40,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: light ? WebColors.paper(0.2) : BuyerColors.goldSoft,
            ),
          ),
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MadeByHands',
              style: webDisplay(
                18,
                height: 1.1,
                color: light ? BuyerColors.paper : BuyerColors.maroonDeep,
                weight: light ? FontWeight.w400 : FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'HANDMADE MARKETPLACE',
              style: webSans(
                9,
                height: 1,
                color: light ? WebColors.paper(0.5) : BuyerColors.gold,
                weight: light ? FontWeight.w400 : FontWeight.w600,
                spacing: 9 * 0.3,
              ),
            ),
          ],
        ),
      ],
    );
    return onTap == null
        ? row
        : WebHover(
            onTap: onTap,
            label: 'MadeByHands home',
            builder: (_, _) => row,
          );
  }
}

class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = WebNav.of(context);
    Widget column(String title, List<(String, VoidCallback)> links) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebEyebrow(title, tracking: 0.22, color: WebColors.paper(0.5)),
        const SizedBox(height: 16),
        for (final (label, open) in links)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: WebLink(
              label,
              onTap: open,
              weight: FontWeight.w400,
              color: WebColors.paper(0.8),
              hoverColor: BuyerColors.paper,
            ),
          ),
      ],
    );
    final small = webSans(11, color: WebColors.paper(0.5));
    return ColoredBox(
      color: WebColors.footer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WebWidth(
            padding: const EdgeInsets.symmetric(vertical: 56),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: WebLogo(light: true),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'A creator-first marketplace where independent '
                        'artisans sell their work directly, with the story '
                        'behind it.',
                        style: webSans(
                          13,
                          height: 1.625,
                          color: WebColors.paper(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 40),
                Expanded(
                  child: column('Shop', [
                    ('All pieces', () => nav.shop()),
                    ('Creators', nav.creators),
                    ('Stories & facts', nav.stories),
                    ('Wishlist', nav.wishlist),
                  ]),
                ),
                const SizedBox(width: 40),
                Expanded(
                  child: column('Your account', [
                    ('My orders', nav.orders),
                    ('Saved addresses', nav.addresses),
                    ('Help & support', nav.support),
                    ('How to use MadeByHands', nav.guide),
                  ]),
                ),
                const SizedBox(width: 40),
                Expanded(
                  child: column('Company', [
                    ('About MadeByHands', nav.about),
                    ('Terms & conditions', nav.terms),
                    ('Privacy policy', nav.privacy),
                    (supportEmail, () => writeToSupport(context)),
                  ]),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: WebColors.paper(0.1)),
          WebWidth(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '© ${DateTime.now().year} MadeByHands. Handmade in India.',
                    style: small,
                  ),
                ),
                Text('Payments secured by Razorpay', style: small),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
