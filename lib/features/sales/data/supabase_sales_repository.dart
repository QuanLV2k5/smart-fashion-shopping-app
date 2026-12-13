import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/sales.dart';

class SupabaseSalesRepository implements SalesRepository {
  const SupabaseSalesRepository(this.client);
  final SupabaseClient? client;
  @override
  Future<SalesReport> report(String userId, int days) async {
    final backend = client;
    final session = backend?.auth.currentSession;
    if (backend == null || session == null || session.user.id != userId) {
      throw StateError('Sales backend/session unavailable');
    }
    final raw = await backend
        .rpc<dynamic>('get_admin_sales', params: {'p_days': days})
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .timeout(const Duration(seconds: 25));
    if (backend.auth.currentUser?.id != userId) {
      throw StateError('Session changed');
    }
    return SalesReport.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<List<BestSeller>> bestSellers() async {
    final backend = client;
    if (backend == null) return const [];
    final raw = await backend
        .rpc<dynamic>('get_best_sellers')
        .timeout(const Duration(seconds: 25));
    return (raw as List)
        .map((j) => BestSeller.fromJson(Map<String, dynamic>.from(j as Map)))
        .toList();
  }
}
