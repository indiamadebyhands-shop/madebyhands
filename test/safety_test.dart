import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/services/notification_routing.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/admin/domain/entities/admin_log_entry.dart';
import 'package:madebyhands/features/admin/domain/repositories/admin_log_repository.dart';
import 'package:madebyhands/features/admin/presentation/bloc/admin_cubit.dart';
import 'package:madebyhands/features/buyer/data/mock_buyer_repository.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/entities/product_review.dart';
import 'package:madebyhands/features/buyer/domain/entities/public_creator.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/pages/product_details_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/public_creator_storefront_page.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/safety/domain/content_report.dart';
import 'package:madebyhands/features/safety/domain/safety_repository.dart';
import 'package:madebyhands/features/safety/presentation/admin_reports_view.dart';
import 'package:madebyhands/features/safety/presentation/blocked_people_page.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_safety_repository.dart';

Product _product(String id, String creatorUid) => Product(
  id: id,
  name: id,
  artisan: 'Asha',
  category: 'Pottery',
  description: '',
  price: 100,
  rating: 0,
  color: Colors.brown,
  icon: Icons.local_florist,
  stock: 3,
  creatorUid: creatorUid,
);

class _ReviewedRepository extends MockBuyerRepository {
  _ReviewedRepository()
    : super(products: [_product('Vase', 'c1'), _product('Bowl', 'c2')]);

  @override
  Stream<List<ProductReview>> watchProductReviews(String productId) =>
      Stream.value([
        for (final (id, name) in [('b1', 'Me'), ('b2', 'Rude Person')])
          ProductReview(
            id: id,
            buyerId: id,
            buyerName: name,
            rating: 4,
            comment: 'Words by $name',
            verifiedPurchase: true,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
      ]);
}

class _FakeLog implements AdminLogRepository {
  final List<String> actions = [];

  @override
  Future<void> log({
    required AdminLogCategory category,
    required String action,
    required String summary,
    String targetId = '',
  }) async => actions.add(action);

