import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters/money.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/sales.dart';
import 'sales_providers.dart';

class AdminSalesPanel extends ConsumerStatefulWidget {
  const AdminSalesPanel({super.key});
  @override
  ConsumerState<AdminSalesPanel> createState() => _AdminSalesPanelState();
}

class _AdminSalesPanelState extends ConsumerState<AdminSalesPanel> {
  int days = 7;
  bool units = false;
  int? selected;
  @override
  Widget build(BuildContext context) {
    final report = ref.watch(adminSalesProvider(days));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Thống kê bán hàng',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Làm mới thống kê',
              onPressed: () => ref.invalidate(adminSalesProvider),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final d in [7, 30])
              ChoiceChip(
                label: Text('$d ngày'),
                selected: days == d,
                onSelected: (_) => setState(() {
                  days = d;
                  selected = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        report.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: LinearProgressIndicator(),
          ),
          error: (_, _) => Column(
            children: [
              const Text('Chưa tải được thống kê bán hàng.'),
              TextButton(
                onPressed: () => ref.invalidate(adminSalesProvider(days)),
                child: const Text('Thử lại'),
              ),
            ],
          ),
          data: (data) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Doanh thu tiền hàng',
                  style: TextStyle(color: AppColors.muted),
                ),
                Text(
                  formatVnd(data.revenue),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${data.orders} đơn đã giao · ${data.units} sản phẩm đã bán',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tính theo ngày đã giao (giờ Việt Nam), không gồm phí vận chuyển.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Doanh thu'),
                      selected: !units,
                      onSelected: (_) => setState(() {
                        units = false;
                        selected = null;
                      }),
                    ),
                    ChoiceChip(
                      label: const Text('Số lượng bán'),
                      selected: units,
                      onSelected: (_) => setState(() {
                        units = true;
                        selected = null;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SalesBarChart(
                  daily: data.daily,
                  units: units,
                  selected: selected,
                  onSelected: (i) => setState(() => selected = i),
                ),
                const SizedBox(height: 12),
                if (selected != null && selected! < data.daily.length) ...[
                  Text(
                    '${_date(data.daily[selected!].date)}: ${formatVnd(data.daily[selected!].revenue)} · ${data.daily[selected!].units} sản phẩm · ${data.daily[selected!].orders} đơn',
                  ),
                ] else
                  const Text(
                    'Chạm cột để xem số liệu từng ngày.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                if (data.orders == 0)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      'Chưa có đơn đã giao trong khoảng thời gian này.',
                    ),
                  ),
                const SizedBox(height: 20),
                Text(
                  'Sản phẩm bán chạy trong $days ngày',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (data.products.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Chưa có số liệu sản phẩm đã bán.'),
                  ),
                for (var i = 0; i < data.products.length; i++)
                  Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 16,
                          child: Text('${i + 1}'),
                        ),
                        title: Text(data.products[i].name),
                        subtitle: Text(
                          '${data.products[i].units} sản phẩm · ${formatVnd(data.products[i].revenue)}',
                        ),
                      ),
                      LinearProgressIndicator(
                        value: data.products.first.units == 0
                            ? 0
                            : data.products[i].units /
                                  data.products.first.units,
                        color: AppColors.primary,
                        backgroundColor: AppColors.sage,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SalesBarChart extends StatelessWidget {
  const SalesBarChart({
    required this.daily,
    required this.units,
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final List<SalesDay> daily;
  final bool units;
  final int? selected;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) {
    final values = daily.map((d) => units ? d.units : d.revenue).toList();
    final peak = values.fold<int>(0, math.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cao nhất: ${units ? '$peak sản phẩm' : formatVnd(peak)}',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: math.max(constraints.maxWidth, daily.length * 32.0),
              height: 180 + MediaQuery.textScalerOf(context).scale(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < daily.length; i++)
                    Expanded(
                      child: Semantics(
                        label:
                            '${_date(daily[i].date)}: ${units ? '${values[i]} sản phẩm' : formatVnd(values[i])}',
                        button: true,
                        child: InkWell(
                          onTap: () => onSelected(i),
                          child: Column(
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    width: 16,
                                    height: peak == 0
                                        ? 2
                                        : math.max(2, 160 * values[i] / peak),
                                    decoration: BoxDecoration(
                                      color: selected == i
                                          ? AppColors.accent
                                          : values[i] == 0
                                          ? AppColors.outline
                                          : AppColors.primary,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${daily[i].date.day}',
                                style: const TextStyle(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (daily.isNotEmpty)
          Text(
            '${_date(daily.first.date)} – ${_date(daily.last.date)}',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
      ],
    );
  }
}

String _date(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
