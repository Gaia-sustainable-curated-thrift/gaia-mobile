/// Alamat (path) semua halaman yang dibuka dengan go_router. Halaman memanggil
/// `context.push(GaiaRoutes.xxx, extra: ...)`; tabel rutenya ada di
/// lib/app_router.dart.
abstract final class GaiaRoutes {
  static String transaction(int id) => '/transaction/$id';
  static String sellerReviews(int id) => '/seller/$id/reviews';
  static const home = '/';
  static const search = '/search';
  static const collection = '/collection';
  static const listing = '/listing';
  static const login = '/login';
  static const register = '/register';
  static const reviewForm = '/reviews/form';

  /// Detail produk: /product/12
  static String product(int id) => '/product/$id';

  /// Ruang chat: /chat/5
  static String chatRoom(int id) => '/chat/$id';
}
