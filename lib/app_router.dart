import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/design_system/gaia_motion.dart';
import 'core/routing/gaia_routes.dart';
import 'features/chat/domain/entities/chat.dart';
import 'features/chat/domain/repositories/chat_repository.dart';
import 'features/chat/presentation/pages/chat_room_page.dart';
import 'features/product/domain/entities/product.dart';
import 'features/product/domain/repositories/product_repository.dart';
import 'features/product/presentation/pages/product_collection_page.dart';
import 'features/product/presentation/pages/product_listing_page.dart';
import 'features/product/presentation/pages/product_page.dart';
import 'features/product/presentation/pages/product_search_page.dart';
import 'features/review/domain/entities/review.dart';
import 'features/review/domain/repositories/review_repository.dart';
import 'features/review/presentation/pages/review_form.dart';
import 'features/review/presentation/pages/review_page.dart';
import 'features/transaction/presentation/pages/transaction_detail_page.dart';
import 'features/user/presentation/pages/account_forms.dart';

// Data yang dikirim lewat `extra` saat membuka halaman. Memakai record supaya
// tiap rute punya tipe yang jelas tanpa membuat banyak kelas kecil.
typedef ProductRouteArgs = ({Product product, ProductRepository? api});
typedef SearchRouteArgs = ({
  String query,
  ProductRepository? api,
  VoidCallback onBag,
});
typedef CollectionRouteArgs = ({
  String title,
  String? department,
  String? category,
  ProductRepository? api,
  VoidCallback onBag,
});
typedef ListingRouteArgs = ({Product? product, ProductRepository? api});
typedef ChatRoomRouteArgs = ({
  ChatRepository api,
  String token,
  Conversation conversation,
});
typedef ReviewFormRouteArgs = ({
  ReviewRepository api,
  Review? review,
  ReviewOrder? order,
});

/// Satu tempat yang mendaftarkan semua halaman aplikasi. [home] adalah
/// halaman utama dengan tab-tabnya.
GoRouter buildGaiaRouter({
  required GlobalKey<NavigatorState> navigatorKey,
  required WidgetBuilder home,
}) {
  // Kalau halaman dibuka tanpa `extra` (misalnya dimuat ulang di web),
  // kembali ke beranda daripada error.
  String? backHomeUnless<T>(GoRouterState state) =>
      state.extra is T ? null : GaiaRoutes.home;

  return GoRouter(
    navigatorKey: navigatorKey,
    routes: [
      GoRoute(
        path: GaiaRoutes.home,
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: home(context)),
      ),
      GoRoute(
        path: '/product/:id',
        redirect: (_, state) => backHomeUnless<ProductRouteArgs>(state),
        pageBuilder: (context, state) {
          final args = state.extra! as ProductRouteArgs;
          return gaiaTransitionPage(
            state: state,
            child: ProductDetailPage(product: args.product, api: args.api),
          );
        },
      ),
      GoRoute(
        path: GaiaRoutes.search,
        redirect: (_, state) => backHomeUnless<SearchRouteArgs>(state),
        pageBuilder: (context, state) {
          final args = state.extra! as SearchRouteArgs;
          return gaiaTransitionPage(
            state: state,
            child: ProductSearchPage(
              initialQuery: args.query,
              api: args.api,
              onBag: args.onBag,
            ),
          );
        },
      ),
      GoRoute(
        path: GaiaRoutes.collection,
        redirect: (_, state) => backHomeUnless<CollectionRouteArgs>(state),
        pageBuilder: (context, state) {
          final args = state.extra! as CollectionRouteArgs;
          return gaiaTransitionPage(
            state: state,
            child: ProductCollectionPage(
              title: args.title,
              department: args.department,
              initialCategory: args.category,
              api: args.api,
              onBag: args.onBag,
            ),
          );
        },
      ),
      GoRoute(
        path: GaiaRoutes.listing,
        redirect: (_, state) => backHomeUnless<ListingRouteArgs>(state),
        pageBuilder: (context, state) {
          final args = state.extra! as ListingRouteArgs;
          return gaiaTransitionPage(
            state: state,
            child: Scaffold(
              body: ProductListingPage(product: args.product, api: args.api),
            ),
          );
        },
      ),
      GoRoute(
        path: '/chat/:id',
        redirect: (_, state) => backHomeUnless<ChatRoomRouteArgs>(state),
        pageBuilder: (context, state) {
          final args = state.extra! as ChatRoomRouteArgs;
          return gaiaTransitionPage(
            state: state,
            child: ChatRoomPage(
              api: args.api,
              token: args.token,
              conversation: args.conversation,
            ),
          );
        },
      ),
      GoRoute(
        path: GaiaRoutes.login,
        pageBuilder: (context, state) => gaiaTransitionPage(
          state: state,
          child: LoginPage(returnToPrevious: state.extra == true),
        ),
      ),
      GoRoute(
        path: GaiaRoutes.register,
        pageBuilder: (context, state) => gaiaTransitionPage(
          state: state,
          child: RegisterPage(returnToPrevious: state.extra == true),
        ),
      ),
      GoRoute(
        path: '/transaction/:id',
        redirect: (_, state) =>
            int.tryParse(state.pathParameters['id'] ?? '') == null
            ? GaiaRoutes.home
            : null,
        pageBuilder: (context, state) => gaiaTransitionPage(
          state: state,
          child: TransactionDetailPage(
            id: int.parse(state.pathParameters['id']!),
          ),
        ),
      ),
      GoRoute(
        path: '/seller/:id/reviews',
        redirect: (_, state) =>
            (int.tryParse(state.pathParameters['id'] ?? '') ?? 0) < 1
            ? GaiaRoutes.home
            : null,
        pageBuilder: (context, state) => gaiaTransitionPage(
          state: state,
          child: Scaffold(
            appBar: AppBar(title: const Text('Review seller')),
            body: ReviewPage(
              sellerId: int.parse(state.pathParameters['id']!),
              sellerName: state.extra is String ? state.extra as String : null,
            ),
          ),
        ),
      ),
      GoRoute(
        path: GaiaRoutes.reviewForm,
        redirect: (_, state) => backHomeUnless<ReviewFormRouteArgs>(state),
        pageBuilder: (context, state) {
          final args = state.extra! as ReviewFormRouteArgs;
          return gaiaTransitionPage(
            state: state,
            child: ReviewFormPage(
              api: args.api,
              review: args.review,
              order: args.order,
            ),
          );
        },
      ),
    ],
  );
}
