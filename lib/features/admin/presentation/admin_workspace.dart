import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../personalization/presentation/personalization_providers.dart';

/// A single navigation shell for every admin list, detail and editor route.
class AdminWorkspace extends ConsumerWidget {
  const AdminWorkspace({required this.child, required this.path, super.key});
  final Widget child;
  final String path;

  static const destinations = [
    '/admin',
    '/admin/products',
    '/admin/categories',
    '/admin/orders',
    '/admin/users',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(authenticatedUserIdProvider);
    final access = ref.watch(accountAccessProvider);
    // Do not mount private pages while another account's access is being read.
    if (userId == null ||
        access.hasError ||
        access.value?.userId != userId ||
        access.value?.admin != true ||
        access.value?.blocked == true) {
      return const WorkspaceEntryPage();
    }
    final selected = path.startsWith('/admin/reviews')
        ? 4
        : destinations.lastIndexWhere(
            (route) => path == route || path.startsWith('$route/'),
          );
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SMART FASHION',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.3,
                              ),
                        ),
                        const Text(
                          'Không gian quản trị',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đăng xuất quản trị',
                    onPressed: () => context.push('/logout'),
                    icon: const Icon(Icons.logout_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (path == '/admin/users' || path == '/admin/reviews')
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () => context.go('/admin/users'),
                        style: FilledButton.styleFrom(
                          backgroundColor: path == '/admin/users'
                              ? AppColors.primary
                              : AppColors.sage,
                          foregroundColor: path == '/admin/users'
                              ? Colors.white
                              : AppColors.primary,
                        ),
                        child: const Text('Người dùng'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () => context.go('/admin/reviews'),
                        style: FilledButton.styleFrom(
                          backgroundColor: path == '/admin/reviews'
                              ? AppColors.primary
                              : AppColors.sage,
                          foregroundColor: path == '/admin/reviews'
                              ? Colors.white
                              : AppColors.primary,
                        ),
                        child: const Text('Đánh giá'),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.outline)),
        ),
        child: NavigationBar(
          key: const ValueKey('admin-navigation'),
          indicatorColor: AppColors.primary,
          selectedIndex: selected < 0 ? 0 : selected,
          labelTextStyle: WidgetStatePropertyAll(
            Theme.of(context).textTheme.labelSmall,
          ),
          onDestinationSelected: (index) {
            if (path != destinations[index]) context.go(destinations[index]);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Tổng quan',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2_rounded),
              label: 'Sản phẩm',
            ),
            NavigationDestination(
              icon: Icon(Icons.category_outlined),
              selectedIcon: Icon(Icons.category_rounded),
              label: 'Danh mục',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Đơn hàng',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline_rounded),
              selectedIcon: Icon(Icons.people_rounded),
              label: 'Quản lý',
            ),
          ],
        ),
      ),
    );
  }
}

/// The router waits here until the current account's server role is known.
class WorkspaceEntryPage extends ConsumerWidget {
  const WorkspaceEntryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(accountAccessProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 44,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  access.hasError
                      ? 'Chưa xác định được quyền truy cập'
                      : 'Đang mở không gian làm việc…',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 20),
                if (!access.hasError) const CircularProgressIndicator(),
                if (access.hasError) ...[
                  const Text('Kiểm tra kết nối mạng rồi thử lại.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(accountAccessProvider),
                    child: const Text('Kiểm tra lại'),
                  ),
                  TextButton(
                    onPressed: () => context.go('/logout'),
                    child: const Text('Đăng xuất'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
