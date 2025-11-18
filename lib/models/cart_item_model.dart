class CartItem {
  final int? id; // ID di database keranjang
  final int productId; // ID produk dari API
  final String productName;
  final double productPriceIDR;
  final String productImageUrl;
  final int quantity;

  CartItem({
    this.id,
    required this.productId,
    required this.productName,
    required this.productPriceIDR,
    required this.productImageUrl,
    required this.quantity,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'product_name': productName,
      'price_idr': productPriceIDR,
      'image_url': productImageUrl,
      'quantity': quantity,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      id: map['id'],
      productId: map['product_id'],
      productName: map['product_name'],
      productPriceIDR: (map['price_idr'] as num).toDouble(),
      productImageUrl: map['image_url'],
      quantity: map['quantity'],
    );
  }
}
