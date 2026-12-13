import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters/money.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/store_scaffold.dart';
import '../../cart/presentation/widgets/cart_button.dart';
import 'widgets/catalog_widgets.dart';
import '../../sales/presentation/best_sellers_section.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => StoreScaffold(
    title: 'SMART FASHION',
    trailing: const CartButton(),
    selectedIndex: 0,
    child: CatalogBody(
      builder: (catalog) {
        final arrivals = catalog.products.where((p) => p.isNew).toList()
          ..sort((a, b) {
            final recent = b.newArrivalUntil!.compareTo(a.newArrivalUntil!);
            return recent == 0 ? a.code.compareTo(b.code) : recent;
          });
        final featured = catalog.products
            .where(
              (p) => const {'SF01', 'SF02', 'SF05', 'SF07'}.contains(p.code),
            )
            .toList();
        final casual = catalog.products
            .where((p) => const {'SF01', 'SF02'}.contains(p.code))
            .toList();
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              InkWell(
                onTap: () => context.go('/explore'),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.search_rounded, color: AppColors.muted),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tìm món đồ hợp phong cách của bạn',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    Image.asset(
                      'assets/images/catalog/campaign.png',
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      semanticLabel: 'Bộ sưu tập casual với tông màu tự nhiên',
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.black.withValues(alpha: .55),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 16,
                      bottom: 16,
                      right: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BỘ SƯU TẬP HẰNG NGÀY',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              letterSpacing: 1,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Đơn giản.\nĐúng chất bạn.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => context.go('/explore'),
                      child: const Text(
                        'Khám phá bộ sưu tập',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/ai'),
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text('Phối đồ AI'),
                    ),
                  ),
                ],
              ),
              CategoryStrip(
                categories: catalog.categories,
                selectedId: null,
                includeAll: false,
                onSelected: (id) =>
                    context.go('/explore?category=${Uri.encodeComponent(id!)}'),
              ),
              if (arrivals.isNotEmpty) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mới về',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.primary,
                      size: 21,
                    ),
                  ],
                ),
                const Text(
                  'Lựa chọn mới cho tủ đồ · Quần áo và phụ kiện vừa lên kệ.',
                  style: TextStyle(color: AppColors.muted),
                ),
                ProductGrid(products: arrivals.take(6).toList()),
              ],
              BestSellersSection(catalog: catalog),
              if (casual.length == 2)
                Material(
                  color: AppColors.sage,
                  borderRadius: BorderRadius.circular(8),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.go('/explore?collection=weekend'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Text(
                            'Bộ casual cuối tuần',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(color: AppColors.primary),
                          ),
                          const Text('Cotton thoáng + denim dễ phối.'),
                          Text(
                            '${formatVnd(casual.fold<int>(0, (sum, p) => sum + p.priceVnd))} cho 2 món',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Lựa chọn hôm nay',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/explore'),
                    child: const Text('Xem tất cả'),
                  ),
                ],
              ),
              if (catalog.products.isEmpty)
                const CatalogMessage(
                  title: 'Chưa có sản phẩm',
                  message: 'Những lựa chọn mới sẽ sớm có mặt tại đây.',
                )
              else
                ProductGrid(
                  products: featured.isEmpty
                      ? catalog.products.take(4).toList()
                      : featured,
                ),
            ],
          ),
        );
      },
    ),
  );
}
