import 'dart:async';

import 'package:flutter/material.dart';
import 'package:madebyhands/core/widgets/page_width.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:madebyhands/core/services/notification_routing.dart';
import 'package:madebyhands/core/widgets/discard_guard.dart';
import 'package:madebyhands/features/buyer/domain/reorder_plan.dart';
import 'package:madebyhands/core/constants/share_links.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/auth/presentation/widgets/account_switch_confirmation.dart';
import 'package:madebyhands/features/buyer/domain/entities/buyer_order.dart';
import 'package:madebyhands/features/buyer/domain/entities/buyer_product_notification.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/entities/public_creator.dart';
import 'package:madebyhands/features/buyer/domain/entities/saved_address.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_cubit.dart';
import 'package:madebyhands/features/buyer/presentation/pages/order_history_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_notifications_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_account_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/category_details_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/checkout_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/product_details_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/public_creator_storefront_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/saved_addresses_page.dart';
import 'package:madebyhands/features/buyer/presentation/views/cart_tab.dart';
import 'package:madebyhands/features/buyer/presentation/views/home_tab.dart';
import 'package:madebyhands/features/buyer/presentation/views/profile_tab.dart';
import 'package:madebyhands/features/buyer/presentation/views/saved_tab.dart';
import 'package:madebyhands/features/buyer/presentation/views/search_tab.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_back_button.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_empty_state.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/creator/presentation/models/creator_onboarding_draft.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/guide/presentation/coach_tour.dart';
import 'package:madebyhands/features/support/presentation/pages/support_center_page.dart';
import 'package:madebyhands/features/support/presentation/widgets/support_notification_dialog.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:madebyhands/core/legal/terms_document.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/presentation/user_guide_page.dart';
import 'package:madebyhands/features/web/web_icons.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';
import 'package:madebyhands/features/web/web_cart_page.dart';
import 'package:madebyhands/features/web/web_public_pages.dart';
import 'package:madebyhands/features/web/web_shop_pages.dart';

part 'buyer_dashboard_web.dart';

class BuyerDashboardPage extends StatefulWidget {
  final UserEntity user;
  final VoidCallback onLogout;

