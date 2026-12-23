import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/services/payment_api.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/core/widgets/page_width.dart';
import 'package:madebyhands/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:madebyhands/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:madebyhands/features/admin/data/repositories/firestore_admin_log_repository.dart';
import 'package:madebyhands/features/admin/domain/repositories/admin_log_repository.dart';
import 'package:madebyhands/features/admin/presentation/bloc/admin_bloc.dart';
import 'package:madebyhands/features/admin/presentation/bloc/admin_cubit.dart';
import 'package:madebyhands/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/domain/repositories/auth_repository.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/auth/presentation/pages/role_selection_page.dart';
import 'package:madebyhands/features/auth/presentation/pages/welcome_screen.dart';
import 'package:madebyhands/features/buyer/data/mock_buyer_repository.dart';
import 'package:madebyhands/features/buyer/data/mock_products.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/pages/about_madebyhands_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_account_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_dashboard_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_terms_and_conditions_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/category_details_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/checkout_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/order_history_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/saved_addresses_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/story_detail_page.dart';
import 'package:madebyhands/features/buyer/presentation/views/search_tab.dart';
import 'package:madebyhands/features/creator/presentation/views/creator_earnings_view.dart';
import 'package:madebyhands/features/creator/data/datasources/creator_remote_data_source.dart';
import 'package:madebyhands/features/creator/data/repositories/creator_repository_impl.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/creator/presentation/pages/add_product_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_flow_wrapper.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_onboarding_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_verification_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/manage_bank_account_page.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/presentation/user_guide_page.dart';
import 'package:madebyhands/features/safety/data/firestore_safety_repository.dart';
import 'package:madebyhands/features/safety/domain/safety_repository.dart';
import 'package:madebyhands/features/safety/presentation/blocked_people_page.dart';
import 'package:madebyhands/features/stories/domain/story_repository.dart';
import 'package:madebyhands/features/support/data/firestore_support_repository.dart';
import 'package:madebyhands/features/support/domain/repositories/support_repository.dart';
import 'package:madebyhands/features/support/presentation/pages/support_center_page.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_firestore.dart';
import 'helpers/fake_story_repository.dart';

/// Builds every main screen on phones, a tablet, a laptop and a large monitor
/// and fails when anything overflows. Set `SHOTS=/some/dir` and pass
/// `--update-goldens` to also save a picture of each.
const _sizes = {
  'smallphone': Size(320, 568),
  'phone': Size(360, 740),
  'sideways': Size(780, 360),
  'tablet': Size(820, 1180),
  'laptop': Size(1366, 768),
  'monitor': Size(1920, 1080),
};

final _shots = Platform.environment['SHOTS'];

class _FakeStorage extends Fake implements FirebaseStorage {}

class _FakeOrderActions extends Fake implements OrderActionsApi {}

class _FakeModeration extends Fake implements UserModerationApi {}

class _FakeAuthRepository extends Fake implements AuthRepository {}

class _SignedIn extends AuthBloc {
  _SignedIn(UserEntity user) : super(authRepository: _FakeAuthRepository()) {
    // ignore: invalid_use_of_visible_for_testing_member
    emit(AuthSuccess(user));
  }
}

UserEntity _user(String uid, String role) => UserEntity(
  uid: uid,
  email: '$uid@example.com',
  name: 'Asha Rao',
  role: role,
);

final _now = Timestamp.fromDate(DateTime(2026, 12, 20, 11));

Map<String, dynamic> _order(String status, {String payout = 'pending'}) => {
  'creatorId': 'c1',
  'creatorName': 'Rao Pottery',
  'buyerId': 'b1',
  'buyerName': 'Suhani Sharma',
  'buyerPhone': '9876543210',
  'subtotal': 1299,
  'totalAmount': 1349,
  'buyerPayableAmount': 1349,
  'flatFee': 50,
  'platformFee': 115,
  'creatorNetAmount': 1234,
  'status': status,
  'paymentStatus': 'paid',
  'payoutStatus': payout,
  'createdAt': _now,
  'shippingAddress': '21 Craft Lane, Jaipur, Rajasthan 302001',
  'items': [
    {
      'productId': 'p1',
      'name': 'Blue pottery vase with hand-painted flowers',
      'quantity': 1,
      'unitPrice': 1299,
    },
  ],
};

