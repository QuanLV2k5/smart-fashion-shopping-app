class BestSeller {
  const BestSeller({
    required this.productId,
    required this.units,
    this.name = '',
    this.revenue = 0,
  });
  final String productId, name;
  final int units, revenue;
  factory BestSeller.fromJson(Map<String, dynamic> j) => BestSeller(
    productId: j['product_id'] as String,
    units: j['units'] as int,
    name: j['name'] as String? ?? '',
    revenue: j['revenue'] as int? ?? 0,
  );
}

class SalesDay {
  const SalesDay(this.date, this.revenue, this.orders, this.units);
  final DateTime date;
  final int revenue, orders, units;
  factory SalesDay.fromJson(Map<String, dynamic> j) => SalesDay(
    DateTime.parse(j['date'] as String),
    j['revenue_vnd'] as int,
    j['orders'] as int,
    j['units'] as int,
  );
}

class SalesReport {
  const SalesReport({
    required this.revenue,
    required this.orders,
    required this.units,
    required this.daily,
    required this.products,
  });
  final int revenue, orders, units;
  final List<SalesDay> daily;
  final List<BestSeller> products;
  factory SalesReport.fromJson(Map<String, dynamic> j) => SalesReport(
    revenue: j['revenue_vnd'] as int,
    orders: j['completed_orders'] as int,
    units: j['units_sold'] as int,
    daily: (j['daily'] as List)
        .map((d) => SalesDay.fromJson(Map<String, dynamic>.from(d as Map)))
        .toList(),
    products: (j['products'] as List)
        .map((d) => BestSeller.fromJson(Map<String, dynamic>.from(d as Map)))
        .toList(),
  );
}

abstract interface class SalesRepository {
  Future<SalesReport> report(String userId, int days);
  Future<List<BestSeller>> bestSellers();
}
