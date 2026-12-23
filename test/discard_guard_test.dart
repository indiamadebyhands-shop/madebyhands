import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/core/widgets/discard_guard.dart';
import 'package:madebyhands/features/admin/domain/entities/admin_log_entry.dart';
import 'package:madebyhands/features/admin/domain/repositories/admin_log_repository.dart';
import 'package:madebyhands/features/admin/domain/repositories/admin_repository.dart';
import 'package:madebyhands/features/admin/presentation/bloc/admin_bloc.dart';
import 'package:madebyhands/features/buyer/domain/entities/saved_address.dart';
import 'package:madebyhands/features/buyer/presentation/pages/saved_addresses_page.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_bank_account.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_product.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/creator/presentation/models/product_draft.dart';
import 'package:madebyhands/features/creator/presentation/pages/add_product_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_onboarding_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/creator_verification_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/manage_bank_account_page.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Creators implements CreatorRepository {
  @override
  Future<Either<Failure, CreatorBankAccount?>> getCreatorBankAccount(
    String uid,
  ) async => right(
    const CreatorBankAccount(
      uid: 'c1',
      accountHolderName: 'Asha Rao',
      accountNumber: '123456789012',
      accountType: 'Savings',
      bankName: 'Test Bank',
      branchName: 'Main',
      ifscCode: 'TEST0001234',
    ),
  );

  @override
  Future<Either<Failure, VerificationDocuments?>> getVerificationDocuments(
    String uid,
  ) async => right(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Admins implements AdminRepository {
  @override
  Future<Either<Failure, List<String>>> getCategories({
    bool seedDefaults = false,
  }) async => right(const ['Pottery']);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoLogs implements AdminLogRepository {
  @override
  Future<void> log({
    required AdminLogCategory category,
    required String action,
    required String summary,
    String targetId = '',
  }) async {}

  @override
  Stream<List<AdminLogEntry>> watchLogs({int limit = 300}) =>
      const Stream.empty();
}

final _profile = CreatorProfile(
  uid: 'c1',
  name: 'Asha Rao',
  profileImage: '',
  bio: 'Potter',
  location: 'Jaipur',
  socialLinks: [],
  portfolio: [],
  story: '',
);

final _product = CreatorProduct(
  id: 'p1',
  name: 'Clay Vase',
  description: 'A vase',
  images: const [],
  category: 'Pottery',
  categories: const ['Pottery'],
  price: 1299,
  stock: 4,
  materials: 'Clay',
  dimensions: 'about a hand wide',
  weight: '500 g',
  shippingInfo: 'Dispatches in 2–3 working days',
  creatorUid: 'c1',
  creatorName: 'Asha',
  status: 'Approved',
  isActive: true,
  createdAt: DateTime(2026),
);

/// Opens [open] from a page that shows "Start".
Future<void> _start(
  WidgetTester tester,
  Future<void> Function(BuildContext context) open,
) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final creators = _Creators();
  serviceLocator.registerSingleton<CreatorRepository>(creators);
  addTearDown(serviceLocator.reset);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CreatorBloc(creatorRepository: creators)),
        BlocProvider(
          create: (_) =>
              AdminBloc(adminRepository: _Admins(), logRepository: _NoLogs()),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightThemeMode,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => open(context),
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Start'));
  await tester.pumpAndSettle();
}

Future<void> Function(BuildContext) _page(Widget page) =>
    (context) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

final _asking = find.text('Discard changes?');

/// Untouched: leaves at once. Changed: asks, keeps editing, then discards.
Future<void> _checkGuard(
  WidgetTester tester,
  Future<void> Function(BuildContext) open,
  String field,
) async {
  await _start(tester, open);
  await _back(tester);
  expect(_asking, findsNothing);
  expect(find.text('Start'), findsOneWidget);

  await tester.tap(find.text('Start'));
  await tester.pumpAndSettle();
  final input = find.widgetWithText(TextFormField, field).first;
  await tester.enterText(input, 'Changed');
  await _back(tester);
  expect(_asking, findsOneWidget);
  await tester.tap(find.text('Keep editing'));
  await tester.pumpAndSettle();
  expect(find.text('Changed'), findsOneWidget);

  await _back(tester);
  await tester.tap(find.text('Discard'));
  await tester.pumpAndSettle();
  expect(find.text('Changed'), findsNothing);
  expect(find.text('Start'), findsOneWidget);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('asks before edits are lost:', () {
    testWidgets('product', (tester) async {
      await _checkGuard(
        tester,
        _page(AddProductPage(profile: _profile, initialProduct: _product)),
        'Clay Vase',
      );
    });
    testWidgets('payout details', (tester) async {
      await _checkGuard(
        tester,
        _page(ManageBankAccountPage(profile: _profile)),
        'Test Bank',
      );
    });
    testWidgets('verification', (tester) async {
      await _checkGuard(
        tester,
        _page(CreatorVerificationPage(profile: _profile)),
        'Address *',
      );
    });
    testWidgets('creator profile', (tester) async {
      await _checkGuard(
        tester,
        _page(
          CreatorOnboardingPage(
            user: UserEntity(
              uid: 'c1',
              email: '',
              name: 'Asha',
              role: 'creator',
            ),
            existingProfile: _profile,
          ),
        ),
        'Potter',
      );
    });
    testWidgets('address', (tester) async {
      await _checkGuard(
        tester,
        (context) => showSavedAddressForm(
          context,
          existing: const SavedAddress(
            id: 'a',
            label: 'Home',
            recipientName: 'Suhani',
            phone: '9876543210',
            addressLine: '21 Craft Lane',
            city: 'Jaipur',
            state: 'Rajasthan',
            postalCode: '302001',
          ),
        ),
        'Suhani',
      );
    });
  });

  testWidgets('an address sheet also asks when tapped outside', (tester) async {
    await _start(tester, showSavedAddressForm);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Recipient name'),
      'Suhani',
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(_asking, findsOneWidget);
  });

  testWidgets('website menu links ask too', (tester) async {
    var text = '';
    var left = 0;
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: DiscardGuard(
          hasChanges: () => text.isNotEmpty,
          child: Builder(
            builder: (inner) {
              context = inner;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    DiscardGuard.leave(context, () => left++);
    expect(left, 1);
    text = 'typed';
    DiscardGuard.leave(context, () => left++);
    await tester.pumpAndSettle();
    expect(left, 1);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(left, 2);
  });

  group('Add product with drafts', () {
    final open = _page(AddProductPage(profile: _profile));
    Finder name(String text) => find.widgetWithText(TextFormField, text);

    setUp(() async {
      await ProductDraftStore.save('c1', 'a', const ProductDraft(name: 'Bowl'));
    });

    testWidgets('a draft can be finished', (tester) async {
      await _start(tester, open);
      expect(find.text('Finish a draft or start new?'), findsOneWidget);
      await tester.tap(find.text('Bowl'));
      await tester.pumpAndSettle();
      expect(name('Bowl'), findsOneWidget);

      // Leaving saves it in place, without asking.
      await tester.enterText(name('Bowl'), 'Big bowl');
      await _back(tester);
      expect(_asking, findsNothing);
      final drafts = await ProductDraftStore.load('c1');
      expect(drafts.single.draft.name, 'Big bowl');
    });

    testWidgets('a new product keeps the older draft', (tester) async {
      await _start(tester, open);
      await tester.tap(find.text('Add new product').last);
      await tester.pumpAndSettle();
      expect(name('Bowl'), findsNothing);
      await tester.enterText(find.byType(TextFormField).first, 'Plate');
      await _back(tester);
      final drafts = await ProductDraftStore.load('c1');
      expect(drafts.map((d) => d.draft.name), ['Plate', 'Bowl']);
    });

    testWidgets('going back from the question leaves the page', (tester) async {
      await _start(tester, open);
      await _back(tester);
      expect(find.text('Start'), findsOneWidget);
      expect(await ProductDraftStore.load('c1'), hasLength(1));
    });

    testWidgets('a draft can be deleted', (tester) async {
      await _start(tester, open);
      await tester.tap(find.byTooltip('Delete draft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      // It was the only one, so the empty form is next.
      expect(find.text('Finish a draft or start new?'), findsNothing);
      expect(find.text('Add new product'), findsOneWidget);
      expect(await ProductDraftStore.load('c1'), isEmpty);
    });
  });
}
