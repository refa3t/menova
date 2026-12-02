import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/strings/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/brand_mark.dart';
import '../core/widgets/credit_line.dart';
import '../features/auth/domain/admin_access.dart';
import '../features/auth/data/auth_providers.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/verify_email_screen.dart';
import '../features/assets/presentation/assets_screen.dart';
import '../features/audit/presentation/audit_screen.dart';
import '../features/catalog/presentation/catalog_check_screen.dart';
import '../features/catalog/presentation/categories_screen.dart';
import '../features/catalog/presentation/ingredient_edit_screen.dart';
import '../features/catalog/presentation/ingredients_screen.dart';
import '../features/catalog/presentation/product_edit_screen.dart';
import '../features/catalog/presentation/products_screen.dart';
import '../features/catalog/presentation/settings_screen.dart';
import '../features/drafts/presentation/drafts_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/offers/domain/offer_list.dart';
import '../features/offers/presentation/offer_edit_screen.dart';
import '../features/offers/presentation/offers_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/staff/presentation/staff_screen.dart';
import 'admin_shell.dart';
import 'area_routes.dart';

/// Only the owner and menu managers get in (P3-01); everyone else is sent to
/// sign in or told they have no access. Each role only opens its sections.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(adminAccessProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    refreshListenable: refresh,
    initialLocation: '/splash',
    redirect: (context, state) {
      final access = ref.read(adminAccessProvider).value;
      final at = state.matchedLocation;
      // Nothing is shown until access is known.
      if (access == null) return at == '/splash' ? null : '/splash';
      return switch (access) {
        SignedOut() => at == '/login' ? null : '/login',
        Denied() => at == '/denied' ? null : '/denied',
        NeedsVerification() => at == '/verify' ? null : '/verify',
        Granted(:final role) =>
          at == '/splash' ||
                  at == '/login' ||
                  at == '/denied' ||
                  at == '/verify' ||
                  !mayOpen(role, at)
              ? '/'
              : null,
      };
    },
    routes: [
      // Every section sits in the shell: navigation, user and credit.
      ShellRoute(
        builder: (context, state, child) =>
            AdminShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          GoRoute(
            path: '/products',
            builder: (context, state) => const ProductsScreen(),
          ),
          GoRoute(
            path: '/audit',
            builder: (context, state) => const AuditScreen(),
          ),
          GoRoute(
            path: '/staff',
            builder: (context, state) => const StaffScreen(),
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) => const ReportsScreen(),
          ),
          GoRoute(
            path: '/drafts',
            builder: (context, state) => const DraftsScreen(),
          ),
          GoRoute(
            path: '/offers',
            builder: (context, state) => const OffersScreen(),
          ),
          GoRoute(
            path: '/offers/new',
            builder: (context, state) => OfferEditScreen(
              list: state.uri.queryParameters['coupon'] == '1'
                  ? OfferList.coupons
                  : OfferList.auto,
            ),
          ),
          GoRoute(
            path: '/offers/${OfferList.auto.routeSegment}/:id',
            builder: (context, state) => OfferEditScreen(
              list: OfferList.auto,
              id: state.pathParameters['id'],
            ),
          ),
          GoRoute(
            path: '/offers/${OfferList.coupons.routeSegment}/:id',
            builder: (context, state) => OfferEditScreen(
              list: OfferList.coupons,
              id: state.pathParameters['id'],
            ),
          ),
          GoRoute(
            path: '/check',
            builder: (context, state) => const CatalogCheckScreen(),
          ),
          GoRoute(
            path: '/categories',
            builder: (context, state) => const CategoriesScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/assets',
            builder: (context, state) => const AssetsScreen(),
          ),
          GoRoute(
            path: '/ingredients',
            builder: (context, state) => const IngredientsScreen(),
          ),
          GoRoute(
            path: '/ingredients/:id',
            builder: (context, state) =>
                IngredientEditScreen(ingredientId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/products/new',
            builder: (context, state) => ProductEditScreen(
              categoryId: state.uri.queryParameters['category'],
            ),
          ),
          GoRoute(
            path: '/products/:id',
            builder: (context, state) =>
                ProductEditScreen(productId: state.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: '/splash',
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/denied', builder: (context, state) => const _Denied()),
      GoRoute(
        path: '/verify',
        builder: (context, state) => VerifyEmailScreen(
          email: switch (ref.read(adminAccessProvider).value) {
            NeedsVerification(:final email) => email,
            _ => null,
          },
        ),
      ),
    ],
  );
});

class _Denied extends ConsumerWidget {
  const _Denied();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.border),
                boxShadow: AppShadows.soft,
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandMark(),
                    const SizedBox(height: 24),
                    const Icon(
                      Icons.lock_outline,
                      size: 36,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      AppStrings.noAccess,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () => ref.read(authServiceProvider).signOut(),
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text(AppStrings.signOut),
                    ),
                    const SizedBox(height: 20),
                    const CreditLine(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
