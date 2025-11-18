import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../models/store_model.dart'; 
import '../services/database_helper.dart';
import '../services/api_service.dart';
import 'home_page.dart';
import 'detail_page.dart';
import 'package:intl/intl.dart';

// Using Currency enum from home_page.dart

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

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  // --- Muat Item Favorit ---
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
          const SnackBar(content: Text('Gagal memuat produk favorit.')),
        );
      }
    }
  }

  // --- Hapus Favorit dari Halaman ini ---
  void _removeFavorite(Product product) async {
    await _dbHelper.toggleFavorite(product.id, false); 
    
    setState(() {
      _favoriteProducts.removeWhere((p) => p.id == product.id);
    });
    
    widget.onFavoriteRemoved(); 

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} dihapus dari Favorit.')),
      );
    }
  }

  // --- Fungsi Konversi Harga ---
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
      appBar: AppBar(
        title: const Text('Produk Favorit Anda', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.amber[700],
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : _favoriteProducts.isEmpty
              ? const Center(
                  child: Text(
                    'Anda belum memiliki produk favorit.',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _favoriteProducts.length,
                  itemBuilder: (context, index) {
                    final product = _favoriteProducts[index];
                    return _buildFavoriteListItem(context, product);
                  },
                ),
    );
  }

  Widget _buildFavoriteListItem(BuildContext context, Product product) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            image: DecorationImage(
              image: NetworkImage(product.imageUrl),
              fit: BoxFit.cover,
              onError: (o, s) => const Icon(Icons.broken_image, size: 30, color: Colors.grey),
            ),
          ),
        ),
        title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column( 
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, 
          children: [
            Text(product.category, style: const TextStyle(color: Colors.blueGrey)),
            const SizedBox(height: 4),
            Text(
              _convertPrice(product.priceIDR), 
              style: const TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.w700),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: () => _removeFavorite(product), 
          tooltip: 'Hapus Favorit',
        ),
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
      ),
    );
  }
}
