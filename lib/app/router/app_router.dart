import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/catalog/presentation/home_page.dart';
import '../../features/catalog/presentation/explore_page.dart';
import '../../features/catalog/presentation/product_page.dart';
import '../../features/cart/presentation/cart_page.dart';
import '../../features/auth/presentation/account_page.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/confirm_email_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import 'auth_redirect.dart';
import '../../features/admin/presentation/admin_workspace.dart';
import '../../features/personalization/presentation/personalization_providers.dart';
import '../../features/ai/presentation/ai_page.dart';
import '../../features/ai/presentation/photo_outfit_page.dart';
import '../../features/addresses/presentation/addresses_page.dart';
import '../../features/addresses/presentation/address_form_page.dart';
import '../../features/admin/domain/admin_models.dart';
import '../../features/admin/presentation/admin_dashboard_page.dart';
import '../../features/admin/presentation/categories/admin_categories_page.dart';
import '../../features/admin/presentation/categories/admin_category_form_page.dart';
import '../../features/admin/presentation/products/admin_products_page.dart';
import '../../features/admin/presentation/products/admin_product_form_page.dart';
import '../../features/personalization/presentation/favorites_page.dart';
import '../../features/personalization/presentation/reviews_page.dart';
import '../../features/personalization/presentation/admin_users_page.dart';
import '../../features/personalization/presentation/admin_reviews_page.dart';
import '../../features/orders/presentation/checkout_page.dart';
import '../../features/orders/presentation/my_orders_page.dart';
import '../../features/orders/presentation/order_detail_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  // Phiên thay đổi thì chạy lại redirect, không tạo router mới/mất lịch sử.
  ref.listen(authenticatedUserIdProvider, (_, _) => refresh.value++);
  ref.listen(accountAccessProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final user = ref.read(authenticatedUserIdProvider);
      final path = state.matchedLocation;
      final protected =
          path == '/ai' ||
          path.startsWith('/ai/') ||
          path == '/account' ||
          path.startsWith('/account/') ||
          path == '/logout' ||
          path == '/favorites' ||
          path == '/admin/users' ||
          path.startsWith('/admin/users/') ||
          RegExp(r'^/products/[^/]+/review$').hasMatch(path) ||
          path == '/checkout' ||
          path == '/admin/orders' ||
          path.startsWith('/admin/orders/') ||
          path == '/addresses' ||
          path.startsWith('/addresses/') ||
          path == '/admin' ||
          path.startsWith('/admin/');
      final authForm = const {
        '/login',
        '/register',
        '/confirm-email',
      }.contains(path);
      if (user == null && protected) {
        final destination =
            path == '/favorites' ||
                path == '/admin/users' ||
                path.startsWith('/admin/users/') ||
                RegExp(r'^/products/[^/]+/review$').hasMatch(path)
            ? path
            : path == '/ai' || path == '/ai/photo' || path == '/checkout'
            ? path
            : path == '/addresses/select' ||
                  (path.startsWith('/addresses/') &&
                      state.uri.queryParameters['from'] == 'cart')
            ? '/addresses/select'
            : path.startsWith('/addresses')
            ? '/addresses'
            : path == '/account/profile'
            ? '/account/profile'
            : path == '/account/orders' || path.startsWith('/account/orders/')
            ? '/account/orders'
            : path == '/admin/orders' || path.startsWith('/admin/orders/')
            ? '/admin/orders'
            : path == '/admin' || path.startsWith('/admin/')
            ? path
            : '/account';
        return '/login?next=${Uri.encodeComponent(destination)}';
      }
      if (user == null && path == '/workspace') return '/login';
      if (user != null && path != '/logout') {
        final access = ref.read(accountAccessProvider);
        // A same-user background refresh must not unmount an unsaved editor.
        final current = access.value;
        final verified =
            access.hasValue && !access.hasError && current?.userId == user;
        final next = path == '/workspace' || authForm
            ? authDestination(state.uri.queryParameters['next'])
            : state.uri.toString();
        final publicCatalog =
            next == '/' ||
            next.startsWith('/explore') ||
            RegExp(r'^/products/[^/]+(?:/reviews)?$')
                .hasMatch(Uri.parse(next).path);
        if (!verified) {
          // Preserve the customer's cached public catalog on network errors.
          if (access.hasError && publicCatalog) {
            return path == '/workspace' ? next : null;
          }
          return path == '/workspace'
              ? null
              : '/workspace?next=${Uri.encodeComponent(next)}';
        }
        if (current!.blocked) return path == '/workspace' ? '/account' : null;
        final adminRoute = path == '/admin' || path.startsWith('/admin/');
        if (current.admin) {
          if (adminRoute) return null;
          // Restore an authorized editor/detail deep link after the role check.
          if ((path == '/workspace' || authForm) &&
              (next == '/admin' || next.startsWith('/admin/'))) {
            return next;
          }
          return '/admin';
        }
        if (adminRoute) return '/account';
        if (path == '/workspace' || authForm) {
          return next == '/admin' || next.startsWith('/admin/')
              ? '/account'
              : next;
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/workspace',
        builder: (context, state) => const WorkspaceEntryPage(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AdminWorkspace(path: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/admin/reviews',
            builder: (context, state) => const AdminReviewsPage(),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (context, state) => const AdminUsersPage(),
          ),
          GoRoute(
            path: '/admin/users/:id',
            builder: (context, state) =>
                AdminUserPage(targetId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/admin/orders',
            builder: (context, state) => const MyOrdersPage(admin: true),
          ),
          GoRoute(
            path: '/admin/orders/:orderId',
            builder: (context, state) => OrderDetailPage(
              orderId: state.pathParameters['orderId']!,
              admin: true,
            ),
          ),
          GoRoute(
            path: '/admin',
            builder: (context, state) => const AdminDashboardPage(),
          ),
          GoRoute(
            path: '/admin/categories',
            builder: (context, state) => const AdminCategoriesPage(),
          ),
          GoRoute(
            path: '/admin/categories/new',
            builder: (context, state) => const AdminCategoryFormPage(),
          ),
          GoRoute(
            path: '/admin/categories/:id/edit',
            builder: (context, state) => AdminCategoryFormPage(
              categoryId: state.pathParameters['id'],
              initialCategory: state.extra is AdminCategory
                  ? state.extra! as AdminCategory
                  : null,
            ),
          ),
          GoRoute(
            path: '/admin/products',
            builder: (context, state) => const AdminProductsPage(),
          ),
          GoRoute(
            path: '/admin/products/new',
            builder: (context, state) => const AdminProductFormPage(),
          ),
          GoRoute(
            path: '/admin/products/:id/edit',
            builder: (context, state) => AdminProductFormPage(
              productId: state.pathParameters['id'],
              initialProduct: state.extra is AdminProduct
                  ? state.extra! as AdminProduct
                  : null,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesPage(),
      ),
      GoRoute(
        path: '/products/:id/reviews',
        builder: (context, state) =>
            ReviewsPage(productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/products/:id/review',
        builder: (context, state) =>
            ReviewFormPage(productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const CheckoutPage(),
      ),
      GoRoute(
        path: '/account/orders',
        builder: (context, state) => MyOrdersPage(
          initialFilter: state.uri.queryParameters['status'] ?? 'all',
        ),
      ),
      GoRoute(
        path: '/account/orders/:orderId',
        builder: (context, state) =>
            OrderDetailPage(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(path: '/ai', builder: (context, state) => const AiPage()),
      GoRoute(
        path: '/ai/photo',
        builder: (context, state) => const PhotoOutfitPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginPage(
          destination: authDestination(state.uri.queryParameters['next']),
          initialEmail: state.extra is String ? state.extra! as String : '',
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterPage(
          destination: authDestination(state.uri.queryParameters['next']),
          initialEmail: state.extra is String ? state.extra! as String : '',
        ),
      ),
      GoRoute(
        path: '/confirm-email',
        builder: (context, state) => ConfirmEmailPage(
          details: state.extra is ConfirmationDetails
              ? state.extra! as ConfirmationDetails
              : null,
        ),
      ),
      GoRoute(
        path: '/account',
        builder: (context, state) => const AccountPage(),
      ),
      GoRoute(
        path: '/account/profile',
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(path: '/logout', builder: (context, state) => const LogoutPage()),
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: '/explore',
        builder: (context, state) => ExplorePage(
          key: ValueKey(state.uri.toString()),
          categoryId: state.uri.queryParameters['category'],
          weekendCollection:
              state.uri.queryParameters['collection'] == 'weekend',
        ),
      ),
      GoRoute(
        path: '/products/:id',
        builder: (context, state) => ProductPage(
          key: ValueKey(state.uri.toString()),
          productId: state.pathParameters['id']!,
          initialVariantId: state.uri.queryParameters['variant'],
        ),
      ),
      GoRoute(path: '/cart', builder: (context, state) => const CartPage()),
      GoRoute(
        path: '/addresses',
        builder: (context, state) => const AddressesPage(),
      ),
      GoRoute(
        path: '/addresses/select',
        builder: (context, state) => const AddressesPage(selecting: true),
      ),
      GoRoute(
        path: '/addresses/new',
        builder: (context, state) => AddressFormPage(
          returnToSelection: state.uri.queryParameters['from'] == 'cart',
        ),
      ),
      GoRoute(
        path: '/addresses/:id/edit',
        builder: (context, state) => AddressFormPage(
          addressId: state.pathParameters['id'],
          returnToSelection: state.uri.queryParameters['from'] == 'cart',
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: SafeArea(
        child: Center(
          child: FilledButton(
            onPressed: () => context.go('/'),
            child: const Text('Quay lại Smart Fashion'),
          ),
        ),
      ),
    ),
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
