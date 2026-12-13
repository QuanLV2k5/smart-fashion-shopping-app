import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/supabase_provider.dart';
import '../../../catalog/data/supabase_catalog_repository.dart';
import '../../../catalog/domain/catalog.dart';
import '../../../catalog/presentation/widgets/catalog_widgets.dart';
import '../../domain/admin_models.dart';

/// Uses the same Storage URL and legacy atlas mapping as the storefront.
class AdminProductPhoto extends ConsumerWidget {
  const AdminProductPhoto({required this.product, super.key});
  final AdminProduct product;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urls = <String>[];
    for (final path in product.imagePaths) {
      if (path.startsWith('assets/')) {
        return Image.asset(path, fit: BoxFit.cover);
      }
      try {
        final uri = Uri.tryParse(path);
        if (uri?.scheme == 'https' && uri!.host.isNotEmpty) {
          urls.add(path);
        } else if (uri != null && !uri.hasScheme) {
          final backend = ref.watch(supabaseClientProvider);
          if (backend != null) urls.add(catalogImageUrl(backend, path));
        }
      } on FormatException {
        // Invalid image entries do not make the whole management list fail.
      }
    }
    return ProductPhoto(
      product: CatalogProduct(
        id: product.id,
        code: product.code,
        categoryId: product.categoryId,
        name: product.name,
        description: product.description,
        material: product.material,
        priceVnd: product.priceVnd,
        imageUrls: urls,
        variants: const [],
      ),
    );
  }
}
