import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/core/services/notification_routing.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/domain/repositories/auth_repository.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/buyer/data/mock_buyer_repository.dart';
import 'package:madebyhands/features/buyer/data/mock_products.dart';
import 'package:madebyhands/features/buyer/domain/entities/buyer_product_notification.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/entities/public_creator.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_dashboard_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_account_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/checkout_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/product_details_page.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/stories/domain/story_repository.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_story_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'guide_seen_buyer_tour': true});
    serviceLocator.registerSingleton<StoryRepository>(FakeStoryRepository());
  });
  tearDown(serviceLocator.reset);

  final buyer = UserEntity(
    uid: 'buyer-1',
    email: 'suhani@example.com',
    name: 'Suhani',
    role: 'buyer',
  );

  Widget buildDashboard({MockBuyerRepository? repository}) {
    return MaterialApp(
      theme: AppTheme.lightThemeMode,
      home: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                BuyerBloc(repository: repository ?? MockBuyerRepository())
                  ..add(BuyerWatchProducts())
                  ..add(BuyerWatchFavorites(buyer.uid)),
          ),
          // We provide a dummy AuthBloc since the UI needs it for Logout
          // but we won't trigger any real auth actions here
        ],
        child: BuyerDashboardPage(user: buyer, onLogout: () {}),
      ),
    );
  }

  testWidgets('the tour runs once, stop by stop, and can be replayed', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(buildDashboard());
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Welcome to MadeByHands!'), findsOneWidget);
    await tester.tap(find.text('Show me'));
    await tester.pump();
    for (final title in [
      'Search for anything',
      'See every product, filter by category, and visit creators\' stores.',
      'Tap the heart on any product and it is kept here for later.',
      'Everything you are about to buy. You can buy from many creators and pay once.',
      'New products in the categories you like show up here.',
    ]) {
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Done'), findsNothing);
    expect(await GuideMemory.isSeen('buyer_tour'), isTrue);

    tourReplays.value++;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Welcome to MadeByHands!'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Welcome to MadeByHands!'), findsNothing);
  });

  testWidgets('"Take me there" opens the screen from the guide', (
    tester,
  ) async {
    await tester.pumpWidget(buildDashboard());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    guideRequests.value = GuideDestination.buyerOrders;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('My orders'), findsWidgets);
    expect(guideRequests.value, isNull);
  });

  testWidgets('buyer can browse and search products', (tester) async {
    await tester.pumpWidget(buildDashboard());
    await tester.pumpAndSettle();

    expect(find.text('Hello, Suhani'), findsOneWidget);
    expect(find.textContaining('21 Craft Lane'), findsOneWidget);
    expect(find.text('Interesting Facts & Stories'), findsOneWidget);
    expect(find.text('Shop by craft'), findsNothing);

    await tester.tap(find.text('Shop').last);
    await tester.pumpAndSettle();
    expect(find.text('Filter'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);

    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Filter products'), findsOneWidget);
    expect(
      find.text('Paintings, Drawing, Fine Art & Traditional Art'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(
        CheckboxListTile,
        'Pottery, Ceramics, Clay & Sculpture',
      ),
      findsOneWidget,
    );

    final paintings = find.widgetWithText(
      CheckboxListTile,
      'Paintings, Drawing, Fine Art & Traditional Art',
    );
    await tester.ensureVisible(paintings);
    await tester.pumpAndSettle();
    await tester.tap(paintings);
    await tester.pump();
    final pottery = find.widgetWithText(
      CheckboxListTile,
      'Pottery, Ceramics, Clay & Sculpture',
    );
    await tester.ensureVisible(pottery);
    await tester.pumpAndSettle();
    await tester.tap(pottery);
    await tester.pump();
    await tester.tap(find.text('Apply (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Filter (2)'), findsOneWidget);
    expect(find.text('Blue Pottery Vase'), findsOneWidget);
    expect(find.text('Handwoven Storage Basket'), findsNothing);

    final shopScroll = tester.widget<CustomScrollView>(
      find.byKey(const PageStorageKey('buyer-search')),
    );
    await tester.drag(
      find.byKey(const PageStorageKey('buyer-search')),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    final savedShopOffset = shopScroll.controller!.offset;

    await tester.tap(find.text('Blue Pottery Vase'));
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Filter (2)'), findsOneWidget);
    expect(
      tester
          .widget<CustomScrollView>(
            find.byKey(const PageStorageKey('buyer-search')),
          )
          .controller!
          .offset,
      closeTo(savedShopOffset, 0.1),
    );

    await tester.tap(find.text('Clear'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'pottery');
    await tester.pump();

    expect(find.text('Blue Pottery Vase'), findsOneWidget);
    await tester.ensureVisible(find.text('Blue Pottery Vase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blue Pottery Vase'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'pottery',
    );
  });

  testWidgets('buyer tabs use a plain chevron to return to the previous tab', (
    tester,
  ) async {
    await tester.pumpWidget(buildDashboard());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shop').last);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Suhani'), findsOneWidget);
  });

  testWidgets('buyer tab back history removes repeated navigation loops', (
    tester,
  ) async {
    await tester.pumpWidget(buildDashboard());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shop').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cart').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shop').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cart').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Shop').last, findsOneWidget);
    expect(find.text('Filter'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Suhani'), findsOneWidget);
  });

  testWidgets('cart and wishlist removals can be undone', (tester) async {
    await tester.pumpWidget(buildDashboard());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shop').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pottery');
    await tester.pump();
    await tester.tap(find.text('Blue Pottery Vase'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip('Save item'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byTooltip('Save item'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open wishlist'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove from saved'));
    await tester.pumpAndSettle();
    expect(find.textContaining('removed from wishlist'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final buyerBloc = tester
        .element(find.byType(BuyerDashboardPage, skipOffstage: false))
        .read<BuyerBloc>();
    expect(buyerBloc.state.pendingFavoriteIds, isEmpty);
    expect(buyerBloc.state.favoriteIds, contains('blue-pottery'));
    expect(find.text('Blue Pottery Vase'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove from cart'));
    await tester.pumpAndSettle();
    expect(find.textContaining('removed from cart'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Blue Pottery Vase'), findsOneWidget);
  });

  testWidgets('home search finds products through category names', (
    tester,
  ) async {
    await tester.pumpWidget(buildDashboard());
    await tester.pumpAndSettle();

    final homeSearch = find.byType(TextField);
    expect(homeSearch, findsOneWidget);
    await tester.enterText(homeSearch, 'ceramics');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Explore handmade'), findsOneWidget);
    expect(find.text('Blue Pottery Vase'), findsOneWidget);
    expect(find.text('Handwoven Storage Basket'), findsNothing);
  });

  testWidgets('product details updates quantity and bag badge', (tester) async {
    await tester.pumpWidget(buildDashboard());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shop').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pottery');
    await tester.pump();
    await tester.ensureVisible(find.text('Blue Pottery Vase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blue Pottery Vase'));
    await tester.pumpAndSettle();

    expect(find.text('Add to cart'), findsOneWidget);
    expect(find.textContaining('Buy now'), findsOneWidget);
    expect(find.byTooltip('Search products'), findsOneWidget);
    expect(find.byTooltip('Open wishlist'), findsOneWidget);
    expect(find.byTooltip('Open cart'), findsOneWidget);

    await tester.tap(find.byTooltip('Search products'));
    await tester.pumpAndSettle();
    expect(find.text('Explore handmade'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    final returnedProductDetails = tester.widget<ProductDetailsPage>(
      find.byType(ProductDetailsPage),
    );
    expect(returnedProductDetails.product.id, 'blue-pottery');

    await tester.tap(find.byTooltip('Open wishlist'));
    await tester.pumpAndSettle();
    expect(find.text('Saved pieces'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    expect(
      tester
          .widget<ProductDetailsPage>(find.byType(ProductDetailsPage))
          .product
          .id,
      'blue-pottery',
    );

    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsNWidgets(2));
    expect(find.byTooltip('Increase quantity'), findsOneWidget);
    expect(find.byTooltip('Decrease quantity'), findsOneWidget);

    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsWidgets);

    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart'), findsOneWidget);
    expect(find.text('Blue Pottery Vase'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    expect(find.byTooltip('Back'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    expect(
      tester
          .widget<ProductDetailsPage>(find.byType(ProductDetailsPage))
          .product
          .id,
      'blue-pottery',
    );
  });

  testWidgets('buyer receives and opens a matching new-product notification', (
    tester,
  ) async {
    final product = mockProducts.firstWhere(
      (item) => item.id == 'silver-earrings',
    );
    final repository = MockBuyerRepository(
      productNotifications: [
        BuyerProductNotification(
          id: product.id,
          product: product,
          category: product.category,
          publishedAt: DateTime(2026, 9, 28, 12),
          reason: BuyerProductNotificationReason.purchased,
        ),
      ],
    );
    await tester.pumpWidget(buildDashboard(repository: repository));
    await tester.pumpAndSettle();

    final notificationButton = find.byTooltip('Open notifications');
    expect(notificationButton, findsOneWidget);
    expect(
      find.descendant(of: notificationButton, matching: find.text('2')),
      findsOneWidget,
    );

    await tester.tap(notificationButton);
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('New in Jewellery'), findsOneWidget);
    expect(
      find.textContaining('category you have purchased from'),
      findsOneWidget,
    );

    await tester.tap(find.text('New in Jewellery'));
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    expect(find.byTooltip('Save item'), findsOneWidget);
  });

  testWidgets('buy now starts the direct checkout action', (tester) async {
    var buyNowPressed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightThemeMode,
        home: ProductDetailsPage(
          product: mockProducts.first,
          isSaved: false,
          cartQuantity: 0,
          cartCount: 0,
          onSave: () {},
          onCartQuantityChanged: (_) {},
          onOpenCart: () {},
          onBuyNow: (_, _) => buyNowPressed = true,
          onCustomizationChanged: (_) {},
          buyerRepository: MockBuyerRepository(),
          buyerId: buyer.uid,
          buyerName: buyer.name,
        ),
      ),
    );

    await tester.tap(find.textContaining('Buy now'));
    await tester.pump();

    expect(buyNowPressed, isTrue);
  });

  testWidgets(
    'buyer selects seller customizations and receives adjusted price',
    (tester) async {
      const product = Product(
        id: 'custom-journal',
        name: 'Personalized Journal',
        artisan: 'Paper Studio',
        category: 'Paper, Books & Stationery',
        description: 'A handmade journal.',
        price: 999,
        rating: 4.8,
        color: Color(0xFFD8BE8B),
        icon: Icons.menu_book_outlined,
        creatorUid: 'creator-paper',
        isCustomizable: true,
        customizations: [
          BuyerProductCustomization(
            name: 'Color',
            description: 'Choose the journal cover colour.',
            additionalPrice: 0,
            options: ['Forest green', 'Natural brown'],
          ),
          BuyerProductCustomization(
            name: 'Engraving',
            description: 'Choose the engraving format.',
            additionalPrice: 150,
            options: ['Initials', 'Full name'],
          ),
        ],
      );
      var latestSelection = const ProductCustomizationSelection();
      var buyNowSelection = const ProductCustomizationSelection();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightThemeMode,
          home: ProductDetailsPage(
            product: product,
            isSaved: false,
            cartQuantity: 0,
            cartCount: 0,
            onSave: () {},
            onCartQuantityChanged: (_) {},
            onOpenCart: () {},
            onBuyNow: (selection, _) => buyNowSelection = selection,
            onCustomizationChanged: (selection) => latestSelection = selection,
            buyerRepository: MockBuyerRepository(),
            buyerId: buyer.uid,
            buyerName: buyer.name,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Customize this product'),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Forest green'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Full name'),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Full name'));
      await tester.pump();

      expect(latestSelection.values['Color'], ['Forest green']);
      expect(latestSelection.values['Engraving'], ['Full name']);
      expect(latestSelection.additionalPrice, 150);
      expect(find.text('₹1149'), findsOneWidget);

      await tester.tap(find.textContaining('Buy now'));
      expect(buyNowSelection.additionalPrice, 150);
      expect(buyNowSelection.values['Engraving'], ['Full name']);
    },
  );

  testWidgets('checkout opens product information and new address form', (
    tester,
  ) async {
    final product = mockProducts.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightThemeMode,
        home: CheckoutPage(
          user: buyer,
          products: [product],
          quantities: {product.id: 1},
          customizations: const {},
          buyerRepository: MockBuyerRepository(),
          onOrderPlaced: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Selected'), findsOneWidget);
    expect(find.textContaining('21 Craft Lane'), findsOneWidget);
    expect(find.text('Add new'), findsOneWidget);

    final productTile = find.byKey(ValueKey('checkout-product-${product.id}'));
    await tester.ensureVisible(productTile);
    await tester.pumpAndSettle();
    tester.widget<ListTile>(productTile).onTap!.call();
    await tester.pumpAndSettle();
    expect(find.text('Made by ${product.artisan}'), findsOneWidget);
    expect(find.text(product.description), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Price per item'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Price per item'), findsOneWidget);

    Navigator.of(tester.element(find.text('Price per item'))).pop();
    await tester.pumpAndSettle();
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 1000),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add new'));
    await tester.pumpAndSettle();
    expect(find.text('Add address'), findsOneWidget);
    expect(find.text('Recipient name'), findsOneWidget);
  });

  testWidgets('verified buyer can submit and edit a product review', (
    tester,
  ) async {
    final repository = MockBuyerRepository();
    final product = mockProducts.firstWhere(
      (item) => item.id == 'blue-pottery',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightThemeMode,
        home: ProductDetailsPage(
          product: product,
          isSaved: false,
          cartQuantity: 0,
          cartCount: 0,
          onSave: () {},
          onCartQuantityChanged: (_) {},
          onOpenCart: () {},
          onBuyNow: (_, _) {},
          onCustomizationChanged: (_) {},
          buyerRepository: repository,
          buyerId: buyer.uid,
          buyerName: buyer.name,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Reviews & ratings'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Reviews & ratings'), findsOneWidget);
    expect(find.text('Write a review'), findsOneWidget);
    expect(find.text('Verified purchase'), findsOneWidget);

    await tester.tap(find.text('Write a review'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('5 stars'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Your review'),
      'Loved the finish and careful packaging.',
    );
    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();

    expect(
      find.text('Loved the finish and careful packaging.'),
      findsOneWidget,
    );
    expect(find.text('Edit your review'), findsOneWidget);
  });

  testWidgets('buyer cannot review a product without a delivered purchase', (
    tester,
  ) async {
    final product = mockProducts.firstWhere((item) => item.id == 'soy-candle');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightThemeMode,
        home: ProductDetailsPage(
          product: product,
          isSaved: false,
          cartQuantity: 0,
          cartCount: 0,
          onSave: () {},
          onCartQuantityChanged: (_) {},
          onOpenCart: () {},
          onBuyNow: (_, _) {},
          onCustomizationChanged: (_) {},
          buyerRepository: MockBuyerRepository(),
          buyerId: buyer.uid,
          buyerName: buyer.name,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Reviews & ratings'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      find.text('You can review this product after a delivered purchase.'),
      findsOneWidget,
    );
    expect(find.text('Write a review'), findsNothing);
  });

  testWidgets('buyer opens a creator profile and complete storefront', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = MockBuyerRepository(
      publicCreators: const [
        PublicCreator(
          uid: 'creator-asha',
          name: 'Asha Weaves',
          businessName: 'Asha Weaves',
          bio: 'Handwoven homeware made with natural fibres.',
          location: 'Jaipur, Rajasthan',
          story:
              'A family weaving practice carried forward by local artisans across generations, preserving natural dye traditions while creating thoughtful pieces for contemporary homes and celebrating the community behind every handmade piece.',
          socialLinks: [
            'https://instagram.com/ashaweaves',
            'https://youtube.com/@ashaweaves',
            'https://ashaweaves.example.com',
          ],
          exhibitionPictures: ['https://example.com/exhibition.jpg'],
          isVerified: true,
        ),
      ],
    );
    await tester.pumpWidget(buildDashboard(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shop').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Asha');
    await tester.pumpAndSettle();

    final creatorTile = find.widgetWithText(ListTile, 'Asha Weaves');
    expect(creatorTile, findsOneWidget);
    await tester.tap(creatorTile);
    await tester.pumpAndSettle();

    expect(find.text('Creator story'), findsOneWidget);
    expect(find.byKey(const Key('creator-story-read-more')), findsOneWidget);
    expect(
      find.textContaining('Read more', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Instagram and 2 more links'), findsOneWidget);

    await tester.tap(find.byKey(const Key('creator-story-read-more')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        repository.publicCreators!.first.story,
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('creator-story-see-less')), findsOneWidget);
    expect(find.textContaining('See less', findRichText: true), findsOneWidget);
    await tester.tap(find.byKey(const Key('creator-story-see-less')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('creator-story-read-more')), findsOneWidget);

    await tester.tap(find.byKey(const Key('creator-social-links-summary')));
    await tester.pumpAndSettle();
    expect(find.text('Links'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.byKey(const Key('close-creator-social-links')), findsOneWidget);
    await tester.tap(find.byKey(const Key('close-creator-social-links')));
    await tester.pumpAndSettle();

    expect(find.text('Exhibition showcase'), findsOneWidget);
    expect(find.byKey(const Key('creator-exhibition-gallery')), findsOneWidget);
    expect(find.text('Storefront · 1 product'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pumpAndSettle();
    final storefrontProduct = find
        .ancestor(
          of: find.text('Handwoven Storage Basket'),
          matching: find.byType(InkWell),
        )
        .first;
    await tester.tap(storefrontProduct);
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    final detailsPage = tester.widget<ProductDetailsPage>(
      find.byType(ProductDetailsPage),
    );
    expect(detailsPage.product.materials, 'Natural dyed jute and cotton');
    expect(detailsPage.product.dimensions, '32 × 28 cm');
    await tester.scrollUntilVisible(
      find.text('Made by Asha Weaves'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Made by Asha Weaves'));
    await tester.pumpAndSettle();
    expect(find.text('Creator story'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final productDetailsScroll = find
        .descendant(
          of: find.byType(ProductDetailsPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(productDetailsScroll, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.textContaining('Natural dyed jute'), findsOneWidget);
    expect(find.textContaining('32 × 28 cm'), findsOneWidget);
  });

  testWidgets('buyer can open an order status notification', (tester) async {
    await tester.pumpWidget(buildDashboard());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Order delivered'), findsOneWidget);
    await tester.tap(find.text('Order delivered'));
    await tester.pumpAndSettle();
    expect(find.text('My orders'), findsOneWidget);
  });

  test('cart quantity is stock-limited and restored for the buyer', () async {
    final firstBloc = BuyerBloc(repository: MockBuyerRepository());
    addTearDown(firstBloc.close);
    firstBloc.add(const BuyerLoadCart('buyer-persistence'));
    firstBloc.add(BuyerWatchProducts());
    await firstBloc.stream.firstWhere((state) => state.products.isNotEmpty);
    final product = firstBloc.state.products.firstWhere(
      (item) => item.id == 'blue-pottery',
    );
    firstBloc.add(BuyerUpdateCartQuantity(product, 500));
    await firstBloc.stream.firstWhere(
      (state) => state.cartQuantities[product.id] == product.stock,
    );
    await Future<void>.delayed(Duration.zero);

    final restoredBloc = BuyerBloc(repository: MockBuyerRepository());
    addTearDown(restoredBloc.close);
    restoredBloc.add(BuyerWatchProducts());
    await restoredBloc.stream.firstWhere((state) => state.products.isNotEmpty);
    restoredBloc.add(const BuyerLoadCart('buyer-persistence'));
    await restoredBloc.stream.firstWhere(
      (state) => state.cartQuantities[product.id] == product.stock,
    );
    expect(restoredBloc.state.cartQuantities[product.id], product.stock);
  });

  test('an order is only called accepted once the creator accepts it', () {
    BuyerProductNotification notice(String status) =>
        BuyerProductNotification.order(
          id: status,
          orderId: 'o1',
          orderStatus: status,
          publishedAt: DateTime(2026, 12, 23),
        );
    expect(notice('Placed').title, 'Order placed');
    expect(notice('Placed').message, contains('is with the creator'));
    expect(notice('Confirmed').title, 'Order accepted');
    expect(notice('In-Transit').title, 'Order dispatched');
    expect(notice('Delivered').title, 'Order delivered');
    expect(notice('Rejected').title, 'Order rejected');
  });

  testWidgets('an announcement shows in the notifications, even when the list '
      'is opened before it arrives', (tester) async {
    final inbox = StreamController<List<BuyerProductNotification>>();
    addTearDown(inbox.close);
    await tester.pumpWidget(
      buildDashboard(repository: _InboxRepository(inbox.stream)),
    );
    await tester.pump(const Duration(seconds: 1));

    // What tapping the push does.
    buyerTapRequests.value = buyerTargetForCategory('announcement');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Festive sale'), findsNothing);

    inbox.add([
      BuyerProductNotification.announcement(
        id: 'a1',
        title: 'Festive sale',
        message: 'Up to 20% off this week',
        publishedAt: DateTime(2026, 12, 23),
      ),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('Festive sale'), findsOneWidget);
    expect(find.byIcon(Icons.campaign_outlined), findsOneWidget);

    await tester.tap(find.text('Festive sale'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ANNOUNCEMENT'), findsOneWidget);
    expect(find.text('Open Chat'), findsNothing);
  });

  testWidgets('buyer updates profile and deletes the account', (tester) async {
    final repository = _FakeAccountAuthRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightThemeMode,
        home: BlocProvider(
          create: (_) => AuthBloc(authRepository: repository),
          child: BuyerAccountPage(
            user: buyer,
            repository: repository,
            onProfileUpdated: (_) {},
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Suhani Mahajan');
    await tester.enterText(find.byType(TextFormField).at(1), '9876543210');
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(repository.updatedName, 'Suhani Mahajan');

    await tester.scrollUntilVisible(
      find.text('Delete Account'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Why are you leaving? *'),
      'Switching to a different app',
    );
    expect(find.textContaining('within 30 days'), findsOneWidget);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(repository.deletedUid, buyer.uid);
    expect(repository.deletedReason, 'Switching to a different app');
  });

  testWidgets('buyer can deactivate the account after confirming', (
    tester,
  ) async {
    final repository = _FakeAccountAuthRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightThemeMode,
        home: BlocProvider(
          create: (_) => AuthBloc(authRepository: repository),
          child: BuyerAccountPage(
            user: buyer,
            repository: repository,
            onProfileUpdated: (_) {},
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Deactivate Account'));
    await tester.tap(find.text('Deactivate Account'));
    await tester.pumpAndSettle();
    // Cancelling does nothing.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.deactivatedUid, isNull);

    await tester.tap(find.text('Deactivate Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deactivate'));
    await tester.pumpAndSettle();
    expect(repository.deactivatedUid, buyer.uid);
  });
}

class _FakeAccountAuthRepository implements AuthRepository {
  String? updatedName;
  String? deletedUid;
  String? deletedReason;
  String? deactivatedUid;

  @override
  Future<Either<Failure, UserEntity>> updateProfile({
    required String uid,
    required String name,
    required String phone,
  }) async {
    updatedName = name;
    return right(
      UserEntity(
        uid: uid,
        email: 'suhani@example.com',
        name: name,
        phone: phone,
        role: 'buyer',
      ),
    );
  }

  @override
  Future<Either<Failure, void>> deactivateAccount(String uid) async {
    deactivatedUid = uid;
    return right(null);
  }

  @override
  Future<Either<Failure, void>> deleteAccount(String uid, String reason) async {
    deletedUid = uid;
    deletedReason = reason;
    return right(null);
  }

  @override
  Future<Either<Failure, UserEntity>> getCurrentUser() async =>
      right(UserEntity(uid: 'buyer-1', email: '', name: '', role: 'buyer'));

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async =>
      getCurrentUser();

  @override
  Future<Either<Failure, UserEntity>> signUpWithRole({
    required String uid,
    required String email,
    required String name,
    required String phone,
    required String role,
  }) async => getCurrentUser();

  @override
  Future<Either<Failure, void>> signOut() async => right(null);
}

class _InboxRepository extends MockBuyerRepository {
  _InboxRepository(this.inbox);

  final Stream<List<BuyerProductNotification>> inbox;

  @override
  Stream<List<BuyerProductNotification>> watchBuyerNotifications(
    String userId,
  ) => inbox;
}
