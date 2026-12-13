import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_fashion/core/config/app_config.dart';
import 'package:smart_fashion/core/config/app_config_provider.dart';
import 'package:smart_fashion/core/theme/app_theme.dart';
import 'package:smart_fashion/features/auth/presentation/auth_providers.dart';
import 'package:smart_fashion/features/catalog/domain/catalog.dart';
import 'package:smart_fashion/features/catalog/presentation/home_page.dart';
import 'package:smart_fashion/features/catalog/presentation/catalog_providers.dart';
import 'package:smart_fashion/features/orders/presentation/order_detail_page.dart';
import 'package:smart_fashion/features/orders/presentation/my_orders_page.dart';
import 'package:smart_fashion/features/orders/domain/orders.dart';
import 'package:smart_fashion/features/orders/domain/checkout.dart';
import 'package:smart_fashion/features/orders/presentation/orders_providers.dart';
import 'package:smart_fashion/features/orders/presentation/widgets/order_widgets.dart';
import 'package:smart_fashion/features/personalization/data/review_moderation_repository.dart';
import 'package:smart_fashion/features/personalization/presentation/admin_reviews_page.dart';
import 'package:smart_fashion/features/personalization/presentation/reviews_page.dart';
import 'package:smart_fashion/features/personalization/presentation/personalization_providers.dart';

import '../auth/fake_auth_repository.dart';
import '../catalog/catalog_fixtures.dart';
import '../orders/my_orders_test.dart' as orders;
import 'personalization_fixtures.dart';
import 'personalization_test.dart' show pumpPersonalization;

class ModerationFake implements ReviewModerationRepository {
  String status = 'pending';
  int version = 0, writes = 0;
  @override
  Future<ModerationPage> list(String user, String filter, int offset) async =>
      ModerationPage.fromJson({
        'items': filter == 'all' || filter == status
            ? [
                {
                  'id': 'r1',
                  'product_name': 'Áo thun Essential',
                  'author_name': 'Người mua hàng',
                  'body': 'Chất vải mềm, mặc vừa size.',
                  'rating': 5,
                  'created_at': '2026-11-30T08:00:00Z',
                  'moderation_status': status,
                  'moderation_version': version,
                  'moderation_note': '',
                },
              ]
            : <dynamic>[],
        'has_more': false,
        'pending_count': status == 'pending' ? 1 : 0,
      });
  @override
  Future<void> moderate(
    String user,
    ModerationReview review,
    String target,
    String note,
  ) async {
    writes++;
    status = target;
    version++;
  }
}

class PreviewOrders extends orders.OrdersBackend {
  @override
  Future<OrdersResult> list(
    String userId,
    String filter,
    OrderJson? cursor, {
    bool admin = false,
  }) async => OrdersResult.fromJson({
    'items': [
      {
        'id': 'order',
        'order_number': 'SF-20261130-001',
        'status': status,
        'total_vnd': 448000,
        'distinct_line_count': 2,
        'product_names': ['Áo thun Essential', 'Jeans Straight'],
        'products': [
          for (final p in [
            product(),
            product(code: 'SF02', name: 'Jeans Straight', price: 249000),
          ])
            {
              'product_id': p.id,
              'product_code': p.code,
              'product_name': p.name,
              'quantity': 1,
              'size': 'M',
              'color': p.code == 'SF01' ? 'Trắng ngà' : 'Xanh denim',
              'line_total_vnd': p.priceVnd,
              'image_paths': <String>[],
              'review_status': null,
            },
        ],
      },
    ],
    'next_cursor': null,
  });
}

class FreshCatalog extends FakeCatalogRepository {
  @override
  Future<CatalogSnapshot> loadCatalog() async {
    final old = fixtureCatalog();
    return CatalogSnapshot(
      categories: old.categories,
      products: [
        for (final p in old.products)
          CatalogProduct(
            id: p.id,
            code: p.code,
            categoryId: p.categoryId,
            name: p.name,
            description: p.description,
            material: p.material,
            priceVnd: p.priceVnd,
            imageUrls: p.imageUrls,
            variants: p.variants,
            newArrivalUntil: DateTime.now().add(const Duration(days: 7)),
          ),
      ],
    );
  }
}

