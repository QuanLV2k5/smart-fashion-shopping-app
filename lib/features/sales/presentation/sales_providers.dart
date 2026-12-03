import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/supabase_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../data/supabase_sales_repository.dart';
import '../domain/sales.dart';

final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => SupabaseSalesRepository(ref.watch(supabaseClientProvider)),
);
final adminSalesProvider = FutureProvider.autoDispose.family<SalesReport, int>((
  ref,
  days,
) {
  final user = ref.watch(authenticatedUserIdProvider);
  if (user == null) throw StateError('Auth required');
  return ref.watch(salesRepositoryProvider).report(user, days);
}, retry: (_, _) => null);
final bestSellersProvider = FutureProvider.autoDispose<List<BestSeller>>((ref) {
  ref.watch(authenticatedUserIdProvider);
  // Pull-to-refresh of the shared catalog also updates the completed-order ranking.
  ref.watch(catalogProvider);
  return ref.watch(salesRepositoryProvider).bestSellers();
}, retry: (_, _) => null);
