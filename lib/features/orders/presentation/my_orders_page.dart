import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters/money.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/shop_page_scaffold.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/checkout.dart';
import '../domain/orders.dart';
import 'admin_orders_gate.dart';
import 'orders_providers.dart';
import 'widgets/order_widgets.dart';

class MyOrdersPage extends ConsumerWidget {
  const MyOrdersPage({
    this.admin = false,
    this.initialFilter = 'all',
    super.key,
  });
  final String initialFilter;
  final bool admin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (admin) {
      return AdminOrdersGate(
        builder: (userId) =>
            _OrdersList(userId, admin: true, key: ValueKey(userId)),
      );
    }
    final userId = ref.watch(authenticatedUserIdProvider);
    return userId == null
        ? const SizedBox.shrink()
        : _OrdersList(
            userId,
            initialFilter: initialFilter,
            key: ValueKey((userId, initialFilter)),
          );
  }
}

class _OrdersList extends ConsumerStatefulWidget {
  const _OrdersList(
    this.userId, {
    this.admin = false,
    this.initialFilter = 'all',
    super.key,
  });
  final String initialFilter;
  final String userId;
  final bool admin;

  @override
  ConsumerState<_OrdersList> createState() => _OrdersListState();
}

class _OrdersListState extends ConsumerState<_OrdersList> {
  late String _filter;
  @override
  void initState() {
    super.initState();
    _filter =
        const {
          'all',
          'processing',
          'shipping',
          'completed',
          'cancelled',
        }.contains(widget.initialFilter)
        ? widget.initialFilter
        : 'all';
  }

  OrdersResult? _firstPage, _extended;
  int _revision = 0;
  bool _loadingMore = false;
  String? _error;

  void _resetPages() {
    _revision++;
    _extended = null;
    _loadingMore = false;
    _error = null;
  }

  Future<void> _more(OrdersResult page) async {
    final revision = _revision;
    final filter = _filter;
    setState(() {
      _loadingMore = true;
      _error = null;
    });
    try {
      final next = await ref
          .read(ordersRepositoryProvider)
          .list(widget.userId, filter, page.nextCursor, admin: widget.admin);
      if (mounted &&
          revision == _revision &&
          ref.read(authenticatedUserIdProvider) == widget.userId) {
        setState(() {
          _extended = OrdersResult.append(page, next);
        });
      }
    } catch (_) {
      if (mounted && revision == _revision) {
        setState(() {
          _error = 'Không tải được trang tiếp theo. Vui lòng thử lại.';
        });
      }
    } finally {
      if (mounted && revision == _revision) {
        setState(() {
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _open(OrderSummary order) async {
    await context.push(
      '${widget.admin ? '/admin' : '/account'}/orders/${Uri.encodeComponent(order.id)}',
    );
    if (mounted) ref.invalidate(ordersListProvider);
  }

  @override
  Widget build(BuildContext context) {
    final provider = ordersListProvider((
      userId: widget.userId,
      filter: _filter,
      admin: widget.admin,
    ));
    final result = ref.watch(provider);
    final page = result.asData?.value;
    if (page != null && !identical(page, _firstPage)) {
      _firstPage = page;
      _resetPages();
    }
    final current = page == null ? null : (_extended ?? page);
    final filters = {
      'all': 'Tất cả',
      if (widget.admin) ...{
        'pending': 'Chờ duyệt',
        'confirmed': 'Đã xác nhận',
        'shipping': 'Đang giao',
      } else ...{
        'processing': 'Đang xử lý',
        'shipping': 'Đang giao',
      },
      'completed': 'Đã giao',
      'cancelled': 'Đã hủy',
    };
    return ShopPageScaffold(
      title: widget.admin ? 'Quản lý đơn hàng' : 'Đơn hàng của tôi',
      showBack: !widget.admin,
      onBack: () => context.canPop()
          ? context.pop()
          : context.go(widget.admin ? '/admin' : '/account'),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(_resetPages);
          try {
            ref.invalidate(provider);
            await ref.read(provider.future);
          } catch (_) {
            /* Rendered below. */
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            SingleChildScrollView(
              key: const ValueKey('order-status-strip'),
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: AppSpacing.xs,
                children: [
                  for (final entry in filters.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: _filter == entry.key,
                      onSelected: (_) => setState(() {
                        _filter = entry.key;
                        _resetPages();
                      }),
                    ),
                ],
              ),
            ),
            if (result.isLoading) const LinearProgressIndicator(),
            if (result.hasError) ...[
              ShopNotice(orderLoadMessage(result.error), error: true),
              OutlinedButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Thử lại'),
              ),
            ],
            if (current?.orders.isEmpty == true)
              const ShopNotice('Chưa có đơn hàng trong mục này.'),
            for (final order in current?.orders ?? const <OrderSummary>[])
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _open(order),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.storefront_outlined,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '#${order.number}',
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ),
                              Flexible(child: OrderStatusBadge(order.status)),
                            ],
                          ),
                          const Divider(height: 24),
                          if (order.products.isEmpty)
                            Text(order.names.join(' + ')),
                          for (final line in order.products.take(2))
                            OrderProductRow(line),
                          if (order.products.length > 2)
                            Text(
                              '+${order.products.length - 2} sản phẩm khác',
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          const SizedBox(height: 8),
                          Text(
                            orderMessage(order.status),
                            style: TextStyle(
                              color: orderColor(order.status),
                              fontSize: 12,
                            ),
                          ),
                          const Divider(height: 24),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: 6,
                            children: [
                              Text(
                                '${order.products.isEmpty ? order.lineCount : order.products.fold<int>(0, (n, p) => n + p.quantity)} sản phẩm',
                                style: const TextStyle(color: AppColors.muted),
                              ),
                              Text(
                                'Thành tiền: ${formatVnd(order.total)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          if (!widget.admin &&
                              order.status == OrderStatus.completed) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.end,
                              children: [
                                OutlinedButton(
                                  onPressed: () => _open(order),
                                  child: Text(
                                    order.products.any(
                                          (p) => p.reviewStatus == null,
                                        )
                                        ? 'Đánh giá'
                                        : 'Xem đánh giá',
                                  ),
                                ),
                                BuyAgainButton(orderId: order.id),
                              ],
                            ),
                          ] else ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => _open(order),
                                child: const Text('Xem chi tiết'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_error case final error?) ShopNotice(error, error: true),
            if (current?.nextCursor != null)
              OutlinedButton(
                onPressed: _loadingMore ? null : () => _more(current!),
                child: const Text('Tải thêm'),
              ),
          ],
        ),
      ),
    );
  }
}

String orderLoadMessage(Object? error) => switch (error) {
  OrdersFailure(code: 'SF_ORDER_NOT_FOUND') => 'Không tìm thấy đơn hàng.',
  OrdersFailure(code: 'SF_FORBIDDEN') => 'Bạn không có quyền xem mục này.',
  OrdersFailure() => error.message,
  _ => 'Không tải được đơn hàng. Vui lòng kiểm tra kết nối rồi thử lại.',
};
