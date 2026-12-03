import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/shop_page_scaffold.dart';
import '../domain/admin_models.dart';
import 'admin_providers.dart';
import 'widgets/admin_widgets.dart';
import '../../sales/presentation/admin_sales_panel.dart';
import '../../sales/presentation/sales_providers.dart';

class AdminDashboardPage extends ConsumerWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(adminOverviewProductsProvider);
    final categories = ref.watch(adminCategoriesProvider);
    final items = products.asData?.value;
    final lowStock = [
      for (final product in items ?? <AdminProduct>[])
        for (final variant in product.variants)
          if (product.isVisible && variant.stock <= 5)
            (product: product, variant: variant),
    ]..sort((a, b) => a.variant.stock.compareTo(b.variant.stock));

    return AdminGuard(
      child: Scaffold(
        backgroundColor: AppColors.ivory,
        appBar: AppBar(
          title: const Text('Tổng quan cửa hàng'),
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              tooltip: 'Làm mới tổng quan',
              onPressed: () {
                ref.invalidate(adminOverviewProductsProvider);
                ref.invalidate(adminCategoriesProvider);
                ref.invalidate(adminSalesProvider);
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminOverviewProductsProvider);
            ref.invalidate(adminCategoriesProvider);
            ref.invalidate(adminSalesProvider);
            try {
              await Future.wait([
                ref.read(adminOverviewProductsProvider.future),
                ref.read(adminCategoriesProvider.future),
              ]);
            } catch (_) {
              // The inline error and retry remain available below.
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cùng vận hành cửa hàng',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Theo dõi hàng hóa, xử lý đơn hàng và hỗ trợ khách hàng trong một không gian.',
                      style: TextStyle(color: Colors.white, height: 1.6),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.tonalIcon(
                      onPressed: () => context.go('/admin/orders'),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Xử lý đơn hàng'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const AdminSalesPanel(),
              const SizedBox(height: 20),
              if (products.isLoading || categories.isLoading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(),
                ),
              if (products.hasError || categories.hasError) ...[
                const ShopNotice(
                  'Chưa tải đủ dữ liệu tổng quan. Kiểm tra kết nối rồi thử lại.',
                  error: true,
                ),
                TextButton(
                  onPressed: () {
                    ref.invalidate(adminOverviewProductsProvider);
                    ref.invalidate(adminCategoriesProvider);
                  },
                  child: const Text('Tải lại dữ liệu'),
                ),
              ],
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _SummaryCard(
                        width: width,
                        label: 'Sản phẩm',
                        value: items?.length,
                        icon: Icons.inventory_2_outlined,
                      ),
                      _SummaryCard(
                        width: width,
                        label: 'Đang hiển thị',
                        value: items?.where((p) => p.isVisible).length,
                        icon: Icons.visibility_outlined,
                      ),
                      _SummaryCard(
                        width: width,
                        label: 'Danh mục',
                        value: categories.asData?.value.length,
                        icon: Icons.category_outlined,
                      ),
                      _SummaryCard(
                        width: width,
                        label: 'Hết hàng',
                        value: items?.where((p) => p.totalStock == 0).length,
                        icon: Icons.inventory_outlined,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                'Công việc quản lý',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              AdminMenuCard(
                title: 'Sản phẩm & tồn kho',
                subtitle: 'Cập nhật thông tin, ảnh, size, màu và số lượng',
                icon: Icons.inventory_2_outlined,
                onTap: () => context.go('/admin/products'),
              ),
              const SizedBox(height: 10),
              AdminMenuCard(
                title: 'Đơn hàng',
                subtitle: 'Xác nhận đơn, cập nhật giao hàng và hoàn tất',
                icon: Icons.receipt_long_outlined,
                onTap: () => context.go('/admin/orders'),
              ),
              const SizedBox(height: 10),
              AdminMenuCard(
                title: 'Duyệt đánh giá',
                subtitle: 'Kiểm tra nội dung trước khi công khai',
                icon: Icons.rate_review_outlined,
                onTap: () => context.go('/admin/reviews'),
              ),
              const SizedBox(height: 10),
              AdminMenuCard(
                title: 'Người dùng',
                subtitle: 'Tra cứu khách hàng và quản lý trạng thái truy cập',
                icon: Icons.people_outline,
                onTap: () => context.go('/admin/users'),
              ),
              const SizedBox(height: 24),
              Text(
                'Biến thể cần kiểm tra tồn kho',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Các biến thể còn từ 0 đến 5 sản phẩm, thuộc sản phẩm đang hiển thị.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              if (items != null && lowStock.isEmpty)
                const ShopNotice('Chưa có biến thể sắp hết hàng.'),
              for (final entry in lowStock.take(5))
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.inventory_2_outlined,
                      color: AppColors.accent,
                    ),
                    title: Text(entry.product.name),
                    subtitle: Text(
                      '${entry.variant.size} · ${entry.variant.color}',
                    ),
                    trailing: Text(
                      'Còn ${entry.variant.stock}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () => context.push(
                      '/admin/products/${entry.product.id}/edit',
                    ),
                  ),
                ),
              if (lowStock.length > 5)
                TextButton(
                  onPressed: () => context.go('/admin/products'),
                  child: const Text('Xem toàn bộ sản phẩm & tồn kho'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
  });
  final double width;
  final String label;
  final int? value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: width,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.outline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(height: 10),
        Text(
          value?.toString() ?? '—',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(label, style: const TextStyle(color: AppColors.muted)),
      ],
    ),
  );
}
