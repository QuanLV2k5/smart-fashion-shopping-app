import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_fashion/app/app.dart';
import 'package:smart_fashion/app/router/app_router.dart';
import 'package:smart_fashion/core/config/app_config.dart';
import 'package:smart_fashion/core/config/app_config_provider.dart';
import 'package:smart_fashion/features/admin/domain/admin_models.dart';
import 'package:smart_fashion/features/admin/presentation/admin_providers.dart';
import 'package:smart_fashion/features/auth/domain/user_role.dart';
import 'package:smart_fashion/features/auth/presentation/auth_providers.dart';
import 'package:smart_fashion/features/catalog/presentation/catalog_providers.dart';
import 'package:smart_fashion/features/orders/presentation/orders_providers.dart';
import 'package:smart_fashion/features/personalization/domain/personalization.dart';
import 'package:smart_fashion/features/personalization/presentation/personalization_providers.dart';

import '../auth/fake_auth_repository.dart';
import '../catalog/catalog_fixtures.dart';
import '../orders/my_orders_test.dart' show OrdersBackend;
import '../personalization/personalization_fixtures.dart';
import '../personalization/personalization_test.dart' show accountA, accountB;
import 'admin_flow_test.dart' show FakeAdminRepository;
import 'catalog_sales_test.dart' show SalesFake;

import 'package:smart_fashion/features/sales/presentation/sales_providers.dart';
import 'package:smart_fashion/features/sales/presentation/admin_sales_panel.dart';

const capture = bool.fromEnvironment('CAPTURE_ADMIN_UI');
final captureKey = GlobalKey();

Future<ProviderContainer> openApp(
  WidgetTester tester, {
  required FakeAuthRepository auth,
  String route = '/',
  Future<AccountAccess> Function(String?)? access,
}) async {
  final admin = FakeAdminRepository(
    initialCategories: const [
      AdminCategory(id: 'c1', name: 'Áo', slug: 'ao', isActive: true),
    ],
    initialProducts: [
      AdminProduct(
        id: 'p1',
        code: 'SF01',
        categoryId: 'c1',
        name: 'Áo Sơ Mi Linen',
        description: 'Mềm mại, thoáng mát',
        material: 'Linen',
        priceVnd: 249000,
        imagePaths: const [],
        isVisible: true,
        variants: const [
          AdminVariant(
            id: 'v1',
            productId: 'p1',
            sku: 'SF01_M',
            size: 'M',
            color: 'Trắng',
            stock: 3,
            stockRevision: 1,
          ),
        ],
      ),
    ],
  );
  final orders = OrdersBackend()..admins.add(accountA.id);
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(const AppConfig()),
      authRepositoryProvider.overrideWithValue(auth),
      catalogRepositoryProvider.overrideWithValue(FakeCatalogRepository()),
      adminRepositoryProvider.overrideWithValue(admin),
      salesRepositoryProvider.overrideWithValue(SalesFake()),
      ordersRepositoryProvider.overrideWithValue(orders),
      personalizationRepositoryProvider.overrideWithValue(
        FakePersonalizationRepository(),
      ),
      adminRoleForUserProvider.overrideWith(
        (ref, id) async =>
            id == accountA.id ? UserRole.admin : UserRole.customer,
      ),
      accountAccessProvider.overrideWith((ref) {
        final id = ref.watch(authenticatedUserIdProvider);
        return access?.call(id) ??
            Future.value(AccountAccess(userId: id, admin: id == accountA.id));
      }),
    ],
  );
  addTearDown(auth.close);
  addTearDown(container.dispose);
  container.read(appRouterProvider).go(route);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(key: captureKey, child: const SmartFashionApp()),
    ),
  );
  return container;
}

