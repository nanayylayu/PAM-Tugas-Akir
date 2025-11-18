// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:intl/intl.dart'; 
import '../models/cart_item_model.dart';
import '../models/order_note_model.dart';
import '../services/database_helper.dart';
import '../services/notification_service.dart'; // <<< IMPORT LAYANAN NOTIFIKASI
import 'home_page.dart';
import 'orders_page.dart'; 

class CartPage extends StatefulWidget {
  final Currency selectedCurrency;
  final Map<String, double> exchangeRates;
  final int userId; 
  final String username;
  final VoidCallback onCartCheckout; 

  const CartPage({
    super.key,
    required this.selectedCurrency,
    required this.exchangeRates,
    required this.userId,
    required this.username,
    required this.onCartCheckout,
  });

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<CartItem> _cartItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCartItems();
  }

  // --- Muat Item Keranjang ---
  Future<void> _loadCartItems() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final items = await _dbHelper.getCartItems();
      setState(() {
        _cartItems = items;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat item keranjang.')),
        );
      }
    }
  }
  
  // --- Hapus Item Keranjang ---
  Future<void> _removeItem(int productId) async {
    await _dbHelper.removeCartItem(productId);
    _loadCartItems();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item dihapus dari keranjang.')),
      );
    }
  }
  
  // HAPUS FUNGSI: _showSuccessDialog (diganti notifikasi native)
  
  // --- Proses Checkout ---
  Future<void> _checkout() async {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keranjang kosong!')),
      );
      return;
    }

    double totalIDR = _cartItems.fold(0.0, (sum, item) => sum + (item.productPriceIDR * item.quantity));
    final totalAmountString = _convertPrice(totalIDR); // Format total untuk notifikasi
    
    final itemsMap = _cartItems.map((item) => item.toMap()).toList();
    final itemsJson = json.encode(itemsMap);

    final order = OrderNote(
      totalAmountIDR: totalIDR,
      itemsJson: itemsJson,
      orderDate: DateTime.now(),
    );

    try {
      await _dbHelper.placeOrder(order);
      await _dbHelper.clearCart();
      
      _loadCartItems(); 
      widget.onCartCheckout(); 

      if (mounted) {
        // PERBAIKAN: Panggil notifikasi NATIVE TRAY
        await NotificationService().showNotification(
          0, // ID notifikasi
          'Checkout Berhasil!',
          'Pesanan Anda senilai $totalAmountString telah dicatat.'
        );

        // Navigasi setelah notifikasi
        Navigator.of(context).pop(); // Tutup cart page
        Navigator.push(context, MaterialPageRoute(builder: (context) => OrdersPage(userId: widget.userId)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal checkout: ${e.toString()}')),
        );
      }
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
    double grandTotalIDR = _cartItems.fold(0.0, (sum, item) => sum + (item.productPriceIDR * item.quantity));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang Belanja', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.amber[700],
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.amber))
                : _cartItems.isEmpty
                    ? const Center(child: Text('Keranjang Anda kosong.', style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        itemCount: _cartItems.length,
                        itemBuilder: (context, index) {
                          final item = _cartItems[index];
                          return _buildCartItem(item);
                        },
                      ),
          ),
          // --- Summary dan Checkout ---
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total:', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    Text(
                      _convertPrice(grandTotalIDR),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFFC62828)),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _cartItems.isEmpty ? null : _checkout,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('CHECKOUT', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(CartItem item) {
    double itemTotal = item.productPriceIDR * item.quantity;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            image: DecorationImage(
              image: NetworkImage(item.productImageUrl),
              fit: BoxFit.cover,
              onError: (o, s) => const Icon(Icons.broken_image, size: 30, color: Colors.grey),
            ),
          ),
        ),
        title: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Qty: ${item.quantity}', style: const TextStyle(color: Colors.blueGrey)),
            Text(
              'Total: ${_convertPrice(itemTotal)}',
              style: const TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.w600),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: () => _removeItem(item.productId),
          tooltip: 'Hapus Item',
        ),
      ),
    );
  }
}

