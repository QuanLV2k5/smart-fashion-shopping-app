import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters/money.dart';
import '../../../core/theme/app_tokens.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/presentation/widgets/catalog_widgets.dart';
import 'sales_providers.dart';

class BestSellersSection extends ConsumerWidget {
  const BestSellersSection({required this.catalog, super.key});
  final CatalogSnapshot catalog;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bestSellersProvider);
    final products = {for (final p in catalog.products) p.id: p};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Top 10 bán chạy', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        const Text(
          'Xếp hạng toàn thời gian theo số lượng từ đơn hàng đã đã giao.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        state.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Row(
            children: [
              const Expanded(child: Text('Chưa tải được sản phẩm bán chạy.')),
              TextButton(
                onPressed: () => ref.invalidate(bestSellersProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
          data: (ranking) {
            final entries = ranking
                .where((r) => products.containsKey(r.productId))
                .take(10)
                .toList();
            if (entries.isEmpty) {
              return const CatalogMessage(
                title: 'Sản phẩm bán chạy đang được cập nhật',
                message: 'Xếp hạng sẽ xuất hiện khi có đơn hàng đã giao.',
              );
            }
            return SizedBox(
              height: 200 + MediaQuery.textScalerOf(context).scale(100),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final entry = entries[i];
                  final product = products[entry.productId]!;
                  return SizedBox(
                    width: 168,
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.push('/products/${product.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Stack(
                              children: [
                                AspectRatio(
                                  aspectRatio: 1,
                                  child: ProductPhoto(product: product),
                                ),
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '#${i + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    formatVnd(product.priceVnd),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    'Đã bán ${entry.units}',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}