Map<String, dynamic> _product(String name, String status) => {
  'name': name,
  'description': 'Hand-shaped and painted in Jaipur.',
  'images': <String>[],
  'category': 'Pottery, Ceramics, Clay & Sculpture',
  'categories': ['Pottery, Ceramics, Clay & Sculpture'],
  'price': 1299,
  'stock': 4,
  'materials': 'Clay',
  'dimensions': '12 x 8 x 5 cm',
  'weight': '500 g',
  'shippingInfo': 'Dispatches in 2–3 working days',
  'creatorUid': 'c1',
  'creatorId': 'c1',
  'creatorName': 'Rao Pottery',
  'status': status,
  'isActive': status == 'Approved',
  'createdAt': _now,
};

Map<String, dynamic> _creator(String uid, String name, String status) => {
  'uid': uid,
  'name': name,
  'businessName': '$name Studio',
  'bio': 'Clay artist',
  'location': 'Kumhar Lane, Jaipur',
  'state': 'Rajasthan',
  'story': 'I learned pottery from my grandmother.',
  'verificationStatus': status,
};

final _data = <String, Map<String, Map<String, dynamic>>>{
  'orders': {
    'order-aaaa1111': _order('Placed'),
    'order-bbbb2222': _order('Confirmed'),
    'order-cccc3333': _order('Delivered'),
    'order-dddd4444': _order('Delivered', payout: 'paid'),
    'order-eeee5555': _order('Rejected'),
  },
  'products': {
    'p1': _product('Blue pottery vase', 'Approved'),
    'p2': _product('Terracotta lamp', 'Approved'),
    'p3': _product('Clay tea set of six cups', 'Pending Approval'),
    'p4': _product('Wall plate', 'Rejected'),
  },
  'creator_profiles': {
    'c1': _creator('c1', 'Asha Rao', 'Verified'),
    'c2': _creator('c2', 'Ravi Kumar', 'In-Process'),
  },
  'users': {
    for (final (id, role) in [
      ('b1', 'buyer'),
      ('b2', 'buyer'),
      ('c1', 'creator'),
      ('c2', 'creator'),
      ('m1', 'manager'),
    ])
      id: {
        'uid': id,
        'name': 'Person $id',
        'email': '$id@example.com',
        'phone': '9876543210',
        'role': role,
      },
  },
  'notifications': {
    'n1': {
      'type': 'admin',
      'category': 'order',
      'title': 'New order received',
      'message': 'Order #A1B2C3D4 was placed.',
      'createdAt': _now,
      'creatorUid': 'c1',
      'isRead': false,
    },
  },
  'categories': {
    for (final name in ['Pottery', 'Textiles', 'Paintings', 'Jewellery'])
      name: {'name': name},
  },
  'site_stats': {
    'total': {'visitors': 1240},
  },
  'site_stats_daily': {
    '2026-12-20': {'visitors': 32, 'newVisitors': 9, 'web': 20, 'android': 12},
  },
  'cart_snapshots': {
    'b1': {
      'itemCount': 2,
      'firstItemName': 'Blue pottery vase',
      'updatedAt': Timestamp.fromDate(
        DateTime.now().subtract(const Duration(days: 2)),
      ),
    },
  },
  'users/b1/blocked': {
    'c9': {'name': 'A studio with quite a long name'},
  },
  'reports': {
    'r1': {
      'kind': 'review',
      'productId': 'p1',
      'reportedUserId': 'b2',
      'title': 'Review by Person b2 on Blue pottery vase',
      'excerpt': 'A very rude review that goes on for a while.',
      'reason': 'Offensive, abusive or hateful',
      'details': 'Please remove it.',
      'reporterName': 'Suhani',
      'status': 'open',
      'createdAt': _now,
    },
    'r2': {
      'kind': 'creator',
      'reportedUserId': 'c2',
      'title': 'Ravi Kumar Studio',
      'reason': 'Spam or misleading',
      'reporterName': 'Suhani',
      'status': 'resolved',
      'createdAt': _now,
    },
  },
  'support_tickets': {
    't1': {
      'userId': 'b1',
      'userRole': 'buyer',
      'userName': 'Suhani',
      'subject': 'Help with order #A1B2C3D4',
      'status': 'open',
      'lastMessage': 'My parcel has not arrived yet.',
      'createdAt': _now,
      'updatedAt': _now,
    },
  },
  'admin_logs': {
    'l1': {
      'category': 'product',
      'action': 'product.approved',
      'summary': 'Approved "Blue pottery vase".',
      'actorName': 'Asha',
      'actorRole': 'Super Admin',
      'actorUid': 'm1',
      'createdAt': _now,
    },
  },
  'announcements': {
    'a1': {
      'title': 'Diwali collection is live',
      'message': 'See what our artisans made for the festival.',
      'sentByName': 'Asha',
      'createdAt': _now,
    },
  },
};

