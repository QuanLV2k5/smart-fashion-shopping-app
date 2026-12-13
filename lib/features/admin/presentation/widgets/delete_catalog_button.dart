import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/auth_providers.dart';
import '../../../catalog/presentation/catalog_providers.dart';
import '../../domain/admin_models.dart';
import '../admin_providers.dart';
import '../../../sales/presentation/sales_providers.dart';

class DeleteCatalogButton extends ConsumerStatefulWidget {
  const DeleteCatalogButton({
    required this.id,
    required this.name,
    this.category = false,
    super.key,
  });
  final String id, name;
  final bool category;
  @override
  ConsumerState<DeleteCatalogButton> createState() =>
      _DeleteCatalogButtonState();
}

class _DeleteCatalogButtonState extends ConsumerState<DeleteCatalogButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: widget.category ? 'Xóa danh mục' : 'Xóa sản phẩm',
    onPressed: busy ? null : remove,
    icon: busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.delete_outline_rounded, size: 21),
  );

  Future<void> remove() async {
    final user = ref.read(authenticatedUserIdProvider);
    final repository = ref.read(adminRepositoryProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.category ? 'Xóa danh mục?' : 'Xóa sản phẩm?'),
        content: Text(
          widget.category
              ? 'Xóa “${widget.name}” khỏi danh sách. Danh mục chỉ xóa được khi không còn sản phẩm đang sử dụng.'
              : 'Xóa “${widget.name}” khỏi cửa hàng và danh sách quản lý. Lịch sử đơn đã mua vẫn được giữ nguyên.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        user == null ||
        ref.read(authenticatedUserIdProvider) != user) {
      return;
    }
    setState(() => busy = true);
    String message;
    try {
      if (widget.category) {
        await repository.deleteCategory(widget.id);
      } else {
        await repository.deleteProduct(widget.id);
      }
      message = widget.category ? 'Đã xóa danh mục.' : 'Đã xóa sản phẩm.';
    } catch (error) {
      message = error is AdminFailure
          ? error.message
          : 'Chưa xóa được. Hãy tải lại danh sách.';
    }
    if (!mounted || ref.read(authenticatedUserIdProvider) != user) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    ref.invalidate(adminCategoriesProvider);
    ref.invalidate(adminProductsProvider);
    ref.invalidate(adminOverviewProductsProvider);
    ref.invalidate(catalogProvider);
    ref.invalidate(bestSellersProvider);
  }
}