  const BuyerDashboardPage({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<BuyerDashboardPage> createState() => _BuyerDashboardPageState();
}

class _BuyerDashboardPageState extends State<BuyerDashboardPage> {
  late final BuyerCubit _navigationCubit;
  late UserEntity _currentUser;
  SavedAddress? _selectedAddress;
  final _liveNotifications = ValueNotifier<List<BuyerProductNotification>>(
    const [],
  );
  List<BuyerProductNotification> get _notifications => _liveNotifications.value;
  final Set<String> _readNotificationIds = {};
  StreamSubscription<List<SavedAddress>>? _addressSubscription;
  StreamSubscription<List<BuyerProductNotification>>? _notificationSubscription;
  String? _pendingSharedProductId;
  String? _pendingSharedCreatorId;
  bool _navigationTransitionInProgress = false;
  bool _hasCompletedCreatorProfile = false;
  final List<int> _tabHistory = <int>[];

  /// Category the Shop tab should filter by when opened from Home.
  final ValueNotifier<String?> _shopCategory = ValueNotifier(null);
  final ValueNotifier<String?> _shopSearch = ValueNotifier(null);

  final _searchKey = GlobalKey();
  final _bellKey = GlobalKey();
  final _shopTabKey = GlobalKey();
  final _wishlistTabKey = GlobalKey();
  final _cartTabKey = GlobalKey();
  final _accountTabKey = GlobalKey();

  late final List<TourStop> _tour = [
    const TourStop(
      'Welcome to MadeByHands!',
      'Here is a quick look around. It takes less than a minute.',
    ),
    TourStop(
      'Search for anything',
      'Type a product or a category. Scroll down on this page to browse all categories.',
      target: _searchKey,
    ),
    TourStop(
      'Shop',
      'See every product, filter by category, and visit creators\' stores.',
      target: _shopTabKey,
    ),
    TourStop(
      'Wishlist',
      'Tap the heart on any product and it is kept here for later.',
      target: _wishlistTabKey,
    ),
    TourStop(
      'Cart',
      'Everything you are about to buy. You can buy from many creators and pay once.',
      target: _cartTabKey,
    ),
    TourStop(
      'Notifications',
      'New products in the categories you like show up here.',
      target: _bellKey,
    ),
    TourStop(
      'Account',
      'Track orders, reorder, save addresses, get help or start selling. '
          'Tap "How to use the app" there whenever you are stuck.',
      target: _accountTabKey,
    ),
  ];

  /// The pages of the website open inside its shell, below the header.
  final _webNavigator = GlobalKey<NavigatorState>();
  final _webPages = WebPageObserver();

  NavigatorState get _navigator =>
      _webNavigator.currentState ?? Navigator.of(context);

  Route<void> _route({required WidgetBuilder builder, String? name}) =>
      _webNavigator.currentState == null
      ? MaterialPageRoute<void>(builder: builder)
      : WebRoute<void>(name: name, builder: builder);

  late final WebNav _webNav = WebNav(
    home: () => DiscardGuard.leave(
      context,
      () => _navigator.popUntil((route) => route.isFirst),
    ),
    shop: ({category, query}) => _openWeb(
      'shop',
      WebShopPage(
        key: UniqueKey(),
        userId: _currentUser.uid,
        category: category,
        query: query,
      ),
      refresh: true,
    ),
    creators: () => _openWeb('creators', const WebCreatorsPage()),
    stories: () => _openWeb('stories', const WebStoriesPage()),
    about: () => _openWeb('about', const WebAboutPage()),
    wishlist: () =>
        _openWeb('wishlist', WebWishlistPage(userId: _currentUser.uid)),
    cart: () => _openWeb('cart', WebCartPage(onCheckout: _openCheckout)),
    notifications: _openNotifications,
    account: () => _openWeb(
      'account',
      ValueListenableBuilder(
        valueListenable: _accountChanges,
        builder: (_, _, _) => _WebAccount(page: this),
      ),
    ),
    orders: _openOrders,
    addresses: _openAddresses,
    support: _openSupport,
    terms: () => _openWeb('terms', const WebLegalPage(LegalDocument.terms)),
    privacy: () =>
        _openWeb('privacy', const WebLegalPage(LegalDocument.privacy)),
    guide: () => _openWeb(
      'guide',
      const UserGuidePage(activeAudience: GuideAudience.buyer),
    ),
    product: _openProduct,
    creator: _openCreator,
  );

  /// Rebuilds the website's account page, which lives in a route of its own.
  final _accountChanges = ValueNotifier(0);

  /// Opens a website page, unless it is already the one on top. With
  /// [refresh] the page on top is swapped for the new one.
  void _openWeb(String name, Widget page, {bool refresh = false}) {
    final route = _route(name: name, builder: (_) => page);
    if (_webPages.current.value != name) {
      _pushOnce(route);
    } else if (refresh) {
      _navigator.pushReplacement(route);
    }
  }

  /// A payment must survive the window being made narrower.
  bool _isWeb(BuildContext context) =>
      useWebDesign(context) || _webPages.current.value == webCheckoutPage;

  void _onWebPageChanged() {
    if (mounted && !useWebDesign(context)) setState(() {});
  }

  /// Opens a page the website header links to, unless it is on top already.
  void _openNamed(String name, WidgetBuilder builder) {
    final isOnTop =
        _webNavigator.currentState != null && _webPages.current.value == name;
    if (!isOnTop) _navigator.push(_route(name: name, builder: builder));
  }

  void _openAccountSettings() => _navigator.push(
    _route(
      builder: (_) => BuyerAccountPage(
        user: _currentUser,
        repository: serviceLocator(),
        onProfileUpdated: (user) {
          if (!mounted) return;
          setState(() => _currentUser = user);
          _accountChanges.value++;
        },
      ),
    ),
  );

  Future<void> _signOut() async {
    if (await confirmSignOut(context)) widget.onLogout();
  }

  void _pushOnce(Route<void> route) {
    if (_navigationTransitionInProgress || !mounted) return;
    _navigationTransitionInProgress = true;
    _navigator.push(route);
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      _navigationTransitionInProgress = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _navigationCubit = BuyerCubit();
    final sharedLink = ShareLinks.parse(Uri.base);
    _pendingSharedProductId = sharedLink.productId;
    _pendingSharedCreatorId = sharedLink.creatorId;
    // Initialize data streaming
    context.read<BuyerBloc>()
      ..add(BuyerWatchProducts())
      ..add(BuyerWatchCreators())
      ..add(BuyerWatchCategories())
      ..add(BuyerWatchFavorites(_currentUser.uid))
      ..add(BuyerWatchBlocked(_currentUser.uid))
      ..add(BuyerLoadCart(_currentUser.uid));
    _restoreReadNotifications();
    _checkCreatorProfileCompletion();
    _webPages.current.addListener(_onWebPageChanged);
    buyerTapRequests.addListener(_handleNotificationTap);
    guideRequests.addListener(_handleGuideRequest);
    // A push that opened the app may already be waiting.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _handleNotificationTap(),
    );
    final repository = context.read<BuyerBloc>().repository;
    _addressSubscription = repository.watchAddresses(_currentUser.uid).listen((
      addresses,
    ) {
      if (!mounted) return;
      final defaults = addresses.where((address) => address.isDefault);
      setState(() {
        _selectedAddress = defaults.isNotEmpty
            ? defaults.first
            : addresses.isNotEmpty
            ? addresses.first
            : null;
      });
    }, onError: (_) {});
    _notificationSubscription = repository
        .watchBuyerNotifications(_currentUser.uid)
        .listen((notifications) {
          if (!mounted) return;
          setState(() {
            _liveNotifications.value = notifications;
            final activeIds = notifications
                .map((notification) => notification.id)
                .toSet();
            _readNotificationIds.removeWhere(
              (notificationId) => !activeIds.contains(notificationId),
            );
          });
        }, onError: (_) {});
  }

  Future<void> _checkCreatorProfileCompletion() async {
    if (!_currentUser.hasCreatorRole) return;
    final cached = await CreatorProfileCompletionStore.load(_currentUser.uid);
    if (cached != null && mounted) {
      setState(() => _hasCompletedCreatorProfile = cached);
    }
    final result = await serviceLocator<CreatorRepository>().getCreatorProfile(
      _currentUser.uid,
    );
    if (!mounted) return;
    result.fold((_) {}, (profile) {
      final isCompleted = profile != null;
      setState(() => _hasCompletedCreatorProfile = isCompleted);
      _accountChanges.value++;
      CreatorProfileCompletionStore.save(
        _currentUser.uid,
        isCompleted: isCompleted,
      );
    });
  }

  Future<void> _restoreReadNotifications() async {
    List<String>? stored;
    try {
      final preferences = await SharedPreferences.getInstance();
      stored = preferences.getStringList(
        'buyer_read_notifications_${_currentUser.uid}',
      );
    } catch (_) {
      return;
    }
    if (!mounted || stored == null) return;
    final restoredIds = stored;
    setState(() => _readNotificationIds.addAll(restoredIds));
  }

  Future<void> _persistReadNotifications() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(
        'buyer_read_notifications_${_currentUser.uid}',
        _readNotificationIds.toList(),
      );
    } catch (_) {
      // Read state still remains available for the current session.
    }
  }

  @override
  void dispose() {
    buyerTapRequests.removeListener(_handleNotificationTap);
    _liveNotifications.dispose();
    guideRequests.removeListener(_handleGuideRequest);
    _webPages.current.dispose();
    _accountChanges.dispose();
    _shopCategory.dispose();
    _shopSearch.dispose();
    _navigationCubit.close();
    _addressSubscription?.cancel();
    _notificationSubscription?.cancel();
    super.dispose();
  }

  void _openProduct(Product initialProduct) {
    final buyerBloc = context.read<BuyerBloc>();
    _pushOnce(
      _route(
        builder: (_) => BlocProvider.value(
          value: buyerBloc,
          child: BlocBuilder<BuyerBloc, BuyerState>(
            buildWhen: (previous, current) =>
                previous.products != current.products ||
                previous.favoriteIds != current.favoriteIds ||
                previous.pendingFavoriteIds != current.pendingFavoriteIds ||
                previous.cartQuantities != current.cartQuantities ||
                previous.pendingCartProductIds !=
                    current.pendingCartProductIds ||
                previous.cartCustomizations != current.cartCustomizations ||
                previous.creators != current.creators ||
                previous.blockedIds != current.blockedIds,
            builder: (context, state) {
              // Show live stock and price when the listing changes.
              final product =
                  state.products
                      .where((item) => item.id == initialProduct.id)
                      .firstOrNull ??
                  initialProduct;
              final artisanName = product.artisan.trim().toLowerCase();
              final productCreator = state.creators.where((creator) {
                if (product.creatorUid.isNotEmpty &&
                    creator.uid == product.creatorUid) {
                  return true;
                }
                if (artisanName.isEmpty) return false;
                return creator.displayName.trim().toLowerCase() ==
                        artisanName ||
                    creator.name.trim().toLowerCase() == artisanName;
              }).firstOrNull;
              return ProductDetailsPage(
                product: product,
                isSaved: state.favoriteIds.contains(product.id),
                isFavoriteUpdating: state.pendingFavoriteIds.contains(
                  product.id,
                ),
                cartQuantity: state.cartQuantities[product.id] ?? 0,
                cartCount: state.cartQuantities.values.fold(
                  0,
                  (total, quantity) => total + quantity,
                ),
                isCartUpdating: state.pendingCartProductIds.contains(
                  product.id,
                ),
                onSave: () => buyerBloc.add(
                  BuyerToggleFavorite(
                    userId: _currentUser.uid,
                    product: product,
                  ),
                ),
                onCartQuantityChanged: (quantity) {
                  buyerBloc.add(BuyerUpdateCartQuantity(product, quantity));
                },
                customizationSelection:
                    state.cartCustomizations[product.id] ??
                    const ProductCustomizationSelection(),
                onCustomizationChanged: (selection) => buyerBloc.add(
                  BuyerUpdateProductCustomization(product, selection),
                ),
                onOpenCart: _openProductCart,
                onOpenWishlist: _openProductWishlist,
                onOpenSearch: _openSearch,
                onBuyNow: (selection, quantity) => _openBuyNow(
                  product,
                  state.cartQuantities[product.id] ?? quantity,
                  selection,
                ),
                buyerRepository: buyerBloc.repository,
                buyerId: _currentUser.uid,
                buyerName: _currentUser.name,
                blockedIds: state.blockedIds,
                onCreatorTap: productCreator == null
                    ? null
                    : () => _openCreator(productCreator),
              );
            },
          ),
        ),
      ),
    );
  }

  void _openPendingSharedProduct(BuyerState state) {
    final productId = _pendingSharedProductId;
    if (productId == null || productId.isEmpty) return;

    final matchingProducts = state.products.where(
      (product) => product.id == productId,
    );
    if (matchingProducts.isNotEmpty) {
      final product = matchingProducts.first;
      _pendingSharedProductId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openProduct(product);
      });
      return;
    }

    if (state.isLoadingProducts) return;
    _pendingSharedProductId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('This shared product is no longer available'),
          ),
        );
    });
  }

  void _openPendingSharedCreator(BuyerState state) {
    final creatorId = _pendingSharedCreatorId;
    if (creatorId == null || creatorId.isEmpty) return;

    final matchingCreators = state.creators.where(
      (creator) => creator.uid == creatorId,
    );
    if (matchingCreators.isNotEmpty) {
      final creator = matchingCreators.first;
      _pendingSharedCreatorId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openCreator(creator);
      });
      return;
    }

    if (state.creators.isEmpty) return;
    _pendingSharedCreatorId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('This shared creator profile is no longer available'),
          ),
        );
    });
  }

  void _openCreator(PublicCreator creator) {
    final buyerBloc = context.read<BuyerBloc>();
    _pushOnce(
      _route(
        builder: (_) => BlocProvider.value(
          value: buyerBloc,
          child: PublicCreatorStorefrontPage(
            creator: creator,
            buyerId: _currentUser.uid,
            onProductTap: _openProduct,
          ),
        ),
      ),
    );
  }

  /// Puts the items of a past order back in the cart, skipping any that can
  /// no longer be bought, then offers to open the cart.
  void _reorder(BuyerOrder order) {
    final bloc = context.read<BuyerBloc>();
    final plan = ReorderPlan.from(
      order: order,
      products: bloc.state.products,
      cartQuantities: bloc.state.cartQuantities,
    );
    final messenger = ScaffoldMessenger.of(context);
    if (plan.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('None of these items can be bought right now.'),
        ),
      );
      return;
    }
    for (final line in plan.lines) {
      bloc.add(BuyerUpdateCartQuantity(line.product, line.quantity));
      if (!line.selection.isEmpty) {
        bloc.add(BuyerUpdateProductCustomization(line.product, line.selection));
      }
    }
    final notes = [
      if (plan.unavailable.isNotEmpty)
        '${plan.unavailable.join(', ')} ${plan.unavailable.length == 1 ? 'is' : 'are'} no longer available.',
      if (plan.needsOptions.isNotEmpty)
        'Check the options for ${plan.needsOptions.join(', ')}.',
    ];
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          [
            '${plan.lines.length} ${plan.lines.length == 1 ? 'item' : 'items'} added to your cart.',
            ...notes,
          ].join(' '),
        ),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'View cart',
          onPressed: () => buyerTapRequests.value = BuyerTapTarget.cart,
        ),
      ),
    );
  }

  /// Opens the screen a tapped push points at: the cart for a cart reminder,
  /// the notifications list for everything else.
  void _handleNotificationTap() {
    final target = buyerTapRequests.value;
    if (target == null || !mounted) return;
    buyerTapRequests.value = null;
    switch (target) {
      case BuyerTapTarget.cart:
        _navigator.popUntil((route) => route.isFirst);
        _selectTab(buyerCartTabIndex);
      case BuyerTapTarget.notifications:
        _openNotifications();
    }
  }

  /// "Take me there" in the user guide.
  void _handleGuideRequest() {
    final request = guideRequests.value;
    if (request == null || !mounted) return;
    guideRequests.value = null;
    switch (request) {
      case GuideDestination.shop:
        _selectTab(1);
      case GuideDestination.wishlist:
        _selectTab(2);
      case GuideDestination.cart:
        _selectTab(buyerCartTabIndex);
      case GuideDestination.buyerProfile:
        _selectTab(4);
      case GuideDestination.buyerOrders:
        _openOrders();
      case GuideDestination.addresses:
        _openAddresses();
      case GuideDestination.buyerSupport:
        _openSupport();
      default:
        break;
    }
  }

  void _openOrders() => _openNamed(
    'orders',
    (_) => OrderHistoryPage(
      userId: _currentUser.uid,
      repository: context.read<BuyerBloc>().repository,
      onReorder: _reorder,
    ),
  );

  void _openAddresses() => _openNamed(
    'addresses',
    (_) => SavedAddressesPage(
      userId: _currentUser.uid,
      repository: context.read<BuyerBloc>().repository,
    ),
  );

  void _openSupport() => _openNamed(
    'support',
    (context) => BuyerBackground(
      maxWidth: webMaxWidth(context),
      child: SupportCenterPage(
        user: _currentUser,
        repository: serviceLocator(),
        backButton: const BuyerBackButton(),
        pageWrapper: (page) => BuyerBackground(child: page),
      ),
    ),
  );

  void _openShop() {
    _selectTab(1);
  }

  void _selectTab(int index) {
    if (_webNavigator.currentState != null) {
      switch (index) {
        case 0:
          _webNav.home();
        case 1:
          _webNav.shop();
        case 2:
          _webNav.wishlist();
        case buyerCartTabIndex:
          _webNav.cart();
        default:
          _webNav.account();
      }
      return;
    }
    final current = _navigationCubit.state;
    if (current == index) return;

    // Treat the tab trail like browser history: revisiting a tab already in
    // the trail moves back to it and removes the loop instead of recording
    // duplicate Shop/Cart/Shop/Cart entries.
    final previousPosition = _tabHistory.lastIndexOf(index);
    if (previousPosition >= 0) {
      _tabHistory.removeRange(previousPosition, _tabHistory.length);
    } else {
      _tabHistory.add(current);
    }
    _navigationCubit.changePage(index);
  }

  void _returnToPreviousTab() {
    final target = _tabHistory.isEmpty ? 0 : _tabHistory.removeLast();
    _navigationCubit.changePage(target);
  }

  void _openSearch() {
    if (_webNavigator.currentState != null) return _webNav.shop();
    final buyerBloc = context.read<BuyerBloc>();
    _pushOnce(
      _route(
        builder: (_) => BlocProvider.value(
          value: buyerBloc,
          child: BuyerBackground(
            maxWidth: PageWidth.grid,
            child: Scaffold(
              appBar: AppBar(
                leading: const BuyerBackButton(),
                title: const Text('Search shop'),
              ),
              body: SearchTab(
                userId: _currentUser.uid,
                onProductTap: _openProduct,
                onCreatorTap: _openCreator,
                autofocusSearch: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openProductWishlist() {
    if (_webNavigator.currentState != null) return _webNav.wishlist();
    final buyerBloc = context.read<BuyerBloc>();
    _pushOnce(
      _route(
        builder: (_) => BlocProvider.value(
          value: buyerBloc,
          child: BuyerBackground(
            maxWidth: PageWidth.grid,
            child: Scaffold(
              appBar: AppBar(
                leading: const BuyerBackButton(),
                title: const Text('Wishlist'),
              ),
              body: SavedTab(
                userId: _currentUser.uid,
                onProductTap: _openProduct,
                onBrowse: () {
                  Navigator.of(context).pop();
                  _openSearch();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openProductCart() {
    if (_webNavigator.currentState != null) return _webNav.cart();
    final buyerBloc = context.read<BuyerBloc>();
    _pushOnce(
      _route(
        builder: (_) => BlocProvider.value(
          value: buyerBloc,
          child: BuyerBackground(
            child: Scaffold(
              appBar: AppBar(
                leading: const BuyerBackButton(),
                title: const Text('Cart'),
              ),
              body: CartTab(
                onBrowse: () {
                  Navigator.of(context).pop();
                  _openSearch();
                },
                onCheckout: _openCheckout,
                onProductTap: _openProduct,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openShopSearch(String query) {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      _openShop();
      return;
    }
    _shopCategory.value = null;
    _shopSearch.value = normalizedQuery;
    _selectTab(1);
  }

  void _openShopCategory(String category) {
    final buyerBloc = context.read<BuyerBloc>();
    _pushOnce(
      _route(
        builder: (_) => BlocProvider.value(
          value: buyerBloc,
          child: CategoryDetailsPage(
            categoryTitle: category,
            userId: _currentUser.uid,
            onProductTap: _openProduct,
            onOpenCart: _openProductCart,
          ),
        ),
      ),
    );
  }

  void _openNotifications() {
    _openNamed(
      'notifications',
      // Kept live: a tapped push can open this before the list has loaded.
      (_) => ValueListenableBuilder(
        valueListenable: _liveNotifications,
        builder: (context, notifications, _) => BuyerNotificationsPage(
          notifications: notifications,
          readNotificationIds: _readNotificationIds,
          onNotificationTap: (notification) {
            setState(() => _readNotificationIds.add(notification.id));
            _persistReadNotifications();
            final isAnnouncement =
                notification.type == BuyerNotificationType.announcement;
            if (isAnnouncement ||
                notification.type == BuyerNotificationType.support) {
              showDialog<void>(
                context: context,
                builder: (_) => SupportNotificationDialog(
                  title: notification.title,
                  message: notification.message,
                  createdAt: notification.publishedAt,
                  ticketId: notification.ticketId,
                  userId: _currentUser.uid,
                  userRole: 'buyer',
                  isAnnouncement: isAnnouncement,
                ),
              );
            } else if (notification.product != null) {
              _openProduct(notification.product!);
            } else {
              _openOrders();
            }
          },
          onMarkAllRead: () {
            setState(() {
              _readNotificationIds.addAll(
                _notifications.map((notification) => notification.id),
              );
            });
            _persistReadNotifications();
          },
        ),
      ),
    );
  }

  void _openCheckout() {
    final buyerBloc = context.read<BuyerBloc>();
    final state = buyerBloc.state;
    final products = state.products
        .where((product) => state.cartQuantities.containsKey(product.id))
        .toList();
    _pushOnce(
      _route(
        name: webCheckoutPage,
        builder: (_) => CheckoutPage(
          user: _currentUser,
          products: products,
          quantities: Map<String, int>.from(state.cartQuantities),
          customizations: Map<String, ProductCustomizationSelection>.from(
            state.cartCustomizations,
          ),
          buyerRepository: buyerBloc.repository,
          onOrderPlaced: () {
            for (final product in products) {
              buyerBloc.add(BuyerUpdateCartQuantity(product, 0));
            }
          },
        ),
      ),
    );
  }

  void _openBuyNow(
    Product product,
    int quantity,
    ProductCustomizationSelection customization,
  ) {
    final buyerBloc = context.read<BuyerBloc>();
    _pushOnce(
      _route(
        name: webCheckoutPage,
        builder: (_) => CheckoutPage(
          user: _currentUser,
          products: [product],
          quantities: {product.id: quantity},
          customizations: {product.id: customization},
          buyerRepository: buyerBloc.repository,
          onOrderPlaced: () {
            if (buyerBloc.state.cartQuantities.containsKey(product.id)) {
              buyerBloc.add(BuyerUpdateCartQuantity(product, 0));
            }
          },
        ),
      ),
    );
  }

  Future<void> _switchToCreator() async {
    final confirmed = await confirmAccountSwitch(
      context,
      targetSide: 'creator',
      confirmColor: BuyerColors.maroon,
      isCreatingAccount: _hasCompletedCreatorProfile != true,
      displayName: _currentUser.name,
      email: _currentUser.email,
    );
    if (!confirmed || !mounted) return;
    context.read<AuthBloc>().add(
      AuthSignUpWithRoleRequested(
        uid: _currentUser.uid,
        email: _currentUser.email,
        name: _currentUser.name,
        phone: _currentUser.phone,
        role: 'creator',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Home keeps the app theme it was designed against; every other buyer
    // surface, including dialogs opened from the tabs, uses the buyer theme.
    final appTheme = Theme.of(context);
    return Theme(data: BuyerTheme.data, child: _buildShell(context, appTheme));
  }

  Widget _buildShell(BuildContext context, ThemeData appTheme) {
    return BlocProvider.value(
      value: _navigationCubit,
      child: BlocListener<BuyerBloc, BuyerState>(
        listenWhen: (previous, current) {
          final hasNewError =
              current.errorMessage != null &&
              current.errorMessage != previous.errorMessage &&
              current.products.isNotEmpty;
          final sharedProductStateChanged =
              _pendingSharedProductId != null &&
              (previous.products != current.products ||
                  previous.isLoadingProducts != current.isLoadingProducts);
          final sharedCreatorStateChanged =
              _pendingSharedCreatorId != null &&
              previous.creators != current.creators;
          return hasNewError ||
              sharedProductStateChanged ||
              sharedCreatorStateChanged;
        },
        listener: (context, state) {
          if (state.errorMessage != null && state.products.isNotEmpty) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          }
          _openPendingSharedProduct(state);
          _openPendingSharedCreator(state);
        },
        child: BlocBuilder<BuyerCubit, int>(
          builder: (context, selectedIndex) {
            return BlocBuilder<BuyerBloc, BuyerState>(
              // The tabs listen to the bloc themselves; the shell only swaps
              // between loading, error and content.
              buildWhen: (previous, current) =>
                  _shellMode(previous) != _shellMode(current),
              builder: (context, buyerState) {
                if (buyerState.isLoadingProducts &&
                    buyerState.products.isEmpty) {
                  return const BuyerBackground(
                    child: Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    ),
                  );
                }

                if (buyerState.errorMessage != null &&
                    buyerState.products.isEmpty) {
                  return BuyerBackground(
                    child: Scaffold(
                      body: BuyerEmptyState(
                        icon: Icons.cloud_off_outlined,
                        title: 'Something went wrong',
                        message: buyerState.errorMessage!,
                      ),
                    ),
                  );
                }

                if (_isWeb(context)) return _buildWebsite();

                final pages = [
                  Theme(
                    data: appTheme,
                    child: HomeTab(
                      userName: _currentUser.name,
                      userId: _currentUser.uid,
                      onProductTap: _openProduct,
                      selectedAddress: _selectedAddress,
                      searchKey: _searchKey,
                      notificationsKey: _bellKey,
                      onAddressTap: _openAddresses,
                      onBrowseAll: _openShop,
                      onSearchSubmitted: _openShopSearch,
                      onCategoryTap: _openShopCategory,
                      onProfileTap: () => _selectTab(4),
                      unreadNotificationCount: _unreadNotifications,
                      onNotificationsTap: _openNotifications,
                    ),
                  ),
                  BuyerTabFrame(
                    child: SearchTab(
                      userId: _currentUser.uid,
                      onProductTap: _openProduct,
                      onCreatorTap: _openCreator,
                      categoryRequest: _shopCategory,
                      searchRequest: _shopSearch,
                      onBack: _returnToPreviousTab,
                    ),
                  ),
                  BuyerTabFrame(
                    child: SavedTab(
                      userId: _currentUser.uid,
                      onProductTap: _openProduct,
                      onBrowse: () => _selectTab(1),
                      onBack: _returnToPreviousTab,
                    ),
                  ),
                  BuyerTabFrame(
                    child: CartTab(
                      onBrowse: () => _selectTab(1),
                      onCheckout: _openCheckout,
                      onProductTap: _openProduct,
                      onBack: _returnToPreviousTab,
                    ),
                  ),
                  BuyerTabFrame(
                    child: ProfileTab(
                      user: _currentUser,
                      onCreatorMode: _switchToCreator,
                      hasCompletedCreatorProfile: _hasCompletedCreatorProfile,
                      onBack: _returnToPreviousTab,
                      onAccount: _openAccountSettings,
                      onOrders: _openOrders,
                      onAddresses: _openAddresses,
                      onSupport: _openSupport,
                      onLogout: widget.onLogout,
                    ),
                  ),
                ];

                final safeIndex = selectedIndex.clamp(0, pages.length - 1);

                return TourHost(
                  id: 'buyer_tour',
                  stops: _tour,
                  onBeforeStart: () => _selectTab(0),
                  child: Scaffold(
                    backgroundColor: BuyerColors.paper,
                    body: IndexedStack(index: safeIndex, children: pages),
                    // The bar picks up the Home arch's look: the same cream,
                    // a gold hairline along its top edge, and a solid maroon
                    // pill behind the selected tab.
                    bottomNavigationBar: Container(
                      padding: const EdgeInsets.only(top: 1.2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDB98A),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF6B1D1D,
                            ).withValues(alpha: 0.10),
                            blurRadius: 14,
                            offset: const Offset(0, -3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                        child: NavigationBarTheme(
                          data: NavigationBarThemeData(
                            height: 78,
                            elevation: 0,
                            backgroundColor: const Color(0xFFFCF0DE),
                            surfaceTintColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            indicatorColor: const Color(0xFF8B261D),
                            iconTheme: WidgetStateProperty.resolveWith((
                              states,
                            ) {
                              return IconThemeData(
                                color: states.contains(WidgetState.selected)
                                    ? const Color(0xFFFCF0DE)
                                    : const Color(
                                        0xFF8B261D,
                                      ).withValues(alpha: 0.86),
                              );
                            }),
                            labelTextStyle: WidgetStateProperty.resolveWith((
                              states,
                            ) {
                              return GoogleFonts.montserrat(
                                fontSize: 11.5,
                                fontWeight:
                                    states.contains(WidgetState.selected)
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                                color: states.contains(WidgetState.selected)
                                    ? const Color(0xFF8B261D)
                                    : const Color(
                                        0xFF8B261D,
                                      ).withValues(alpha: 0.86),
                              );
                            }),
                          ),
                          child: ColoredBox(
                            color: const Color(0xFFFCF0DE),
                            child: PageWidth(
                              child: NavigationBar(
                                height: 78,
                                selectedIndex: safeIndex,
                                onDestinationSelected: _selectTab,
                                destinations: [
                                  const NavigationDestination(
                                    icon: Icon(Icons.home_outlined),
                                    selectedIcon: Icon(Icons.home),
                                    label: 'Home',
                                  ),
                                  NavigationDestination(
                                    key: _shopTabKey,
                                    icon: const Icon(Icons.search),
                                    selectedIcon: const Icon(Icons.search),
                                    label: 'Shop',
                                  ),
                                  NavigationDestination(
                                    key: _wishlistTabKey,
                                    icon: const Icon(Icons.favorite_border),
                                    selectedIcon: const Icon(Icons.favorite),
                                    label: 'Wishlist',
                                  ),
                                  NavigationDestination(
                                    key: _cartTabKey,
                                    icon: const _CartBadge(
                                      icon: Icons.shopping_bag_outlined,
                                    ),
                                    selectedIcon: const _CartBadge(
                                      icon: Icons.shopping_bag,
                                    ),
                                    label: 'Cart',
                                  ),
                                  NavigationDestination(
                                    key: _accountTabKey,
                                    icon: const Icon(Icons.person_outline),
                                    selectedIcon: const Icon(Icons.person),
                                    label: 'Account',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildWebsite() => TourHost(
    id: 'buyer_tour',
    stops: _tour,
    onBeforeStart: _webNav.home,
    child: WebShell(
      nav: _webNav,
      navigatorKey: _webNavigator,
      observer: _webPages,
      home: (_) =>
          WebHomePage(userId: _currentUser.uid, userName: _currentUser.name),
      header: BlocBuilder<BuyerBloc, BuyerState>(
        buildWhen: (previous, current) =>
            previous.favoriteIds != current.favoriteIds ||
            previous.cartQuantities != current.cartQuantities,
        builder: (_, state) => WebHeader(
          nav: _webNav,
          page: _webPages.current,
          userName: _currentUser.name,
          userEmail: _currentUser.email,
          unread: _unreadNotifications,
          wishlistCount: state.favoriteIds.length,
          cartCount: state.cartQuantities.values.fold(
            0,
            (total, quantity) => total + quantity,
          ),
          keys: {
            'search': _searchKey,
            'Shop': _shopTabKey,
            'Notifications': _bellKey,
            'Wishlist': _wishlistTabKey,
            'Cart': _cartTabKey,
            'menu': _accountTabKey,
          },
          menu: [
            (label: 'My account', onTap: _webNav.account),
            (label: 'My orders', onTap: _webNav.orders),
            (label: 'Wishlist', onTap: _webNav.wishlist),
            (label: 'Addresses', onTap: _webNav.addresses),
            (label: 'Notifications', onTap: _webNav.notifications),
            (label: 'Help & support', onTap: _webNav.support),
            (label: 'How to use the app', onTap: _webNav.guide),
            (
              label: _hasCompletedCreatorProfile
                  ? 'Switch to creator account'
                  : 'Make a creator account',
              onTap: _switchToCreator,
            ),
          ],
          onSignOut: _signOut,
        ),
      ),
    ),
  );

  int get _unreadNotifications => _notifications
      .where((notification) => !_readNotificationIds.contains(notification.id))
      .length;

  /// 0 = loading, 1 = error, 2 = content.
  static int _shellMode(BuyerState state) {
    if (state.isLoadingProducts && state.products.isEmpty) return 0;
    if (state.errorMessage != null && state.products.isEmpty) return 1;
    return 2;
  }
}

class _CartBadge extends StatelessWidget {
  final IconData icon;

  const _CartBadge({required this.icon});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<BuyerBloc, BuyerState, int>(
      selector: (state) => state.cartQuantities.values.fold(
        0,
        (total, quantity) => total + quantity,
      ),
      builder: (context, count) => Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: Icon(icon),
      ),
    );
  }
}
