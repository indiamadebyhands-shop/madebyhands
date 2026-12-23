import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:madebyhands/core/widgets/page_width.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:madebyhands/core/widgets/discard_guard.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_notification.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/creator/presentation/pages/add_product_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_notifications_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_verification_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/manage_bank_account_page.dart';
import 'package:madebyhands/features/creator/presentation/views/creator_earnings_view.dart';
import 'package:madebyhands/features/creator/presentation/views/creator_home_view.dart';
import 'package:madebyhands/features/creator/presentation/views/creator_orders_view.dart';
import 'package:madebyhands/features/creator/presentation/views/creator_products_view.dart';
import 'package:madebyhands/features/creator/presentation/views/creator_profile_view.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/presentation/coach_tour.dart';
import 'package:madebyhands/features/guide/presentation/user_guide_page.dart';
import 'package:madebyhands/features/support/presentation/pages/support_center_page.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:flutter/services.dart';
import 'package:madebyhands/core/constants/share_links.dart';
import 'package:madebyhands/core/legal/terms_document.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/views/profile_tab.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_order.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_product.dart';
import 'package:madebyhands/features/orders/domain/order_status.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/web/web_icons.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';
import 'package:madebyhands/features/web/web_studio.dart';
import 'package:madebyhands/features/web/web_public_pages.dart';
import 'package:madebyhands/features/web/web_shop_pages.dart';

part 'creator_studio_web.dart';

class CreatorDashboardPage extends StatefulWidget {
  final UserEntity user;

  const CreatorDashboardPage({super.key, required this.user});

  @override
  State<CreatorDashboardPage> createState() => _CreatorDashboardPageState();
}

class _CreatorDashboardPageState extends State<CreatorDashboardPage> {
  int _selectedIndex = 0;
  final Set<int> _visited = {0};
  String? _shownWarningKey;
  bool _warningDialogOpen = false;
  late int _moderationLevel;
  late String _moderationReason;
  late final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>
  _moderationSubscription;

  final _bellKey = GlobalKey();
  final _helpKey = GlobalKey();
  final _productsTabKey = GlobalKey();
  final _ordersTabKey = GlobalKey();
  final _earningsTabKey = GlobalKey();
  final _profileTabKey = GlobalKey();

  late final List<TourStop> _tour = [
    const TourStop(
      'Welcome to your studio!',
      'Here is a quick look around. This page shows your sales and what to do next.',
    ),
    TourStop(
      'Products',
      'Add products here, change stock, or hide a product. You can add one once you are verified.',
      target: _productsTabKey,
    ),
    TourStop(
      'Orders',
      'New orders arrive here. Accept them, ship them and add the Tracking ID.',
      target: _ordersTabKey,
    ),
    TourStop(
      'Earnings',
      'See what you have earned and what has been paid to you.',
      target: _earningsTabKey,
    ),
    TourStop(
      'Profile',
      'Edit your studio, get verified and add the bank account we pay into.',
      target: _profileTabKey,
    ),
    TourStop(
      'Notifications',
      'New orders, product approvals and payouts show up here.',
      target: _bellKey,
    ),
    TourStop(
      'Stuck?',
      'Tap the question mark any time for picture guides, or to talk to our team.',
      target: _helpKey,
    ),
  ];

  /// The same tour for the website, where the tabs have other names.
  late final List<TourStop> _webTour = [
    _tour[0],
    TourStop('Listings', _tour[1].text, target: _webTabKeys[1]),
    TourStop('Orders', _tour[2].text, target: _webTabKeys[2]),
    TourStop('Earnings', _tour[3].text, target: _webTabKeys[3]),
    TourStop('Storefront', _tour[4].text, target: _webTabKeys[5]),
    TourStop('Notifications', _tour[5].text, target: _bellKey),
    TourStop(
      'Stuck?',
      'Open this menu any time for picture guides, or to talk to our team.',
      target: _helpKey,
    ),
  ];

  // The website opens its pages inside a shell of its own, below the header.
  final _webNavigator = GlobalKey<NavigatorState>();
  final _webPages = WebPageObserver();
  final _webTab = ValueNotifier(0);
  final _webTabKeys = [for (final _ in _webTabs) GlobalKey()];

  /// Rebuilds the studio page, which lives in a route of its own.
  final _studioChanges = ValueNotifier(0);

