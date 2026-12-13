import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/formatters/money.dart';
import '../../../../core/services/supabase_provider.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../cart/presentation/cart_providers.dart';
import '../../../catalog/data/supabase_catalog_repository.dart';
import '../../../catalog/domain/catalog.dart';
import '../../../catalog/presentation/widgets/catalog_widgets.dart';
import '../../domain/checkout.dart';
import '../../domain/orders.dart';
import '../orders_providers.dart';

Color orderColor(OrderStatus status) => switch (status) {
  OrderStatus.pending => const Color(0xFF9C6514),
  OrderStatus.confirmed => const Color(0xFF3463A0),
  OrderStatus.shipping => const Color(0xFF167B8A),
  OrderStatus.completed => AppColors.primary,
  OrderStatus.cancelled => AppColors.error,
};
IconData orderIcon(OrderStatus status) => switch (status) {
  OrderStatus.pending => Icons.schedule_rounded,
  OrderStatus.confirmed => Icons.inventory_2_outlined,
  OrderStatus.shipping => Icons.local_shipping_outlined,
  OrderStatus.completed => Icons.task_alt_rounded,
  OrderStatus.cancelled => Icons.cancel_outlined,
};
String orderMessage(OrderStatus status) => switch (status) {
  OrderStatus.pending => 'Shop đang tiếp nhận đơn hàng của bạn',
  OrderStatus.confirmed => 'Shop đang chuẩn bị hàng để bàn giao',
  OrderStatus.shipping => 'Đơn hàng đang trên đường đến bạn',
  OrderStatus.completed => 'Giao hàng thành công · Cảm ơn bạn đã mua sắm',
  OrderStatus.cancelled => 'Đơn đã hủy; bạn có thể tiếp tục khám phá cửa hàng',
};

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge(this.status, {super.key});
  final OrderStatus status;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: orderColor(status).withValues(alpha: .09),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(orderIcon(status), size: 16, color: orderColor(status)),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            status.label,
            style: TextStyle(
              color: orderColor(status),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class OrderStatusHeader extends StatelessWidget {
  const OrderStatusHeader(this.status, {super.key});
  final OrderStatus status;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: orderColor(status).withValues(alpha: .08),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(orderIcon(status), color: orderColor(status), size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                status.label,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: orderColor(status)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(orderMessage(status)),
        if (status != OrderStatus.cancelled) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(right: 5),
                    height: 5,
                    decoration: BoxDecoration(
                      color: i <= status.index
                          ? orderColor(status)
                          : AppColors.outline,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}

class OrderProductPhoto extends ConsumerWidget {
  const OrderProductPhoto(this.line, {super.key});
  final OrderLine line;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urls = <String>[];
    for (final path in line.imagePaths) {
      try {
        final uri = Uri.tryParse(path);
        if (uri?.scheme == 'https' && uri!.host.isNotEmpty) {
          urls.add(path);
        } else if (uri != null && !uri.hasScheme) {
          final backend = ref.watch(supabaseClientProvider);
          if (backend != null) urls.add(catalogImageUrl(backend, path));
        }
      } on FormatException {
        /* Snapshot text remains usable without an image. */
      }
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: ProductPhoto(
        product: CatalogProduct(
          id: line.productId ?? '',
          code: line.productCode,
          categoryId: '',
          name: line.name,
          description: '',
          material: '',
          priceVnd: line.quantity > 0 ? line.total ~/ line.quantity : 0,
          imageUrls: urls,
          variants: const [],
        ),
      ),
    );
  }
}

class OrderProductRow extends StatelessWidget {
  const OrderProductRow(this.line, {super.key});
  final OrderLine line;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 68, height: 78, child: OrderProductPhoto(line)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '${line.color} · ${line.size}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Text(
                'x${line.quantity} · ${formatVnd(line.total)}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class BuyAgainButton extends ConsumerStatefulWidget {
  const BuyAgainButton({required this.orderId, super.key});
  final String orderId;
  @override
  ConsumerState<BuyAgainButton> createState() => _BuyAgainButtonState();
}

class _BuyAgainButtonState extends ConsumerState<BuyAgainButton> {
  bool busy = false;
  String? request;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: busy ? null : buy,
    icon: const Icon(Icons.shopping_bag_outlined, size: 18),
    label: Text(busy ? 'Đang thêm…' : 'Mua lại'),
  );
  Future<void> buy() async {
    final user = ref.read(authenticatedUserIdProvider);
    if (user == null) return;
    setState(() => busy = true);
    request ??= const Uuid().v4();
    try {
      await ref
          .read(ordersRepositoryProvider)
          .reorder(user, widget.orderId, request!);
      if (!mounted || ref.read(authenticatedUserIdProvider) != user) return;
      ref.invalidate(cartProvider(user));
      request = null;
      context.push('/cart');
    } catch (error) {
      if (!mounted || ref.read(authenticatedUserIdProvider) != user) return;
      final message =
          error is OrdersFailure &&
              const {
                'SF_PRODUCT_UNAVAILABLE',
                'SF_STOCK_CHANGED',
                'SF_CART_STOCK',
                'SF_INSUFFICIENT_STOCK',
              }.contains(error.code)
          ? 'Một số món đã hết hàng hoặc ngừng bán. Chưa thêm món nào vào giỏ.'
          : 'Chưa mua lại được. Hãy thử lại hoặc kiểm tra sản phẩm trong cửa hàng.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class DeliveredProductActions extends StatelessWidget {
  const DeliveredProductActions(this.line, {required this.onReview, super.key});
  final OrderLine line;
  final VoidCallback onReview;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (line.reviewStatus != null)
          Text(switch (line.reviewStatus) {
            'pending' => 'Đánh giá của bạn đang chờ admin duyệt',
            'rejected' => 'Đánh giá chưa được duyệt · Xem để biết chi tiết',
            _ => 'Đánh giá đã được công khai',
          }, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: line.productId == null ? null : onReview,
          icon: Icon(
            line.reviewStatus == null
                ? Icons.star_border_rounded
                : Icons.rate_review_outlined,
            size: 18,
          ),
          label: Text(
            line.reviewStatus == null ? 'Đánh giá sản phẩm' : 'Xem đánh giá',
          ),
        ),
      ],
    ),
  );
}
