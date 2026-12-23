import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/services/payment_api.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/domain/repositories/auth_repository.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/buyer/data/mock_buyer_repository.dart';
import 'package:madebyhands/features/buyer/data/mock_products.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_dashboard_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/checkout_page.dart';
import 'package:madebyhands/features/creator/data/datasources/creator_remote_data_source.dart';
import 'package:madebyhands/features/creator/data/repositories/creator_repository_impl.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_flow_wrapper.dart';
import 'package:madebyhands/features/stories/domain/story_repository.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_firestore.dart';
import 'helpers/fake_story_repository.dart';

class _FakeStorage extends Fake implements FirebaseStorage {}

class _FakeOrderActions extends Fake implements OrderActionsApi {}

class _FakeAuthRepository extends Fake implements AuthRepository {}

final _user = UserEntity(
  uid: 'c1',
  email: 'asha@example.com',
  name: 'Asha Rao',
  role: 'buyer',
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await installFakeFirestore({
      'creator_profiles': {
        'c1': {
          'uid': 'c1',
          'name': 'Asha Rao',
          'businessName': 'Rao Pottery',
          'verificationStatus': 'Verified',
        },
      },
      'orders': {
        'order-aaaa1111': {
          'creatorId': 'c1',
          'buyerId': 'b1',
          'buyerName': 'Suhani',
          'subtotal': 1299,
          'totalAmount': 1349,
          'flatFee': 50,
          'platformFee': 115,
          'creatorNetAmount': 1234,
          'status': 'Placed',
          'paymentStatus': 'paid',
          'createdAt': Timestamp.fromDate(DateTime(2026, 12, 20)),
          'shippingAddress': '21 Craft Lane, Jaipur',
          'items': [
            {
              'productId': 'p1',
              'name': 'Blue vase',
              'quantity': 1,
              'unitPrice': 1299,
            },
          ],
        },
      },
    });
  });

  setUp(() {
    debugWebDesign = true;
    SharedPreferences.setMockInitialValues({
      'guide_seen_buyer_tour': true,
      'guide_seen_creator_tour': true,
    });
    serviceLocator
      ..registerSingleton<StoryRepository>(FakeStoryRepository())
      ..registerSingleton<AuthRepository>(_FakeAuthRepository())
      ..registerSingleton<CreatorRepository>(
        CreatorRepositoryImpl(
          CreatorRemoteDataSourceImpl(
            firestore: FirebaseFirestore.instance,
            firebaseStorage: _FakeStorage(),
          ),
          orderActionsApi: _FakeOrderActions(),
        ),
      );
  });
  tearDown(() {
    debugWebDesign = null;
    return serviceLocator.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => AuthBloc(authRepository: _FakeAuthRepository()),
          ),
          BlocProvider(
            create: (_) => BuyerBloc(repository: MockBuyerRepository()),
          ),
          BlocProvider(
            create: (_) => CreatorBloc(creatorRepository: serviceLocator()),
          ),
        ],
        child: MaterialApp(theme: AppTheme.lightThemeMode, home: home),
      ),
    );
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await settle(tester);
  }

  WebNav nav(WidgetTester tester) =>
      tester.widget<WebShell>(find.byType(WebShell)).nav;

  Widget shop() => BuyerDashboardPage(user: _user, onLogout: () {});

  testWidgets('a buyer goes from a product to the payment button', (
    tester,
  ) async {
    await open(tester, shop());
    final product = mockProducts.first;
    nav(tester).product(product);
    await settle(tester);

    await tap(tester, find.byTooltip('Increase quantity'));
    await tap(tester, find.text('Add to cart'));
    final state = tester.element(find.byType(WebShell)).read<BuyerBloc>().state;
    expect(state.cartQuantities[product.id], 2);

    await tap(tester, find.text('View cart'));
    expect(find.text('Your cart'), findsOneWidget);
    await tap(tester, find.text('Checkout'));
    expect(find.text('Pay ${rupees(product.price * 2 + 50)}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkout stays open when the window becomes narrow', (
    tester,
  ) async {
    await open(tester, shop());
    nav(tester).product(mockProducts.first);
    await settle(tester);
    await tap(tester, find.text('Buy now'));
    final checkout = tester.state(
      find.descendant(
        of: find.byType(CheckoutPage),
        matching: find.byWidgetPredicate(
          (widget) => widget.runtimeType.toString() == '_CheckoutBody',
        ),
      ),
    );

    tester.view.physicalSize = const Size(600, 900);
    await settle(tester);
    expect(checkout.mounted, isTrue);
    expect(find.byType(WebHeader), findsNothing);
    expect(find.text('Confirm order'), findsOneWidget);

    tester.view.physicalSize = const Size(1440, 1200);
    await settle(tester);
    expect(checkout.mounted, isTrue);
    expect(find.byType(WebHeader), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a narrow window gets the app after browsing the site', (
    tester,
  ) async {
    await open(tester, shop());
    nav(tester).orders();
    await settle(tester);
    tester.view.physicalSize = const Size(600, 900);
    await settle(tester);
    expect(find.byType(WebShell), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    // Orders open again from the app, although they were open on the site.
    await tap(tester, find.text('Account').last);
    await tap(tester, find.text('My orders'));
    expect(find.textContaining('Search by order number'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a header link opens its page once and back closes it', (
    tester,
  ) async {
    await open(tester, shop());
    await tap(tester, find.text('CREATORS'));
    await tap(tester, find.text('CREATORS'));
    expect(find.text('Discover verified artisans'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.textContaining('Hello Asha'), findsOneWidget);
  });

  testWidgets('a creator opens an order and is asked before accepting', (
    tester,
  ) async {
    await open(tester, CreatorFlowWrapper(user: _user));
    await tap(tester, find.text('Orders').first);
    await tap(tester, find.textContaining('#AA1111'));
    expect(find.text('Reject and refund'), findsOneWidget);
    expect(find.text('−₹115'), findsOneWidget);
    await tap(tester, find.text('Accept order'));
    expect(find.text('Accept order #AA1111?'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    // The order stays open.
    expect(find.text('Order #AA1111'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the app look is untouched where the website is off', (
    tester,
  ) async {
    debugWebDesign = false;
    await open(tester, shop());
    expect(find.byType(WebShell), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
