import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' show Either, right;
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_bank_account.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_product.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/creator/presentation/widgets/creator_checklist.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/domain/guide_tasks.dart';
import 'package:madebyhands/features/guide/presentation/first_time_tip.dart';
import 'package:madebyhands/features/guide/presentation/guide_task_page.dart';
import 'package:madebyhands/features/guide/presentation/user_guide_page.dart';
import 'package:madebyhands/init_dependencies.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCreatorRepository implements CreatorRepository {
  CreatorBankAccount? account;
  List<CreatorProduct> products = const [];

  @override
  Stream<List<CreatorProduct>> watchCreatorProducts(String uid) =>
      Stream.value(products);

  @override
  Future<Either<Failure, CreatorBankAccount?>> getCreatorBankAccount(
    String uid,
  ) async => right(account);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProduct extends Fake implements CreatorProduct {}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => guideRequests.value = null);

  test('every guide has tasks and topics, and links to its own role', () {
    for (final audience in GuideAudience.values) {
      for (final section in guideFor(audience)) {
        for (final topic in section.topics) {
          expect(topic.steps, isNotEmpty, reason: topic.title);
        }
      }
      for (final task in tasksFor(audience)) {
        expect(task.steps, isNotEmpty, reason: task.title);
        expect(task.destination?.audience, audience, reason: task.title);
      }
    }
  });

  test('search finds both picture guides and questions', () {
    expect(
      searchTasks(GuideAudience.buyer, ' REORDER ').single.title,
      'Order it again',
    );
    expect(
      searchGuide(GuideAudience.buyer, 'invoice').single.topics.single.title,
      'Download an invoice',
    );
  });

  testWidgets('a buyer opens a picture guide and is taken to the screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    const UserGuidePage(activeAudience: GuideAudience.buyer),
              ),
            ),
            child: const Text('dashboard'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('Admin'), findsNothing);
    await tester.tap(find.text('Track my order'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take me there'));
    await tester.pumpAndSettle();
    expect(find.text('dashboard'), findsOneWidget);
    expect(guideRequests.value, GuideDestination.buyerOrders);
  });

  testWidgets('another role\'s guide has no "Take me there"', (tester) async {
    final task = tasksFor(GuideAudience.creator).last;
    await tester.pumpWidget(
      MaterialApp(
        home: GuideTaskPage(
          task: task,
          audience: GuideAudience.creator,
          canOpen: false,
        ),
      ),
    );
    while (find.text('Next').evaluate().isNotEmpty) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Take me there'), findsNothing);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('every drawing and step fits a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final audience in GuideAudience.values) {
      for (final task in tasksFor(audience)) {
        await tester.pumpWidget(
          MaterialApp(
            home: GuideTaskPage(
              key: ValueKey(task),
              task: task,
              audience: audience,
              canOpen: true,
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: task.title);
        for (var i = 1; i < task.steps.length; i++) {
          await tester.tap(find.text('Next'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '${task.title} $i');
        }
        expect(find.text('Take me there'), findsOneWidget);
      }
    }
  });

  testWidgets('every question opens on a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 40000);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final audience in GuideAudience.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserGuideView(
              key: ValueKey(audience),
              audiences: GuideAudience.values,
              activeAudience: audience,
            ),
          ),
        ),
      );
      for (final section in guideFor(audience)) {
        await tester.tap(find.text(section.title));
        await tester.pumpAndSettle();
        for (final topic in section.topics) {
          await tester.tap(find.text(topic.title).last);
        }
        await tester.pumpAndSettle();
        expect(find.text(section.topics.last.steps.last), findsOneWidget);
        await tester.tap(find.text(section.title));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a tip goes away for good after "Got it"', (tester) async {
    const tip = MaterialApp(
      home: Scaffold(
        body: FirstTimeTip(id: 'tip', text: 'Hello'),
      ),
    );
    await tester.pumpWidget(tip);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(tip);
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsNothing);
  });

  group('creator checklist', () {
    late CreatorBloc bloc;
    setUp(() {
      final repository = _FakeCreatorRepository();
      serviceLocator.registerSingleton<CreatorRepository>(repository);
      bloc = CreatorBloc(creatorRepository: repository);
    });
    tearDown(() async {
      await bloc.close();
      await serviceLocator.reset();
    });

    Future<void> pump(WidgetTester tester, String status) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: bloc,
            child: Scaffold(
              body: SingleChildScrollView(
                child: CreatorChecklist(
                  profile: CreatorProfile(
                    uid: 'c1',
                    name: 'Asha',
                    profileImage: '',
                    bio: '',
                    location: '',
                    socialLinks: const [],
                    portfolio: const [],
                    story: '',
                    verificationStatus: status,
                  ),
                  doneChild: const Text('all done'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('steps open their screens; products wait for verification', (
      tester,
    ) async {
      await pump(tester, 'Not Verified');
      expect(find.text('1 of 4 done'), findsOneWidget);
      await tester.tap(find.text('Add your first product'));
      expect(guideRequests.value, isNull);
      await tester.tap(find.text('Get verified'));
      expect(guideRequests.value, GuideDestination.verification);
    });

    testWidgets('makes way for the normal card once all is done', (
      tester,
    ) async {
      final repository =
          serviceLocator<CreatorRepository>() as _FakeCreatorRepository;
      repository
        ..products = [_FakeProduct()]
        ..account = const CreatorBankAccount(
          uid: 'c1',
          accountHolderName: 'Asha',
          accountNumber: '12345678',
          accountType: 'Savings',
          bankName: 'Bank',
          branchName: 'Branch',
          ifscCode: 'ABCD0123456',
        );
      await pump(tester, 'Verified');
      expect(find.text('all done'), findsOneWidget);
    });
  });
}
