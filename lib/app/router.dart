import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/app/main_shell.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/auth/presentation/login_screen.dart';
import 'package:unicgp/features/assistant/presentation/bundle_checkout_screen.dart';
import 'package:unicgp/features/assistant/presentation/preferences_screen.dart';
import 'package:unicgp/features/address/presentation/addresses_screen.dart';
import 'package:unicgp/features/bus/presentation/bus_screen.dart';
import 'package:unicgp/features/commerce/presentation/cart_screen.dart';
import 'package:unicgp/features/commerce/presentation/checkout_screen.dart';
import 'package:unicgp/features/commerce/presentation/farmer_product_edit_screen.dart';
import 'package:unicgp/features/commerce/presentation/farmer_workspace_screen.dart';
import 'package:unicgp/features/commerce/presentation/station_workspace_screen.dart';
import 'package:unicgp/features/driver/presentation/driver_tools_screens.dart';
import 'package:unicgp/features/driver/presentation/driver_workspace_screen.dart';
import 'package:unicgp/features/home/presentation/about_screen.dart';
import 'package:unicgp/features/home/presentation/account_screen.dart';
import 'package:unicgp/features/feedback/presentation/feedback_screen.dart';
import 'package:unicgp/features/home/presentation/home_screen.dart';
import 'package:unicgp/features/home/presentation/profile_screen.dart';
import 'package:unicgp/features/mall/presentation/after_sales_screen.dart';
import 'package:unicgp/features/mall/presentation/mall_screen.dart';
import 'package:unicgp/features/mall/presentation/product_detail_screen.dart';
import 'package:unicgp/features/mall/presentation/shopping_orders_screen.dart';
import 'package:unicgp/features/notification/presentation/notifications_screen.dart';
import 'package:unicgp/features/parcel/presentation/parcel_screen.dart';
import 'package:unicgp/features/send/presentation/send_screen.dart';
import 'package:unicgp/features/settings/presentation/settings_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen<AuthState>(authControllerProvider, (_, __) => refresh.value++);
  return GoRouter(
    initialLocation: '/startup',
    refreshListenable: refresh,
    redirect: (context, routeState) {
      final auth = ref.read(authControllerProvider);
      final location = routeState.matchedLocation;
      if (auth.status == AuthStatus.restoring) {
        return location == '/startup' ? null : '/startup';
      }
      if (auth.status == AuthStatus.unauthenticated) {
        if (location == '/startup') return '/home';
        if (location.startsWith('/driver') ||
            location.startsWith('/farmer') ||
            location.startsWith('/station')) {
          return '/home';
        }
        if (_requiresCustomer(location)) {
          return '/login?from=${Uri.encodeComponent(routeState.uri.toString())}';
        }
        return null;
      }
      if (location.startsWith('/driver') &&
          auth.session?.role != AppRole.driver) {
        return _roleHome(auth.session?.role);
      }
      if (location.startsWith('/farmer') &&
          auth.session?.role != AppRole.farmer) {
        return _roleHome(auth.session?.role);
      }
      if (location.startsWith('/station') &&
          auth.session?.role != AppRole.station) {
        return _roleHome(auth.session?.role);
      }
      if (_requiresCustomer(location) &&
          auth.session?.role != AppRole.customer) {
        return _roleHome(auth.session?.role);
      }
      if (location == '/login' && routeState.extra != null) {
        return null;
      }
      if (location == '/startup' || location == '/login') {
        if (auth.session?.role == AppRole.driver) return '/driver';
        if (auth.session?.role == AppRole.farmer) return '/farmer';
        if (auth.session?.role == AppRole.station) return '/station';
        final from = routeState.uri.queryParameters['from'];
        if (from != null &&
            from.startsWith('/') &&
            !from.startsWith('/login')) {
          return from;
        }
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/startup', builder: (_, __) => const StartupScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
      GoRoute(path: '/user', builder: (_, __) => const AccountScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(
        path: '/preferences',
        builder: (_, __) => const PreferencesScreen(),
      ),
      GoRoute(path: '/cart', builder: (_, __) => const CartScreen()),
      GoRoute(path: '/checkout', builder: (_, __) => const CheckoutScreen()),
      GoRoute(
        path: '/bundle-checkout',
        builder: (_, __) => const BundleCheckoutScreen(),
      ),
      GoRoute(path: '/bus', builder: (_, __) => const BusScreen()),
      GoRoute(
          path: '/notifications',
          builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/addresses', builder: (_, __) => const AddressesScreen()),
      GoRoute(path: '/feedback', builder: (_, __) => const FeedbackScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/send', builder: (_, __) => const SendScreen()),
      GoRoute(
          path: '/orders', builder: (_, __) => const ShoppingOrdersScreen()),
      GoRoute(
        path: '/product/:id',
        builder: (_, state) {
          final quantity = state.extra;
          return ProductDetailScreen(
            productId: int.parse(state.pathParameters['id']!),
            initialQuantity: quantity is int ? quantity : 1,
          );
        },
      ),
      GoRoute(
        path: '/parcel/:orderNo',
        builder: (_, state) =>
            CargoTrackingScreen(orderNo: state.pathParameters['orderNo']!),
      ),
      GoRoute(
        path: '/after-sales/:orderNo',
        builder: (_, state) =>
            AfterSalesScreen(orderNo: state.pathParameters['orderNo']!),
      ),
      GoRoute(
        path: '/shopping-order/:orderNo',
        builder: (_, state) => ShoppingOrderDetailScreen(
            orderNo: state.pathParameters['orderNo']!),
      ),
      GoRoute(
        path: '/farmer',
        builder: (_, __) => const FarmerWorkspaceScreen(),
      ),
      GoRoute(
        path: '/farmer/product',
        builder: (_, __) => const FarmerProductEditScreen(),
      ),
      GoRoute(
        path: '/farmer/product/:id',
        builder: (_, state) => FarmerProductEditScreen(
          productId: int.tryParse(state.pathParameters['id'] ?? ''),
          variantId: state.uri.queryParameters['variant'],
        ),
      ),
      GoRoute(
        path: '/station',
        builder: (_, __) => const StationWorkspaceScreen(),
      ),
      GoRoute(
          path: '/driver', builder: (_, __) => const DriverWorkspaceScreen()),
      GoRoute(
          path: '/driver/routes',
          builder: (_, __) => const DriverRoutesScreen()),
      GoRoute(
          path: '/driver/earnings',
          builder: (_, __) => const DriverEarningsScreen()),
      GoRoute(
          path: '/driver/handovers',
          builder: (_, __) => const DriverHandoverScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen())
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/mall',
                builder: (_, state) => MallScreen(
                  favoritesOnly: state.uri.queryParameters['favorites'] == '1',
                ),
              )
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/parcel', builder: (_, __) => const ParcelScreen())
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                  path: '/account', builder: (_, __) => const AccountScreen())
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/home'),
          child: const Text('返回首页'),
        ),
      ),
    ),
  );
});

String _roleHome(AppRole? role) {
  return switch (role) {
    AppRole.driver => '/driver',
    AppRole.farmer => '/farmer',
    AppRole.station => '/station',
    _ => '/home',
  };
}

bool _requiresCustomer(String location) {
  return location == '/profile' ||
      location == '/send' ||
      location == '/orders' ||
      location == '/checkout' ||
      location == '/bundle-checkout' ||
      location.startsWith('/shopping-order/') ||
      location.startsWith('/after-sales/') ||
      location.startsWith('/parcel/');
}

class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(Icons.route, color: colors.onPrimary, size: 38),
            ),
            const SizedBox(height: 20),
            Text('乡邮智联', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