final _profile = CreatorProfile(
  uid: 'c1',
  name: 'Asha Rao',
  profileImage: '',
  bio: 'Clay artist',
  location: 'Kumhar Lane, Jaipur',
  state: 'Rajasthan',
  socialLinks: const ['instagram.com/rao'],
  portfolio: const [],
  story: 'I learned pottery from my grandmother.',
  verificationStatus: 'Verified',
  businessName: 'Rao Pottery',
);

/// The sample products spread over real categories, some with photos.
final _catalogue = [
  for (final category in [
    'Pottery, Ceramics, Clay & Sculpture',
    'Resin & Mixed-Material Art',
  ])
    for (final product in mockProducts)
      Product(
        id: '${product.id}-${category.length}',
        name: product.name,
        artisan: product.artisan,
        category: category,
        description: product.description,
        price: product.price,
        rating: product.rating,
        color: product.color,
        icon: product.icon,
        creatorUid: product.creatorUid,
        images: const [
          'https://example.com/1.jpg',
          'https://example.com/2.jpg',
        ],
        stock: product.stock,
        materials: product.materials,
        dimensions: product.dimensions,
        shippingInfo: product.shippingInfo,
      ),
];

/// Waits for streams, images and entrance animations.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  if (_shots != null) {
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate().toList()) {
        final image = (element.widget as Image).image;
        if (image is NetworkImage) continue;
        await precacheImage(image, element, onError: (_, _) {});
      }
      for (final element in find.byType(DecoratedBox).evaluate().toList()) {
        final box = (element.widget as DecoratedBox).decoration;
        final image = box is BoxDecoration ? box.image?.image : null;
        if (image != null) {
          await precacheImage(image, element, onError: (_, _) {});
        }
      }
    });
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Screens as wide as a phone are also built with the larger text many people
/// choose in their phone settings.
double _textScale(String device) => device == 'phone' ? 1.3 : 1;

