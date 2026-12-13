import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_fashion/core/services/supabase_provider.dart';
import 'package:smart_fashion/features/admin/domain/admin_models.dart';
import 'package:smart_fashion/features/admin/presentation/admin_providers.dart';
import 'package:smart_fashion/features/admin/presentation/products/admin_product_photo.dart';
import 'package:smart_fashion/features/admin/presentation/widgets/delete_catalog_button.dart';
import 'package:smart_fashion/features/auth/presentation/auth_providers.dart';
import 'package:smart_fashion/features/orders/presentation/my_orders_page.dart';
import 'package:smart_fashion/features/sales/domain/sales.dart';
import 'package:smart_fashion/features/sales/presentation/admin_sales_panel.dart';
import 'package:smart_fashion/features/sales/presentation/best_sellers_section.dart';
import 'package:smart_fashion/features/sales/presentation/sales_providers.dart';
import 'package:smart_fashion/features/catalog/domain/catalog.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/fake_auth_repository.dart';
import '../catalog/catalog_fixtures.dart';
import '../orders/my_orders_test.dart' as orders;
import 'admin_flow_test.dart' show FakeAdminRepository;

const category = AdminCategory(id: 'c', name: 'Áo', slug: 'ao', isActive: true);
final item = AdminProduct(
  id: 'p',
  code: 'SF13',
  categoryId: 'c',
  name: 'Áo Core',
  description: '',
  material: 'Cotton',
  priceVnd: 99000,
  imagePaths: const ['demo-20261121/SF13.jpg'],
  isVisible: true,
  variants: const [],
);

class SalesFake implements SalesRepository {
  final requests = <int>[];
  @override
  Future<List<BestSeller>> bestSellers() async => const [];
  @override
  Future<SalesReport> report(String id, int days) async {
    requests.add(days);
    return SalesReport(
      revenue: 10000,
      orders: 1,
      units: 5,
      daily: List.generate(
        days,
        (i) => SalesDay(
          DateTime(2026, 11, i + 1),
          i == 0 ? 10000 : 0,
          i == 0 ? 1 : 0,
          i == 0 ? 5 : 0,
        ),
      ),
      products: const [
        BestSeller(productId: 'p', units: 5, name: 'Áo Core', revenue: 10000),
      ],
    );
  }
}

class StorageBackend extends Fake implements SupabaseClient {
  @override
  final storage = SupabaseStorageClient(
    'https://fixture.supabase.co/storage/v1',
    {},
  );
}

void main() {
  testWidgets(
    'Deletion requires confirmation, category dependencies produce a useful error',
    (tester) async {
      final repository = FakeAdminRepository(
        initialCategories: [category],
        initialProducts: [item],
      );
      final auth = FakeAuthRepository()..session = FakeAuthRepository.user;
      addTearDown(auth.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminRepositoryProvider.overrideWithValue(repository),
            authRepositoryProvider.overrideWithValue(auth),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  DeleteCatalogButton(id: 'c', name: 'Áo', category: true),
                  DeleteCatalogButton(id: 'p', name: 'Áo Core'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Xóa sản phẩm'));
      await tester.pumpAndSettle();
      expect(repository.products.length, 1);
      await tester.tap(find.text('Giữ lại'));
      await tester.pumpAndSettle();
      expect(repository.products.length, 1);
      await tester.tap(find.byTooltip('Xóa danh mục'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
      await tester.pumpAndSettle();
      expect(find.text('Danh mục còn sản phẩm.'), findsOneWidget);
      expect(repository.categories.length, 1);
      await tester.tap(find.byTooltip('Xóa sản phẩm'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
      await tester.pumpAndSettle();
      expect(repository.products, isEmpty);
      await tester.tap(find.byTooltip('Xóa danh mục'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
      await tester.pumpAndSettle();
      expect(repository.categories, isEmpty);
    },
  );

  testWidgets(
    'Admin image converts a Storage path into the product-images public URL',
    (tester) async {
      final client = StorageBackend();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [supabaseClientProvider.overrideWithValue(client)],
          child: MaterialApp(
            home: SizedBox(
              width: 64,
              height: 64,
              child: AdminProductPhoto(product: item),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as NetworkImage).url,
        'https://fixture.supabase.co/storage/v1/object/public/product-images/demo-20261121/SF13.jpg',
      );
    },
  );

  for (final admin in [false, true]) {
    testWidgets('Order filters stay in one scrollable row; admin=$admin', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = FakeAuthRepository()..session = FakeAuthRepository.user;
      final backend = orders.OrdersBackend()
        ..admins.add(FakeAuthRepository.user.id);
      await orders.open(tester, auth, backend, MyOrdersPage(admin: admin));
      final chips = find.byType(ChoiceChip);
      final y = tester.getTopLeft(chips.first).dy;
      for (var i = 1; i < chips.evaluate().length; i++) {
        expect(tester.getTopLeft(chips.at(i)).dy, y);
      }
      if (admin) {
        await tester.drag(
          find.byKey(const ValueKey('order-status-strip')),
          const Offset(-220, 0),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Đang giao'));
        await tester.tap(find.text('Đang giao'));
        await tester.pumpAndSettle();
        expect(backend.calls.last.$2, 'shipping');
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Sales report switches periods, chart metrics and explains actual totals',
    (tester) async {
      final repository = SalesFake();
      final auth = FakeAuthRepository()..session = FakeAuthRepository.user;
      addTearDown(auth.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            salesRepositoryProvider.overrideWithValue(repository),
            authRepositoryProvider.overrideWithValue(auth),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: AdminSalesPanel()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 đơn đã giao · 5 sản phẩm đã bán'), findsOneWidget);
      await tester.tap(find.text('Số lượng bán'));
      await tester.pumpAndSettle();
      expect(find.text('Cao nhất: 5 sản phẩm'), findsOneWidget);
      await tester.tap(find.text('30 ngày'));
      await tester.pumpAndSettle();
      expect(repository.requests, [7, 30]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Home best sellers preserves server quantity order and shows only matching catalog products',
    (tester) async {
      final p = product();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bestSellersProvider.overrideWith(
              (ref) async => [
                BestSeller(productId: p.id, units: 8),
                const BestSeller(productId: 'deleted', units: 7),
              ],
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BestSellersSection(
                  catalog: CatalogSnapshot(categories: const [], products: [p]),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Đã bán 8'), findsOneWidget);
      expect(find.text('Đã bán 7'), findsNothing);
      expect(find.text('#1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