  @override
  Stream<List<AdminLogEntry>> watchLogs({int limit = 300}) =>
      const Stream.empty();
}

void main() {
  late FakeSafetyRepository safety;
  late BuyerBloc bloc;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    safety = FakeSafetyRepository();
    serviceLocator.registerSingleton<SafetyRepository>(safety);
  });
  tearDown(serviceLocator.reset);

  // Made inside each test, so its streams run on that test's clock.
  void startBloc() {
    bloc = BuyerBloc(repository: _ReviewedRepository(), safety: safety)
      ..add(BuyerWatchProducts())
      ..add(const BuyerLoadCart('b1'))
      ..add(const BuyerWatchBlocked('b1'));
    // Not awaited: the test's clock has stopped by then.
    addTearDown(() {
      bloc.close();
    });
  }

  Future<void> show(WidgetTester tester, Widget page) async {
    startBloc();
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(theme: AppTheme.lightThemeMode, home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget productPage() => BlocBuilder<BuyerBloc, BuyerState>(
    builder: (context, state) => ProductDetailsPage(
      product: _product('Vase', 'c1'),
      isSaved: false,
      cartQuantity: 0,
      cartCount: 0,
      onSave: () {},
      onCartQuantityChanged: (_) {},
      onOpenCart: () {},
      onBuyNow: (_, _) {},
      onCustomizationChanged: (_) {},
      buyerRepository: bloc.repository,
      buyerId: 'b1',
      buyerName: 'Me',
      blockedIds: state.blockedIds,
    ),
  );

  test(
    'blocking hides products and the cart item, unblocking restores',
    () async {
      startBloc();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      bloc.add(BuyerUpdateCartQuantity(_product('Vase', 'c1'), 1));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.products, hasLength(2));
      expect(bloc.state.cartQuantities, {'Vase': 1});

      await safety.block(const BlockedPerson(uid: 'c1', name: 'Asha'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.products.single.name, 'Bowl');
      expect(bloc.state.cartQuantities, isEmpty);

      await safety.unblock('c1');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.products, hasLength(2));
    },
  );

  testWidgets('a product can be reported, with a reason', (tester) async {
    await show(tester, productPage());
    await tester.tap(find.text('Report this product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(safety.reports, isEmpty, reason: 'a reason is needed first');
    await tester.tap(find.text('Spam or misleading'));
    await tester.enterText(find.byType(TextField).last, 'Copied photo');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    final report = safety.reports.single;
    expect(report.target.kind, ReportKind.product);
    expect(report.target.productId, 'Vase');
    expect(report.target.reportedUserId, 'c1');
    expect(report.reason, 'Spam or misleading');
    expect(report.details, 'Copied photo');
    expect(
      find.text('Thank you. Our team will check this report.'),
      findsOneWidget,
    );
  });

  testWidgets('a report that fails keeps the sheet open', (tester) async {
    safety.failWith = StateError('Please sign in again.');
    await show(tester, productPage());
    await tester.tap(find.text('Report this product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Something else'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not send the report'), findsOneWidget);
    expect(find.text('Send report'), findsOneWidget);
  });

  testWidgets('a reviewer can be reported and blocked, but not yourself', (
    tester,
  ) async {
    await show(tester, productPage());
    expect(find.byTooltip('Report or block'), findsOneWidget);
    await tester.tap(find.byTooltip('Report or block'));
    await tester.pumpAndSettle();
    expect(find.text('Report review'), findsOneWidget);
    await tester.tap(find.text('Block Rude Person'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(safety.blocked.single.uid, 'b2');
    expect(find.text('Words by Rude Person'), findsNothing);
    expect(find.text('Words by Me'), findsOneWidget);
  });

  testWidgets('blocking a creator leaves their store', (tester) async {
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const PublicCreatorStorefrontPage(
                  creator: PublicCreator(
                    uid: 'c1',
                    name: 'Asha',
                    businessName: 'Asha Clay',
                    profileImage: '',
                    bio: '',
                    location: '',
                    socialLinks: [],
                    portfolio: [],
                    story: '',
                  ),
                  buyerId: 'b1',
                  onProductTap: null,
                ),
              ),
            ),
            child: const Text('home'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Report or block'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block Asha Clay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.text('Asha Clay is blocked.'), findsOneWidget);
  });

  testWidgets('people can be unblocked', (tester) async {
    await safety.block(const BlockedPerson(uid: 'c1', name: 'Asha'));
    await show(tester, const BlockedPeoplePage(userId: 'b1'));
    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();
    expect(find.text('Nobody is blocked'), findsOneWidget);
  });

  testWidgets('an admin removes a review and resolves a report', (
    tester,
  ) async {
    final log = _FakeLog();
    serviceLocator.registerSingleton<AdminLogRepository>(log);
    safety.reports.addAll(const [
      ContentReport(
        id: 'r1',
        reason: 'Spam or misleading',
        target: ReportTarget(
          kind: ReportKind.review,
          productId: 'p1',
          reportedUserId: 'b2',
          title: 'A review',
        ),
      ),
      ContentReport(
        id: 'r2',
        reason: 'Something else',
        target: ReportTarget(
          kind: ReportKind.product,
          productId: 'p2',
          reportedUserId: 'c1',
          title: 'A product',
        ),
      ),
    ]);
    final cubit = AdminCubit();
    addTearDown(cubit.close);
    await show(
      tester,
      BlocProvider.value(
        value: cubit,
        child: const Scaffold(body: AdminReportsView()),
      ),
    );
    await tester.tap(find.text('Remove review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(safety.removedReviews, ['p1/b2']);
    expect(find.text('Resolved'), findsOneWidget);

    await tester.tap(find.text('Open Products'));
    expect(cubit.state, 2);
    await tester.tap(find.text('Mark as resolved'));
    await tester.pumpAndSettle();
    expect(find.text('Resolved'), findsNWidgets(2));
    expect(find.text('Mark as resolved'), findsNothing);
    expect(log.actions, ['review.removed', 'report.resolved']);
  });

  test('report alerts and the guide open the same admin section', () {
    expect(adminSectionForCategory('content_report'), 12);
    expect(GuideDestination.adminReports.adminSection, 12);
  });
}
