// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/product_model.dart';
import '../models/store_model.dart';
import '../models/cart_item_model.dart';
import '../services/database_helper.dart';
import 'home_page.dart';

// Tema Warna Perhiasan Elegan
class JewelryColors {
  static const Color maroon = Color(0xFF5D1A1A);
  static const Color maroonDark = Color(0xFF3D0C0C);
  static const Color beige = Color(0xFFF5E6D3);
  static const Color beigeLight = Color(0xFFFFF8F0);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFFFD700);
  static const Color rose = Color(0xFFB76E79);
}

class DetailPage extends StatefulWidget {
  final Product product;
  final Currency selectedCurrency;
  final Map<String, double> exchangeRates;
  final Store store;

  const DetailPage({
    super.key,
    required this.product,
    required this.selectedCurrency,
    required this.exchangeRates,
    required this.store,
  });

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> with SingleTickerProviderStateMixin {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // --- Fungsi Launch Map (berdasarkan URL dari API) ---
  Future<void> _launchMap() async {
    final store = widget.store;

    if (store.mapsUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: JewelryColors.gold),
                const SizedBox(width: 10),
                const Text('Link Google Maps toko tidak tersedia.'),
              ],
            ),
            backgroundColor: JewelryColors.maroon,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
      return;
    }

    final uri = Uri.tryParse(store.mapsUrl);

    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('URL Maps tidak valid.'),
            backgroundColor: JewelryColors.maroon,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
      return;
    }

    try {
      bool launched = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Gagal membuka Google Maps. Pastikan aplikasi Maps terinstal.'),
            backgroundColor: JewelryColors.maroon,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi error saat membuka Maps: ${e.toString()}'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  // --- Fungsi Tambah ke Keranjang ---
  void _addToCart() {
    int quantity = 1;
    final product = widget.product;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          backgroundColor: JewelryColors.beigeLight,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [JewelryColors.gold, JewelryColors.goldLight],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shopping_cart_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  product.name,
                  style: const TextStyle(
                    color: JewelryColors.maroonDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              final totalHarga = _convertPrice(product.priceIDR * quantity);

              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [JewelryColors.beigeLight, JewelryColors.beige.withOpacity(0.3)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Harga per unit
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: JewelryColors.maroon.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Harga per unit:',
                            style: TextStyle(
                              color: JewelryColors.maroon,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _convertPrice(product.priceIDR),
                            style: const TextStyle(
                              color: JewelryColors.maroonDark,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Total Sementara
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [JewelryColors.maroonDark, JewelryColors.maroon],
                        ),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: JewelryColors.maroon.withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total:',
                            style: TextStyle(
                              color: JewelryColors.beige,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            totalHarga,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                              color: JewelryColors.gold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Quantity Selector
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(color: JewelryColors.gold, width: 2),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Decrease Button
                          Container(
                            decoration: BoxDecoration(
                              gradient: quantity > 1
                                  ? const LinearGradient(
                                      colors: [JewelryColors.maroon, JewelryColors.maroonDark],
                                    )
                                  : LinearGradient(
                                      colors: [Colors.grey.shade300, Colors.grey.shade400],
                                    ),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.remove_rounded, color: Colors.white),
                              onPressed: quantity > 1
                                  ? () {
                                      setState(() {
                                        quantity--;
                                      });
                                    }
                                  : null,
                            ),
                          ),
                          
                          // Quantity Display
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [JewelryColors.beige, JewelryColors.beigeLight],
                              ),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: JewelryColors.maroon.withOpacity(0.3)),
                            ),
                            child: Text(
                              quantity.toString(),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: JewelryColors.maroonDark,
                              ),
                            ),
                          ),
                          
                          // Increase Button
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [JewelryColors.maroon, JewelryColors.maroonDark],
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.add_rounded, color: Colors.white),
                              onPressed: () {
                                setState(() {
                                  quantity++;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text(
                'BATAL',
                style: TextStyle(
                  color: JewelryColors.maroon,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final newItem = CartItem(
                  productId: product.id,
                  productName: product.name,
                  productPriceIDR: product.priceIDR,
                  productImageUrl: product.imageUrl,
                  quantity: quantity,
                );

                await _dbHelper.addOrUpdateCartItem(newItem);

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, color: JewelryColors.gold),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text('$quantity x ${product.name} ditambahkan ke keranjang.'),
                          ),
                        ],
                      ),
                      backgroundColor: JewelryColors.maroonDark,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.shopping_cart_rounded),
              label: const Text(
                'TAMBAH',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: JewelryColors.maroonDark,
                foregroundColor: JewelryColors.beigeLight,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 5,
              ),
            ),
          ],
        );
      },
    );
  }

  // --- Fungsi Konversi Harga ---
  String _convertPrice(double priceIDR) {
    final rates = widget.exchangeRates;
    final selectedCurrency = widget.selectedCurrency;

    if (rates.isEmpty || rates['IDR'] == null) {
      final f = priceIDR.toStringAsFixed(priceIDR >= 1000 ? 0 : 2);
      return 'Rp ${f.replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      )}';
    }

    double rateIDRtoUSD = 1.0 / rates['IDR']!;
    double priceUSD = priceIDR * rateIDRtoUSD;

    double convertedPrice;
    String symbol;

    switch (selectedCurrency) {
      case Currency.IDR:
        convertedPrice = priceIDR;
        symbol = 'Rp';
        break;
      case Currency.USD:
        convertedPrice = priceUSD;
        symbol = '\$';
        break;
      case Currency.EUR:
        convertedPrice = priceUSD * (rates['EUR'] ?? 1.0);
        symbol = '€';
        break;
      case Currency.WON:
        convertedPrice = priceUSD * (rates['WON'] ?? 1.0);
        symbol = '₩';
        break;
    }

    final f = convertedPrice.toStringAsFixed(convertedPrice >= 1000 ? 0 : 2);
    String formattedNumber = f.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );

    return '$symbol $formattedNumber';
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final store = widget.store;
    String priceDisplay = _convertPrice(product.priceIDR);

    return Scaffold(
      backgroundColor: JewelryColors.beigeLight,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: JewelryColors.gold),
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: JewelryColors.maroonDark.withOpacity(0.9),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 8,
              ),
            ],
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: JewelryColors.gold),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: ScaleTransition(
        scale: _scaleAnimation,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar Produk dengan Hero Effect
              Stack(
                children: [
                  Container(
                    height: 400,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          JewelryColors.maroonDark.withOpacity(0.3),
                          JewelryColors.beigeLight,
                        ],
                      ),
                    ),
                    child: Hero(
                      tag: 'product-${product.id}',
                      child: Image.network(
                        product.imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: Icon(
                            Icons.diamond_outlined,
                            size: 100,
                            color: JewelryColors.maroon.withOpacity(0.3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Gradient Overlay Bottom
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 100,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            JewelryColors.beigeLight,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Content Section
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kategori Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [JewelryColors.beige, JewelryColors.beigeLight],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: JewelryColors.gold, width: 1.5),
                      ),
                      child: Text(
                        product.category,
                        style: const TextStyle(
                          color: JewelryColors.maroon,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Nama Produk
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: JewelryColors.maroonDark,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Harga dengan Styling Premium
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [JewelryColors.maroonDark, JewelryColors.maroon],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: JewelryColors.gold, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: JewelryColors.maroon.withOpacity(0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Harga',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: JewelryColors.beige,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                priceDisplay,
                                style: const TextStyle(
                                  fontSize: 32,
                                  color: JewelryColors.gold,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: JewelryColors.gold.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.diamond_rounded,
                              color: JewelryColors.gold,
                              size: 36,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Informasi Toko Section
                    _buildSectionTitle('Informasi Toko'),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: JewelryColors.beige, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: JewelryColors.maroon.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildStoreInfoRow(
                            icon: Icons.store_rounded,
                            label: 'Nama Toko',
                            value: store.name,
                          ),
                          const Divider(height: 24, color: JewelryColors.beige),
                          _buildStoreInfoRow(
                            icon: Icons.location_on_rounded,
                            label: 'Alamat',
                            value: '${store.address}, ${store.city}, ${store.province}',
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _launchMap,
                            icon: const Icon(Icons.map_rounded, size: 22),
                            label: const Text(
                              'Lihat Lokasi di Peta',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: JewelryColors.maroon,
                              foregroundColor: JewelryColors.beigeLight,
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                              elevation: 5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Deskripsi Produk Section
                    _buildSectionTitle('Deskripsi Produk'),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: JewelryColors.beige, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: JewelryColors.maroon.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        product.description,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.8,
                          color: JewelryColors.maroon,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 100), // Space for bottom button
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      // Floating Bottom Button
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              JewelryColors.beigeLight.withOpacity(0.0),
              JewelryColors.beigeLight,
              JewelryColors.beige,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: JewelryColors.maroon.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, -10),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: _addToCart,
          icon: const Icon(Icons.shopping_cart_rounded, size: 26),
          label: const Text(
            'TAMBAH KE KERANJANG',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: JewelryColors.maroonDark,
            foregroundColor: JewelryColors.beigeLight,
            minimumSize: const Size(double.infinity, 60),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 10,
            shadowColor: JewelryColors.maroon.withOpacity(0.5),
          ),
        ),
      ),
    );
  }

  // Section Title Widget
  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 28,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [JewelryColors.gold, JewelryColors.goldLight],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: JewelryColors.maroonDark,
          ),
        ),
      ],
    );
  }

  // Store Info Row Widget
  Widget _buildStoreInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [JewelryColors.beige, JewelryColors.beigeLight],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: JewelryColors.gold.withOpacity(0.5)),
          ),
          child: Icon(icon, color: JewelryColors.maroon, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: JewelryColors.rose,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  color: JewelryColors.maroonDark,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}