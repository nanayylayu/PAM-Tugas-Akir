class Product {
  final int id;
  final String name;
  final String category;
  final double priceIDR;
  final String description;
  final String imageUrl;
  final int storeId;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.priceIDR,
    required this.description,
    required this.imageUrl,
    required this.storeId,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: int.tryParse(json['id'].toString()) ?? 0,

      name: (json['nama'] as String?) ?? '',
      category: (json['kategori'] as String?) ?? '',

      priceIDR: double.tryParse(json['harga'].toString()) ?? 0.0,

      description: (json['deskripsi'] as String?) ?? '',
      imageUrl: (json['gambar'] as String?) ?? '',

      storeId: 1,
    );
  }
}