void main() {
  late MockBuyerRepository buyerRepository;
  late AdminCubit adminCubit;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await installFakeFirestore(_data);
    if (_shots == null) return;
    final fonts = Platform.environment['SHOT_FONTS']!;
    Future<void> load(String family, String file) async {
      final bytes = File('$fonts/$file').readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }

    await load('MaterialIcons', 'MaterialIcons-Regular.otf');
    await load('Roboto', 'Roboto-Medium.ttf');
    for (final file in Directory(fonts).listSync().whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (name.contains('_') && name.endsWith('.ttf')) {
        await load(name.substring(0, name.length - 4), name);
      }
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      for (final id in [
        'buyer_tour', 'creator_tour', 'admin_tour', //
      ])
        'guide_seen_$id': true,
    });
    final firestore = FirebaseFirestore.instance;
    buyerRepository = MockBuyerRepository(products: _catalogue);
    adminCubit = AdminCubit();
    serviceLocator
      ..registerSingleton<StoryRepository>(FakeStoryRepository())
      ..registerSingleton<SupportRepository>(
        FirestoreSupportRepository(firestore: firestore),
      )
      ..registerSingleton<SafetyRepository>(
        FirestoreSafetyRepository(
          firestore: firestore,
          currentUser: () => null,
        ),
      )
      ..registerSingleton<AuthRepository>(_FakeAuthRepository())
      ..registerSingleton<CreatorRepository>(
        CreatorRepositoryImpl(
          CreatorRemoteDataSourceImpl(
            firestore: firestore,
            firebaseStorage: _FakeStorage(),
          ),
          orderActionsApi: _FakeOrderActions(),
        ),
      )
      ..registerSingleton<AdminLogRepository>(
        FirestoreAdminLogRepository(
          firestore: firestore,
          currentUser: () => null,
        ),
      );
  });
  tearDown(serviceLocator.reset);

  Widget app(Widget home, UserEntity user) => MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>(create: (_) => _SignedIn(user)),
      BlocProvider(
        create: (_) => BuyerBloc(repository: buyerRepository)
          ..add(BuyerWatchProducts())
          ..add(BuyerWatchCreators())
          ..add(BuyerWatchCategories()),
      ),
      BlocProvider(
        create: (_) => CreatorBloc(creatorRepository: serviceLocator()),
      ),
      BlocProvider.value(value: adminCubit),
      BlocProvider(
        create: (_) => AdminBloc(
          adminRepository: AdminRepositoryImpl(
            AdminRemoteDataSourceImpl(FirebaseFirestore.instance),
            userModerationApi: _FakeModeration(),
          ),
          logRepository: serviceLocator(),
        ),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightThemeMode,
      home: home,
    ),
  );

  final buyer = _user('b1', 'buyer');
  final creator = _user('c1', 'creator');
  final admin = _user('admin', 'super_admin');

  /// Opens tab [label] of the dashboard's bottom bar (or side bar).
  Future<void> Function(WidgetTester) tab(String label) =>
      (tester) => tester.tap(find.text(label).last);

  final screens =
      <
        String,
        (UserEntity, Widget Function(), Future<void> Function(WidgetTester)?)
      >{
        'welcome': (buyer, () => const WelcomeScreen(), null),
        'role': (buyer, () => RoleSelectionPage(tempUser: buyer), null),
        for (final label in ['Home', 'Shop', 'Wishlist', 'Cart', 'Account'])
          'buyer_$label': (
            buyer,
            () => BuyerDashboardPage(user: buyer, onLogout: () {}),
            tab(label),
          ),
        'buyer_filters': (
          buyer,
          () => BuyerDashboardPage(user: buyer, onLogout: () {}),
          (tester) async {
            await tester.tap(find.text('Shop').last);
            await _settle(tester);
            await tester.tap(find.text('Filter').last);
          },
        ),
        'buyer_sort': (
          buyer,
          () => BuyerDashboardPage(user: buyer, onLogout: () {}),
          (tester) async {
            await tester.tap(find.text('Shop').last);
            await _settle(tester);
            await tester.tap(find.text('Sort').last);
          },
        ),
        'buyer_product': (
          buyer,
          () => BuyerDashboardPage(user: buyer, onLogout: () {}),
          (tester) async {
            await tester.tap(find.text('Shop').last);
            await _settle(tester);
            final product = find.text(mockProducts.first.name);
            while (product.evaluate().isEmpty) {
              await tester.drag(find.byType(SearchTab), const Offset(0, -120));
              await tester.pump();
            }
            await tester.ensureVisible(product.first);
            await tester.pump();
            await tester.tap(product.first);
          },
        ),
        'buyer_store': (
          buyer,
          () => BuyerDashboardPage(user: buyer, onLogout: () {}),
          (tester) async {
            await tester.tap(find.text('Shop').last);
            await _settle(tester);
            await tester.tap(find.textContaining('Discover verified').last);
            await _settle(tester);
            await tester.tap(find.text('Asha Weaves').last);
          },
        ),
        'buyer_creators': (
          buyer,
          () => BuyerDashboardPage(user: buyer, onLogout: () {}),
          (tester) async {
            await tester.tap(find.text('Shop').last);
            await _settle(tester);
            await tester.tap(find.textContaining('Discover verified').last);
          },
        ),
        'buyer_category': (
          buyer,
          () => CategoryDetailsPage(
            categoryTitle: 'Pottery, Ceramics, Clay & Sculpture',
            userId: 'b1',
            onProductTap: (_) {},
            onOpenCart: () {},
          ),
          null,
        ),
        'buyer_checkout': (
          buyer,
          () => CheckoutPage(
            user: buyer,
            buyerRepository: buyerRepository,
            products: _catalogue.take(2).toList(),
            quantities: {for (final p in _catalogue.take(2)) p.id: 1},
            customizations: const {},
            onOrderPlaced: () {},
          ),
          null,
        ),
        'buyer_orders': (
          buyer,
          () => OrderHistoryPage(
            userId: 'b1',
            repository: buyerRepository,
            onReorder: (_) {},
          ),
          null,
        ),
        'buyer_order': (
          buyer,
          () => OrderHistoryPage(
            userId: 'b1',
            repository: buyerRepository,
            onReorder: (_) {},
          ),
          (tester) => tester.tap(find.textContaining('Order #')),
        ),
        'buyer_addresses': (
          buyer,
          () => SavedAddressesPage(userId: 'b1', repository: buyerRepository),
          null,
        ),
        'buyer_settings': (
          buyer,
          () => BuyerAccountPage(
            user: buyer,
            repository: serviceLocator(),
            onProfileUpdated: (_) {},
          ),
          null,
        ),
        'story': (
          buyer,
          () => StoryDetailPage(story: FakeStoryRepository.sampleStories.first),
          null,
        ),
        'about': (buyer, () => const AboutMadeByHandsPage(), null),
        'terms': (buyer, () => const BuyerTermsAndConditionsPage(), null),
        'guide': (
          buyer,
          () => const UserGuidePage(activeAudience: GuideAudience.buyer),
          null,
        ),
        'guide_task': (
          buyer,
          () => const UserGuidePage(activeAudience: GuideAudience.buyer),
          (tester) => tester.tap(find.text('Track my order')),
        ),
        'buyer_blocked': (
          buyer,
          () => const BlockedPeoplePage(userId: 'b1'),
          null,
        ),
        'support': (
          buyer,
          () => SupportCenterPage(user: buyer, repository: serviceLocator()),
          null,
        ),
        for (final label in [
          'Dashboard',
          'Products',
          'Orders',
          'Earnings',
          'Profile',
        ])
          'creator_$label': (
            creator,
            () => CreatorFlowWrapper(user: creator),
            tab(label),
          ),
        'creator_order': (
          creator,
          () => CreatorFlowWrapper(user: creator),
          (tester) async {
            await tester.tap(find.text('Orders').last);
            await _settle(tester);
            // Short screens show the orders after scrolling past the search.
            await tester.drag(
              find.byType(NestedScrollView),
              const Offset(0, -200),
            );
            await tester.pumpAndSettle();
            final order = find.textContaining('Order #').first;
            await tester.ensureVisible(order);
            await tester.pump();
            await tester.tap(order);
          },
        ),
        'creator_add_product': (
          creator,
          () => AddProductPage(profile: _profile),
          null,
        ),
        'creator_onboarding': (
          creator,
          () => CreatorOnboardingPage(user: creator, existingProfile: _profile),
          null,
        ),
        'creator_verification': (
          creator,
          () => CreatorVerificationPage(profile: _profile),
          null,
        ),
        'creator_bank': (
          creator,
          () => ManageBankAccountPage(profile: _profile),
          null,
        ),
        for (var section = 0; section < 14; section++)
          'admin_$section': (
            admin,
            () => const AdminDashboardPage(),
            (_) async => adminCubit.changePage(section),
          ),
      };

  for (final MapEntry(key: name, value: (user, build, open))
      in screens.entries) {
    testWidgets('$name fits every screen size', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final MapEntry(key: device, value: size) in _sizes.entries) {
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = _textScale(device);
        await tester.pumpWidget(app(build(), user));
        await _settle(tester);
        if (open != null) {
          await open(tester);
          await _settle(tester);
        }
        expect(tester.takeException(), isNull, reason: '$name on $device');
        if (_shots != null) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('$_shots/${device}_$name.png'),
          );
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        adminCubit.changePage(0);
      }
    });
  }

  /// Opens a page through the website's own links.
  Future<void> Function(WidgetTester) web(void Function(WebNav nav) open) =>
      (tester) async =>
          open(tester.widget<WebShell>(find.byType(WebShell)).nav);

  Future<void> Function(WidgetTester) click(
    void Function(WebNav nav) open,
    Finder Function() target,
  ) => (tester) async {
    await web(open)(tester);
    await _settle(tester);
    await tester.ensureVisible(target().first);
    await tester.pump();
    await tester.tap(target().first);
  };

  Widget shop() => BuyerDashboardPage(user: buyer, onLogout: () {});
  Widget studio() => CreatorFlowWrapper(user: creator);

  Future<void> fillCart(WidgetTester tester) async {
    final bloc = tester.element(find.byType(WebShell)).read<BuyerBloc>();
    for (final product in bloc.state.products.take(2)) {
      bloc
        ..add(BuyerUpdateCartQuantity(product, 1))
        ..add(BuyerToggleFavorite(userId: 'b1', product: product));
    }
    await _settle(tester);
  }

  final website =
      <
        String,
        (UserEntity, Widget Function(), Future<void> Function(WidgetTester)?)
      >{
        'landing': (buyer, () => const WelcomeScreen(), null),
        'landing_about': (
          buyer,
          () => const WelcomeScreen(),
          web((nav) => nav.about()),
        ),
        'landing_privacy': (
          buyer,
          () => const WelcomeScreen(),
          web((nav) => nav.privacy()),
        ),
        for (final (name, open) in <(String, void Function(WebNav))>[
          ('home', (nav) {}),
          ('shop', (nav) => nav.shop()),
          ('shop_search', (nav) => nav.shop(query: 'nothing at all')),
          ('creators', (nav) => nav.creators()),
          ('stories', (nav) => nav.stories()),
          ('about', (nav) => nav.about()),
          ('wishlist_empty', (nav) => nav.wishlist()),
          ('cart_empty', (nav) => nav.cart()),
          ('notifications', (nav) => nav.notifications()),
          ('account', (nav) => nav.account()),
          ('orders', (nav) => nav.orders()),
          ('addresses', (nav) => nav.addresses()),
          ('support', (nav) => nav.support()),
          ('terms', (nav) => nav.terms()),
          ('guide', (nav) => nav.guide()),
          ('product', (nav) => nav.product(_catalogue.first)),
        ])
          name: (buyer, shop, web(open)),
        'store': (
          buyer,
          shop,
          click((nav) => nav.creators(), () => find.text('Asha Weaves')),
        ),
        'settings': (
          buyer,
          shop,
          click((nav) => nav.account(), () => find.text('Account settings')),
        ),
        'order': (
          buyer,
          shop,
          click((nav) => nav.orders(), () => find.textContaining('Order #')),
        ),
        'cart': (
          buyer,
          shop,
          (tester) async {
            await fillCart(tester);
            await web((nav) => nav.cart())(tester);
          },
        ),
        'wishlist': (
          buyer,
          shop,
          (tester) async {
            await fillCart(tester);
            await web((nav) => nav.wishlist())(tester);
          },
        ),
        'checkout': (
          buyer,
          shop,
          (tester) async {
            await fillCart(tester);
            await click((nav) => nav.cart(), () => find.text('Checkout'))(
              tester,
            );
          },
        ),
        for (final label in [
          'Dashboard',
          'Listings',
          'Orders',
          'Earnings',
          'Notifications',
          'Storefront',
        ])
          'studio_$label': (
            creator,
            studio,
            (tester) => tester.tap(find.text(label).first),
          ),
        for (final (name, order) in [
          ('new', 'order-aaaa1111'),
          ('active', 'order-bbbb2222'),
          ('delivered', 'order-cccc3333'),
        ])
          'studio_order_$name': (
            creator,
            studio,
            click(
              (nav) => nav.orders(),
              () => find.textContaining(
                '#${order.substring(order.length - 6).toUpperCase()}',
              ),
            ),
          ),
        'studio_store': (
          creator,
          studio,
          (tester) => tester.tap(find.text('View storefront')),
        ),
        'studio_piece': (
          creator,
          studio,
          (tester) async {
            await tester.tap(find.text('Listings').first);
            await _settle(tester);
            await tester.tap(find.text('Add a piece'));
          },
        ),
        'studio_support': (creator, studio, web((nav) => nav.support())),
      };

  for (final MapEntry(key: name, value: (user, build, open))
      in website.entries) {
    testWidgets('the website page $name fits every laptop size', (
      tester,
    ) async {
      debugWebDesign = true;
      addTearDown(() => debugWebDesign = null);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final size in [
        const Size(1000, 700),
        const Size(1280, 800),
        const Size(1440, 900),
        const Size(1920, 1080),
        // Pictures show the whole page.
        if (_shots != null) const Size(1440, 2600),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(app(build(), user));
        await _settle(tester);
        expect(find.byType(WebShell), findsOneWidget);
        if (open != null) {
          await open(tester);
          await _settle(tester);
        }
        expect(tester.takeException(), isNull, reason: '$name on $size');
        if (size.height == 2600) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('$_shots/web_$name.png'),
          );
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      }
    });
  }

  testWidgets('the wheel scrolls the page from the empty sides', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: PageWidth(
          child: ListView(
            controller: controller,
            children: const [SizedBox(height: 3000)],
          ),
        ),
      ),
    );
    for (final (index, x) in [20.0, 683.0, 1340.0].indexed) {
      final mouse = TestPointer(index + 1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(Offset(x, 300)));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 100)));
      await tester.pumpAndSettle();
      expect(controller.offset, 100.0 * (index + 1));
    }
  });

  // Section number, what to type, what stays and what goes.
  for (final (section, name, query, kept, hidden) in [
    (1, 'verifications', 'ravi', 'Ravi Kumar', null),
    (1, 'verifications (no match)', 'zzz', 'match your search', 'Ravi Kumar'),
    (3, 'categories', 'pott', 'Pottery', 'Textiles'),
    (6, 'support', '#a1b2', 'Suhani', null),
    (6, 'support (no match)', 'zzz', 'No tickets match', 'Suhani'),
    (7, 'payouts', '#CC3333', 'CC3333', 'BB2222'),
    (7, 'payouts (no match)', 'zzz', 'Nothing here matches', 'CC3333'),
  ]) {
    testWidgets('admin can search $name', (tester) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const AdminDashboardPage(), admin));
      await _settle(tester);
      adminCubit.changePage(section);
      await _settle(tester);
      if (hidden != null) {
        expect(find.textContaining(hidden), findsWidgets);
      }
      await tester.enterText(find.byType(TextField), query);
      await _settle(tester);
      expect(find.textContaining(kept), findsWidgets);
      if (hidden != null) expect(find.textContaining(hidden), findsNothing);
      await tester.tap(find.byTooltip('Clear search'));
      await _settle(tester);
      if (hidden != null) {
        expect(find.textContaining(hidden), findsWidgets);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('a creator can search their earnings', (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(const Scaffold(body: CreatorEarningsView(creatorId: 'c1')), creator),
    );
    await _settle(tester);
    expect(find.textContaining('DD4444'), findsWidgets);
    await tester.enterText(find.byType(TextField), '#cc3333');
    await _settle(tester);
    expect(find.textContaining('CC3333'), findsWidgets);
    expect(find.textContaining('DD4444'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await _settle(tester);
    expect(find.text('No orders match your search.'), findsOneWidget);
  });
}
