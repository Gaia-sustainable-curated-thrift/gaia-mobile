/// Sub-kategori (misalnya Tops) beserta departemennya (Women/Men).
/// `fromCatalog` bernilai true kalau daftarnya disusun dari produk, karena
/// server lama belum punya endpoint kategori.
class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    required this.department,
    this.fromCatalog = false,
  });
  final int id;
  final String name;
  final String department;
  final bool fromCatalog;
}
