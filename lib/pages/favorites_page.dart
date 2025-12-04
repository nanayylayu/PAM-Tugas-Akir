import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../models/store_model.dart'; 
import '../services/database_helper.dart';
import '../services/api_service.dart';
import 'home_page.dart';
import 'detail_page.dart';
import 'package:intl/intl.dart';

class FavoritesPage extends StatefulWidget {
  final Currency selectedCurrency;
  final Map<String, double> exchangeRates;
  final VoidCallback onFavoriteRemoved;
  final Store store; 

  const FavoritesPage({
    super.key,
    required this.selectedCurrency,
    required this.exchangeRates,
    required this.onFavoriteRemoved,
    required this.store,
  });

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final ApiService _apiService = ApiService();
  
  List<Product> _favoriteProducts = [];
  bool _isLoading = true;

  // Tema Warna Perhiasan
  static const Color maroonDark = Color(0xFF4A1C1C);
  static const Color maroonPrimary = Color(0xFF6B2C2C);
  static const Color beigeLight = Color(0xFFF5E6D3);
  static const Color beigePrimary = Color(0xFFE8D5C4);
  static const Color goldAccent = Color(0xFFD4AF37);
  static const Color textDark = Color(0xFF2C1810);

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final favoriteIds = await _dbHelper.getFavoriteProductIds();
      final allProducts = await _apiService.fetchProducts();
      
      _favoriteProducts = allProducts
          .where((p) => favoriteIds.contains(p.id))
          .toList();
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Gagal memuat produk favorit.'),
            backgroundColor: maroonPrimary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  void _removeFavorite(Product product) async {
    await _dbHelper.toggleFavorite(product.id, false); 
    
    setState(() {
      _favoriteProducts.removeWhere((p) => p.id == product.id);
    });
    
    widget.onFavoriteRemoved(); 

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text('${product.name} dihapus dari Favorit')),
            ],
          ),
          backgroundColor: maroonPrimary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  String _convertPrice(double priceIDR) { 
    final rates = widget.exchangeRates;
    final selectedCurrency = widget.selectedCurrency;

    if (rates.isEmpty || rates['IDR'] == null) {
      return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0).format(priceIDR);
    }
    
    double rateIDRtoUSD = 1.0 / rates['IDR']!;
    double priceUSD = priceIDR * rateIDRtoUSD;
    double convertedPrice;
    String symbol;

    switch (selectedCurrency) {
      case Currency.IDR: convertedPrice = priceIDR; symbol = 'Rp'; break;
      case Currency.USD: convertedPrice = priceUSD; symbol = '\$'; break;
      case Currency.EUR: convertedPrice = priceUSD * (rates['EUR'] ?? 1.0); symbol = '€'; break;
      case Currency.WON: convertedPrice = priceUSD * (rates['WON'] ?? 1.0); symbol = '₩'; break;
    }

    final format = NumberFormat.currency(
      locale: selectedCurrency == Currency.IDR ? 'id_ID' : 'en_US', 
      symbol: symbol,
      decimalDigits: convertedPrice >= 1000 ? 0 : 2
    );
    return format.format(convertedPrice);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beigeLight,
      appBar: AppBar(
        title: const Text(
          'Koleksi Favorit',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: maroonDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [maroonDark, maroonPrimary],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: maroonPrimary,
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Memuat koleksi Anda...',
                    style: TextStyle(
                      color: maroonPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          : _favoriteProducts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: maroonPrimary.withOpacity(0.1),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.favorite_border,
                          size: 64,
                          color: maroonPrimary.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Koleksi Favorit Kosong',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: textDark,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 48),
                        child: Text(
                          'Mulai tambahkan perhiasan favorit Anda untuk koleksi istimewa',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [beigePrimary, beigeLight],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.diamond, color: goldAccent, size: 20),
                          const SizedBox(width: 12),
                          Text(
                            '${_favoriteProducts.length} Perhiasan Tersimpan',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: textDark,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _favoriteProducts.length,
                        itemBuilder: (context, index) {
                          final product = _favoriteProducts[index];
                          return _buildFavoriteListItem(context, product);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildFavoriteListItem(BuildContext context, Product product) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: maroonPrimary.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DetailPage(
                  product: product,
                  selectedCurrency: widget.selectedCurrency,
                  exchangeRates: widget.exchangeRates,
                  store: widget.store,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Gambar Produk
                Hero(
                  tag: 'product_${product.id}',
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [beigePrimary, beigeLight],
                      ),
                      border: Border.all(
                        color: goldAccent.withOpacity(0.3),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: maroonPrimary.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        product.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: beigePrimary,
                            child: Icon(
                              Icons.diamond_outlined,
                              size: 40,
                              color: maroonPrimary.withOpacity(0.5),
                            ),
                          );
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                              strokeWidth: 2,
                              color: maroonPrimary,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // Informasi Produk
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              product.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: textDark,
                                letterSpacing: 0.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      
                      // Kategori
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: beigePrimary,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: goldAccent.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          product.category,
                          style: TextStyle(
                            color: maroonPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      
                      // Harga
                      Row(
                        children: [
                          Icon(
                            Icons.attach_money,
                            size: 16,
                            color: goldAccent,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _convertPrice(product.priceIDR),
                              style: TextStyle(
                                color: maroonDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Tombol Hapus
                Container(
                  decoration: BoxDecoration(
                    color: beigeLight,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.favorite,
                      color: maroonPrimary,
                      size: 24,
                    ),
                    onPressed: () => _removeFavorite(product),
                    tooltip: 'Hapus dari Favorit',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}