  // Read once, for the numbers in the studio banner, tabs and header.
  final _products = ValueNotifier<List<CreatorProduct>?>(null);
  final _orders = ValueNotifier<List<CreatorOrder>?>(null);
  final _unread = ValueNotifier(0);
  final _studioFeeds = <StreamSubscription<Object?>>[];

  static const List<String> _titles = [
    'Artisan Dashboard',
    'My Products',
    'Manage Orders',
    'Earnings',
    'My Profile',
  ];

  @override
  void initState() {
    super.initState();
    guideRequests.addListener(_handleGuideRequest);
    _webPages.current.addListener(_onWebPageChanged);
    _moderationLevel = widget.user.creatorModerationLevel;
    _moderationReason = widget.user.creatorModerationReason;
    _moderationSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid)
        .snapshots()
        .listen(_onModerationSnapshot);
  }

  void _onModerationSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    if (!mounted) return;
    final data = snapshot.data();
    final level =
        (data?['creatorModerationLevel'] as num?)?.toInt() ??
        widget.user.creatorModerationLevel;
    final reason =
        data?['creatorModerationReason'] as String? ??
        widget.user.creatorModerationReason;
    if (level != _moderationLevel || reason != _moderationReason) {
      setState(() {
        _moderationLevel = level;
        _moderationReason = reason;
      });
      _studioChanges.value++;
    }
    _scheduleWarningDialog(
      level: level,
      reason: reason,
      issuedAt: data?['creatorModerationIssuedAt'],
    );
  }

  @override
  void dispose() {
    guideRequests.removeListener(_handleGuideRequest);
    _moderationSubscription.cancel();
    for (final feed in _studioFeeds) {
      feed.cancel();
    }
    _webPages.current.dispose();
    _webTab.dispose();
    _studioChanges.dispose();
    _products.dispose();
    _orders.dispose();
    _unread.dispose();
    super.dispose();
  }

  NavigatorState get _navigator =>
      _webNavigator.currentState ?? Navigator.of(context);

  bool get _isWebOpen => _webNavigator.currentState != null;

  void _push(Widget page, {String? name}) => _navigator.push(
    _isWebOpen
        ? WebRoute<void>(name: name, builder: (_) => page)
        : MaterialPageRoute<void>(builder: (_) => page),
  );

  /// Opens a website page, unless it is already the one on top.
  void _openWeb(String name, Widget page) {
    if (_webPages.current.value != name) _push(page, name: name);
  }

  /// A half-filled form must survive the window being made narrower.
  bool _isWeb(BuildContext context) =>
      useWebDesign(context) || _webPages.current.value == webFormPage;

  void _onWebPageChanged() {
    if (mounted && !useWebDesign(context)) setState(() {});
  }

  void _openTab(int index) =>
      DiscardGuard.leave(context, () => _showTab(index));

  void _showTab(int index) {
    _navigator.popUntil((route) => route.isFirst);
    _webTab.value = index;
    // Where the app would be, should the window become narrow.
    _selectedIndex = switch (index) {
      4 => 0,
      5 => 4,
      _ => index,
    };
    _visited.add(_selectedIndex);
  }

  void _switchToBuyer() {
    final profile = context.read<CreatorBloc>().state.profile;
    if (profile == null) return;
    DiscardGuard.leave(
      context,
      () => switchCreatorToBuyer(context, widget.user, profile),
    );
  }

  void _openStorefront() {
    final profile = context.read<CreatorBloc>().state.profile;
    if (profile == null) return;
    _openWeb(
      'storefront',
      ValueListenableBuilder(
        valueListenable: _products,
        builder: (_, products, _) {
          final live = [
            for (final product in products ?? const <CreatorProduct>[])
              if (product.isApproved && product.isActive) product,
          ];
          return WebStorefrontPage(
            creator: publicCreatorOf(profile),
            products: [
              for (final product in live) publicProductOf(product, profile),
            ],
            userId: null,
            onProductTap: (tapped) => _push(
              AddProductPage(
                profile: profile,
                initialProduct: live.firstWhere(
                  (product) => product.id == tapped.id,
                ),
              ),
              name: webFormPage,
            ),
          );
        },
      ),
    );
  }

  Future<void> _copyStudioLink(CreatorProfile profile) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
      ClipboardData(text: ShareLinks.creator(profile.uid).toString()),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Studio link copied')));
  }

  Future<void> _signOut() async {
    final bloc = context.read<AuthBloc>();
    if (await confirmSignOut(context)) bloc.add(AuthLogoutRequested());
  }

  /// Shopping needs the buyer side, so those links offer to switch.
  late final WebNav _webNav = WebNav(
    home: () => _openTab(0),
    shop: ({category, query}) => _switchToBuyer(),
    creators: _switchToBuyer,
    stories: () => _openWeb('stories', const WebStoriesPage()),
    about: () => _openWeb('about', const WebAboutPage()),
    wishlist: _switchToBuyer,
    cart: _switchToBuyer,
    notifications: () => _openTab(4),
    account: () => _openTab(5),
    orders: () => _openTab(2),
    addresses: _switchToBuyer,
    support: _openSupport,
    terms: () => _openWeb('terms', const WebLegalPage(LegalDocument.terms)),
    privacy: () =>
        _openWeb('privacy', const WebLegalPage(LegalDocument.privacy)),
    guide: () => _openWeb(
      'guide',
      const UserGuidePage(activeAudience: GuideAudience.creator),
    ),
    product: (_) => _switchToBuyer(),
    creator: (_) => _switchToBuyer(),
  );

  void _watchStudio(String uid) {
    if (_studioFeeds.isNotEmpty) return;
    final repository = serviceLocator<CreatorRepository>();
    _studioFeeds.addAll([
      repository
          .watchCreatorProducts(uid)
          .listen((products) => _products.value = products, onError: (_) {}),
      repository
          .watchCreatorOrders(uid)
          .listen((orders) => _orders.value = orders, onError: (_) {}),
      repository
          .watchNotifications(uid)
          .listen(
            (notifications) => _unread.value = notifications
                .where((notification) => !notification.isRead)
                .length,
            onError: (_) {},
          ),
    ]);
  }

  Widget _buildWebsite(CreatorProfile profile) {
    _watchStudio(profile.uid);
    return TourHost(
      id: 'creator_tour',
      stops: _webTour,
      onBeforeStart: () => _openTab(0),
      child: WebShell(
        nav: _webNav,
        navigatorKey: _webNavigator,
        observer: _webPages,
        home: (_) => _WebStudio(page: this),
        header: ValueListenableBuilder(
          valueListenable: _unread,
          builder: (_, unread, _) => WebHeader(
            nav: _webNav,
            page: _webPages.current,
            userName: profile.name.isEmpty ? widget.user.name : profile.name,
            userEmail: widget.user.email,
            unread: unread,
            showShopping: false,
            keys: {'Notifications': _bellKey, 'menu': _helpKey},
            menu: [
              (label: 'Your studio', onTap: _webNav.home),
              (label: 'Orders', onTap: _webNav.orders),
              (label: 'Storefront', onTap: _webNav.account),
              (label: 'Notifications', onTap: _webNav.notifications),
              (label: 'Help & support', onTap: _webNav.support),
              (label: 'How to use the app', onTap: _webNav.guide),
              (
                label: widget.user.hasBuyerRole
                    ? 'Switch to buyer account'
                    : 'Make a buyer account',
                onTap: _switchToBuyer,
              ),
            ],
            onSignOut: _signOut,
          ),
        ),
      ),
    );
  }

  bool get _hasWarning => _moderationLevel > 0 && _moderationLevel < 3;

  void _openSupport() {
    final page = SupportCenterPage(
      user: widget.user,
      repository: serviceLocator(),
    );
    _isWebOpen ? _openWeb('support', page) : _push(page);
  }

  /// The setup checklist and "Take me there" in the user guide.
  void _handleGuideRequest() {
    final request = guideRequests.value;
    final profile = context.read<CreatorBloc>().state.profile;
    if (request == null || profile == null) return;
    guideRequests.value = null;
    switch (request) {
      case GuideDestination.creatorHome:
        _select(0);
      case GuideDestination.products:
        _select(1);
      case GuideDestination.creatorOrders:
        _select(2);
      case GuideDestination.earnings:
        _select(3);
      case GuideDestination.creatorSupport:
        _openSupport();
      case GuideDestination.verification:
        _push(CreatorVerificationPage(profile: profile));
      case GuideDestination.payoutDetails:
        _push(ManageBankAccountPage(profile: profile));
      case GuideDestination.addProduct:
        _select(1);
        // Otherwise the Products tab explains why adding is not possible.
        if (profile.isVerified && _moderationLevel < 2) {
          _push(AddProductPage(profile: profile), name: webFormPage);
        }
      default:
        break;
    }
  }

  void _select(int index) {
    if (_isWebOpen) return _openTab(index == 4 ? 5 : index);
    setState(() {
      _selectedIndex = index;
      _visited.add(index);
    });
  }

  Widget _view(int index, CreatorProfile profile, int moderationLevel) {
    if (!_visited.contains(index)) return const SizedBox.shrink();
    return switch (index) {
      0 => CreatorHomeView(profile: profile),
      1 => CreatorProductsView(
        profile: profile,
        canAddProducts: moderationLevel < 2,
      ),
      2 => CreatorOrdersView(profile: profile),
      3 => CreatorEarningsView(creatorId: profile.uid),
      _ => CreatorProfileView(profile: profile, user: widget.user),
    };
  }

  void _scheduleWarningDialog({
    required int level,
    required String reason,
    Object? issuedAt,
  }) {
    if (level < 1 || level > 2) {
      _shownWarningKey = null;
      return;
    }
    final key = '$level|$reason|$issuedAt';
    if (_shownWarningKey == key) return;
    _shownWarningKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _showModerationWarning(level: level, reason: reason);
    });
  }

  Future<void> _showModerationWarning({
    required int level,
    required String reason,
  }) async {
    if (_warningDialogOpen || !mounted) return;
    _warningDialogOpen = true;
    final warningColor = level == 1
        ? Colors.amber.shade800
        : Colors.red.shade700;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: const Color(0xFFFAF6EE),
          titlePadding: const EdgeInsets.fromLTRB(24, 18, 8, 0),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: warningColor, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  level == 1 ? 'First warning' : 'Second warning',
                  style: TextStyle(
                    color: warningColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Reason',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                reason.trim().isEmpty ? 'No reason provided.' : reason.trim(),
              ),
              const SizedBox(height: 16),
              Text(
                level == 1
                    ? 'Please resolve this issue within 24 hours. The next warning may restrict your storefront.'
                    : 'Please resolve this issue within 24 hours. Your storefront and products are hidden, and you cannot add new products.',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    } finally {
      _warningDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CreatorBloc, CreatorState>(
      // One place surfaces the outcome of every creator write.
      listenWhen: (previous, current) =>
          previous.actionId != current.actionId &&
          current.actionStatus != CreatorActionStatus.inProgress &&
          current.action != CreatorAction.saveProfile &&
          current.action != CreatorAction.submitVerification &&
          current.action != CreatorAction.saveProduct &&
          current.action != CreatorAction.saveBankAccount,
      listener: (context, state) {
        final message = state.actionMessage;
        if (message == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: state.actionStatus == CreatorActionStatus.failure
                ? Colors.red.shade700
                : null,
          ),
        );
      },
      child: BlocSelector<CreatorBloc, CreatorState, CreatorProfile?>(
        selector: (state) => state.profile,
        builder: (context, profile) {
          if (profile == null) {
            return const Scaffold(
              backgroundColor: Color(0xFFFAF6EE),
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF8B261D)),
              ),
            );
          }
          if (_isWeb(context)) return _buildWebsite(profile);
          return TourHost(
            id: 'creator_tour',
            stops: _tour,
            onBeforeStart: () => _select(0),
            child: BuyerBackground(
              maxWidth: double.infinity,
              child: Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  title: Text(
                    _titles[_selectedIndex],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8B261D),
                    ),
                  ),
                  iconTheme: const IconThemeData(color: Color(0xFF8B261D)),
                  centerTitle: true,
                  leading: _hasWarning
                      ? IconButton(
                          tooltip: 'View account warning',
                          onPressed: () => _showModerationWarning(
                            level: _moderationLevel,
                            reason: _moderationReason,
                          ),
                          icon: Icon(
                            Icons.warning_amber_rounded,
                            color: _moderationLevel == 1
                                ? Colors.amber.shade800
                                : Colors.red.shade700,
                          ),
                        )
                      : null,
                  actions: [
                    _NotificationButton(key: _bellKey, creatorUid: profile.uid),
                    PopupMenuButton<VoidCallback>(
                      key: _helpKey,
                      tooltip: 'Help & support',
                      onSelected: (open) => open(),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: () => _push(
                            const UserGuidePage(
                              activeAudience: GuideAudience.creator,
                            ),
                          ),
                          child: const Text('How to use the app'),
                        ),
                        PopupMenuItem(
                          value: _openSupport,
                          child: const Text('Contact support'),
                        ),
                      ],
                      icon: const Icon(
                        Icons.help_outline,
                        color: Color(0xFF8B261D),
                      ),
                    ),
                  ],
                ),
                body: PageWidth(
                  maxWidth: PageWidth.dashboard,
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      for (var i = 0; i < _titles.length; i++)
                        _view(i, profile, _moderationLevel),
                    ],
                  ),
                ),
                bottomNavigationBar: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFFFAF6EE),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    child: NavigationBarTheme(
                      data: NavigationBarThemeData(
                        height: 78,
                        backgroundColor: const Color(0xFFFAF6EE),
                        indicatorColor: const Color(0xFFF2DEDD),
                        iconTheme: WidgetStateProperty.resolveWith((states) {
                          return IconThemeData(
                            color: states.contains(WidgetState.selected)
                                ? const Color(0xFF8B261D)
                                : const Color(
                                    0xFF8B261D,
                                  ).withValues(alpha: 0.55),
                          );
                        }),
                        labelTextStyle: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          return GoogleFonts.montserrat(
                            fontSize: 10.5,
                            fontWeight: states.contains(WidgetState.selected)
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: states.contains(WidgetState.selected)
                                ? const Color(0xFF8B261D)
                                : const Color(
                                    0xFF8B261D,
                                  ).withValues(alpha: 0.6),
                          );
                        }),
                      ),
                      child: ColoredBox(
                        color: const Color(0xFFFAF6EE),
                        child: PageWidth(
                          // "Dashboard" must stay on one line on small phones.
                          child: MediaQuery.withNoTextScaling(
                            child: NavigationBar(
                              height: 78,
                              selectedIndex: _selectedIndex,
                              onDestinationSelected: _select,
                              destinations: [
                                const NavigationDestination(
                                  icon: Icon(Icons.dashboard_outlined),
                                  selectedIcon: Icon(Icons.dashboard),
                                  label: 'Dashboard',
                                ),
                                NavigationDestination(
                                  key: _productsTabKey,
                                  icon: const Icon(Icons.inventory_2_outlined),
                                  selectedIcon: const Icon(Icons.inventory_2),
                                  label: 'Products',
                                ),
                                NavigationDestination(
                                  key: _ordersTabKey,
                                  icon: const Icon(Icons.shopping_bag_outlined),
                                  selectedIcon: const Icon(Icons.shopping_bag),
                                  label: 'Orders',
                                ),
                                NavigationDestination(
                                  key: _earningsTabKey,
                                  icon: const Icon(Icons.payments_outlined),
                                  selectedIcon: const Icon(Icons.payments),
                                  label: 'Earnings',
                                ),
                                NavigationDestination(
                                  key: _profileTabKey,
                                  icon: const Icon(Icons.person_outline),
                                  selectedIcon: const Icon(Icons.person),
                                  label: 'Profile',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotificationButton extends StatefulWidget {
  final String creatorUid;

  const _NotificationButton({super.key, required this.creatorUid});

  @override
  State<_NotificationButton> createState() => _NotificationButtonState();
}

class _NotificationButtonState extends State<_NotificationButton> {
  late final Stream<List<CreatorNotification>> _notifications =
      serviceLocator<CreatorRepository>().watchNotifications(widget.creatorUid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CreatorNotification>>(
      stream: _notifications,
      builder: (context, snapshot) {
        final unread = snapshot.data?.where((n) => !n.isRead).length ?? 0;
        return IconButton(
          tooltip: 'Notifications',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  CreatorNotificationsPage(creatorUid: widget.creatorUid),
            ),
          ),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text(unread > 99 ? '99+' : '$unread'),
            backgroundColor: Colors.redAccent,
            child: const Icon(
              Icons.notifications_outlined,
              color: Color(0xFF8B261D),
            ),
          ),
        );
      },
    );
  }
}
