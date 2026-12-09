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

  factory ProductCategory.fromJson(Map<String, dynamic> json) =>
      ProductCategory(
        id: json['id'] as int,
        name: json['name'] as String,
        department: json['department'] as String,
      );
}