const capture = bool.fromEnvironment('CAPTURE_COMMERCE_UI');
final captureKey = GlobalKey();
Future<void> photo(WidgetTester tester, String name) async {
  if (!capture) return;
  await tester.runAsync(() async {
    final boundary =
        captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    const output = String.fromEnvironment(
      'COMMERCE_UI_OUTPUT',
      defaultValue: 'build/commerce-preview',
    );
    final file = File('$output/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> mount(
  WidgetTester tester,
  Widget child, {
  ModerationFake? moderation,
  orders.OrdersBackend? orderBackend,
  FakePersonalizationRepository? personalization,
}) async {
  final auth = FakeAuthRepository()..session = FakeAuthRepository.user;
  addTearDown(auth.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(const AppConfig()),
        authRepositoryProvider.overrideWithValue(auth),
        catalogRepositoryProvider.overrideWithValue(FreshCatalog()),
        personalizationRepositoryProvider.overrideWithValue(
          personalization ?? FakePersonalizationRepository(),
        ),
        if (orderBackend != null)
          ordersRepositoryProvider.overrideWithValue(orderBackend),
        if (moderation != null)
          reviewModerationRepositoryProvider.overrideWithValue(moderation),
      ],
      child: RepaintBoundary(
        key: captureKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: child,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (capture) {
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/images/catalog/campaign.png'),
        captureKey.currentContext!,
      );
      await precacheImage(
        const AssetImage('assets/images/catalog/products-atlas.png'),
        captureKey.currentContext!,
      );
    });
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(() async {
    if (capture) {
      await (FontLoader('BeVietnamPro')
            ..addFont(rootBundle.load('assets/fonts/BeVietnamPro-Regular.ttf')))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });
  test('New-arrival badge expires instead of staying new forever', () {
    final p = product();
    CatalogProduct tagged(DateTime until) => CatalogProduct(
      id: p.id,
      code: p.code,
      categoryId: p.categoryId,
      name: p.name,
      description: p.description,
      material: p.material,
      priceVnd: p.priceVnd,
      imageUrls: p.imageUrls,
      variants: p.variants,
      newArrivalUntil: until,
    );
    expect(tagged(DateTime.utc(2100)).isNew, isTrue);
    expect(tagged(DateTime.utc(2000)).isNew, isFalse);
    expect(p.isNew, isFalse);
  });
  testWidgets('Home has new arrivals, cart icon and centered AI navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await mount(tester, const HomePage());
    final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(
      nav.destinations
          .whereType<NavigationDestination>()
          .map((d) => d.label)
          .toList(),
      ['Trang chủ', 'Khám phá', 'AI Stylist', 'Yêu thích', 'Tài khoản'],
    );
    expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
    expect(find.text('Giỏ'), findsNothing);
    await photo(tester, 'customer-home');
    await tester.scrollUntilVisible(
      find.text('Mới về').first,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await photo(tester, 'customer-new-arrivals');
    expect(find.text('Mới về'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Pending review is private and the submission screen is read-only after sending',
    (tester) async {
      final repository = FakePersonalizationRepository()
        ..page = reviewPage(
          stars: 5,
          body: 'Đánh giá chờ duyệt',
          status: 'pending',
        );
      await pumpPersonalization(tester, repository, '/products/SF01/review');
      expect(find.text('Chờ duyệt'), findsOneWidget);
      expect(find.text('Đánh giá chờ duyệt'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Gửi đánh giá'), findsNothing);
      expect(find.text('Xem đánh giá'), findsOneWidget);
    },
  );
  testWidgets(
    'Admin approval requires confirmation and updates the moderation queue',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = ModerationFake();
      await mount(tester, const AdminReviewsPage(), moderation: repo);
      await photo(tester, 'admin-review-queue');
      await tester.tap(find.widgetWithText(FilledButton, 'Duyệt'));
      await tester.pumpAndSettle();
      expect(repo.writes, 0);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Duyệt'),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.writes, 1);
      expect(repo.status, 'approved');
      expect(find.text('Đã duyệt và công khai đánh giá.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final width in [320.0, 430.0]) {
    testWidgets('Review queue fits narrow screens and large text: $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await mount(
        tester,
        const AdminReviewsPage(),
        moderation: ModerationFake(),
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'Delivered product has review and buy-again actions; processing product does not',
    (tester) async {
      final auth = FakeAuthRepository()..session = FakeAuthRepository.user;
      final backend = orders.OrdersBackend()
        ..status = 'completed'
        ..includeProductIds = true;
      await orders.open(
        tester,
        auth,
        backend,
        const OrderDetailPage(orderId: 'order'),
      );
      expect(find.text('Đã giao'), findsWidgets);
      expect(find.text('Mua lại'), findsOneWidget);
      expect(find.byType(DeliveredProductActions), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(OrderDetailPage)),
      );
      backend.status = 'pending';
      container.invalidate(orderDetailProvider);
      await tester.pumpAndSettle();
      expect(find.byType(DeliveredProductActions), findsNothing);
      expect(find.text('Mua lại'), findsNothing);
    },
  );
  testWidgets(
    'Shipping order card shows photos and a distinct delivery status',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await mount(
        tester,
        const MyOrdersPage(),
        orderBackend: PreviewOrders()..status = 'shipping',
      );
      expect(find.text('Áo thun Essential'), findsOneWidget);
      expect(find.text('Đơn hàng đang trên đường đến bạn'), findsOneWidget);
      expect(find.text('Đang giao'), findsWidgets);
      expect(find.text('Mua lại'), findsNothing);
      await photo(tester, 'customer-shipping-order');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Delivered order card offers review and buy again', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await mount(
      tester,
      const MyOrdersPage(),
      orderBackend: PreviewOrders()..status = 'completed',
    );
    expect(find.text('Đánh giá'), findsOneWidget);
    expect(find.text('Mua lại'), findsOneWidget);
    await photo(tester, 'customer-delivered-order');
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Own pending review is visible without publishing it in the product list',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await mount(
        tester,
        const ReviewsPage(productId: 'SF01'),
        personalization: FakePersonalizationRepository()
          ..page = reviewPage(
            stars: 5,
            body: 'Chất vải mềm và mặc vừa size.',
            status: 'pending',
          ),
      );
      expect(find.text('Chờ duyệt'), findsOneWidget);
      expect(find.text('Chưa có đánh giá'), findsOneWidget);
      expect(find.text('Viết đánh giá'), findsNothing);
      await photo(tester, 'customer-pending-review');
    },
  );
}