Future<void> capturePage(WidgetTester tester, String name) async {
  if (!capture) return;
  await tester.runAsync(() async {
    final boundary =
        captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    const output = String.fromEnvironment(
      'ADMIN_UI_OUTPUT',
      defaultValue: 'build/admin-preview',
    );
    final file = File('$output/admin-workspace-$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    if (capture) {
      final loader = FontLoader('BeVietnamPro')
        ..addFont(rootBundle.load('assets/fonts/BeVietnamPro-Regular.ttf'));
      await loader.load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });

  testWidgets(
    'Restored admin opens overview; all five tabs show management content',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = await openApp(
        tester,
        auth: FakeAuthRepository()..session = accountA,
      );
      await tester.pumpAndSettle();
      final router = container.read(appRouterProvider);
      expect(router.state.uri.path, '/admin');
      expect(find.text('Tổng quan cửa hàng'), findsOneWidget);
      expect(find.text('AI Stylist'), findsNothing);
      await capturePage(tester, 'overview');
      if (capture) {
        await tester.scrollUntilVisible(
          find.byType(SalesBarChart),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await capturePage(tester, 'sales');
      }
      final labels = [
        'Tổng quan',
        'Sản phẩm',
        'Danh mục',
        'Đơn hàng',
        'Quản lý',
      ];
      final paths = [
        '/admin',
        '/admin/products',
        '/admin/categories',
        '/admin/orders',
        '/admin/users',
      ];
      final titles = [
        'Tổng quan cửa hàng',
        'Quản lý Sản phẩm & Kho',
        'Quản lý Danh mục',
        'Quản lý đơn hàng',
        'Quản lý người dùng',
      ];
      for (var index = 0; index < labels.length; index++) {
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('admin-navigation')),
            matching: find.text(labels[index]),
          ),
        );
        await tester.pumpAndSettle();
        expect(router.state.uri.path, paths[index]);
        expect(find.text(titles[index]), findsOneWidget);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          index,
        );
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.text('Khám phá'), findsNothing);
        expect(tester.takeException(), isNull, reason: paths[index]);
        await capturePage(tester, 'tab-$index');
      }
      router.go('/admin/products/p1/edit');
      await tester.pumpAndSettle();
      expect(find.text('Sửa thông tin sản phẩm'), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Admin sign-in resolves role and opens management instead of customer destination',
    (tester) async {
      final auth = FakeAuthRepository();
      auth.onSignIn = () async => auth.setUser(accountA);
      final container = await openApp(
        tester,
        auth: auth,
        route: '/login?next=/checkout',
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('email')),
        accountA.email,
      );
      await tester.enterText(
        find.byKey(const ValueKey('password')),
        'fixture-password',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await tester.pumpAndSettle();
      expect(container.read(appRouterProvider).state.uri.path, '/admin');
      expect(find.text('Tổng quan cửa hàng'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Customer keeps existing navigation and cannot open any admin deep link',
    (tester) async {
      final container = await openApp(
        tester,
        auth: FakeAuthRepository()..session = accountB,
        route: '/account',
      );
      await tester.pumpAndSettle();
      expect(find.text('AI Stylist'), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-navigation')), findsNothing);
      for (final path in [
        '/admin',
        '/admin/products/p1/edit',
        '/admin/categories/c1/edit',
        '/admin/orders',
        '/admin/users/customer-b',
      ]) {
        container.read(appRouterProvider).go(path);
        await tester.pumpAndSettle();
        expect(container.read(appRouterProvider).state.uri.path, '/account');
        expect(find.byKey(const ValueKey('admin-navigation')), findsNothing);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Switching admin to customer while role loads removes private content immediately',
    (tester) async {
      final pending = Completer<AccountAccess>();
      final auth = FakeAuthRepository()..session = accountA;
      final container = await openApp(
        tester,
        auth: auth,
        access: (id) => id == accountB.id
            ? pending.future
            : Future.value(AccountAccess(userId: id, admin: id == accountA.id)),
      );
      await tester.pumpAndSettle();
      auth.setUser(accountB);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('admin-navigation')), findsNothing);
      expect(find.text('Tổng quan cửa hàng'), findsNothing);
      pending.complete(AccountAccess(userId: accountB.id));
      await tester.pumpAndSettle();
      expect(container.read(appRouterProvider).state.uri.path, '/account');
      expect(find.text('AI Stylist'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Loading or failed role never renders private admin pages and supports retry',
    (tester) async {
      final pending = Completer<AccountAccess>();
      var fail = true;
      final container = await openApp(
        tester,
        auth: FakeAuthRepository()..session = accountA,
        route: '/admin/products',
        access: (id) => fail
            ? pending.future
            : Future.value(AccountAccess(userId: id, admin: true)),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Quản lý Sản phẩm & Kho'), findsNothing);
      pending.completeError(StateError('fixture network error'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('admin-navigation')), findsNothing);
      fail = false;
      container.invalidate(accountAccessProvider);
      await tester.pumpAndSettle();
      expect(
        container.read(appRouterProvider).state.uri.path,
        '/admin/products',
      );
      expect(find.byKey(const ValueKey('admin-navigation')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Admin logout cancellation returns to admin; confirmed logout removes access',
    (tester) async {
      final container = await openApp(
        tester,
        auth: FakeAuthRepository()..session = accountA,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Đăng xuất quản trị'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Tiếp tục ở lại'));
      await tester.pumpAndSettle();
      expect(container.read(appRouterProvider).state.uri.path, '/admin');
      await tester.tap(find.byTooltip('Đăng xuất quản trị'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
      await tester.pumpAndSettle();
      expect(container.read(appRouterProvider).state.uri.path, '/login');
      expect(find.byKey(const ValueKey('admin-navigation')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Direct category editor loads current data and has a safe back destination',
    (tester) async {
      final container = await openApp(
        tester,
        auth: FakeAuthRepository()..session = accountA,
        route: '/admin/categories/c1/edit',
      );
      await tester.pumpAndSettle();
      expect(find.text('Áo'), findsOneWidget);
      expect(find.text('ao'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(
        container.read(appRouterProvider).state.uri.path,
        '/admin/categories',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Background access refresh preserves the current editor and unsaved draft',
    (tester) async {
      final pending = Completer<AccountAccess>();
      var reads = 0;
      final container = await openApp(
        tester,
        auth: FakeAuthRepository()..session = accountA,
        route: '/admin/products/p1/edit',
        access: (id) => ++reads == 1
            ? Future.value(AccountAccess(userId: id, admin: true))
            : pending.future,
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Áo Sơ Mi Linen'),
        'Bản nháp chưa lưu',
      );
      container.invalidate(accountAccessProvider);
      await tester.pump();
      expect(find.text('Bản nháp chưa lưu'), findsOneWidget);
      pending.complete(AccountAccess(userId: accountA.id, admin: true));
      await tester.pumpAndSettle();
      expect(
        container.read(appRouterProvider).state.uri.path,
        '/admin/products/p1/edit',
      );
      expect(find.text('Bản nháp chưa lưu'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final width in [320.0, 430.0]) {
    testWidgets('Admin navigation and management pages fit width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final container = await openApp(
        tester,
        auth: FakeAuthRepository()..session = accountA,
      );
      await tester.pumpAndSettle();
      for (final path in [
        '/admin',
        '/admin/products',
        '/admin/categories',
        '/admin/orders',
        '/admin/users',
      ]) {
        container.read(appRouterProvider).go(path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: path);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
