// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../models/cart_item_model.dart';
import '../models/order_note_model.dart';
import '../services/database_helper.dart';
import '../services/notification_service.dart';
import 'home_page.dart';
import 'orders_page.dart';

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

class _CartPageState extends State<CartPage>
    with SingleTickerProviderStateMixin {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<CartItem> _cartItems = [];
  bool _isLoading = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _loadCartItems();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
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
      _animationController.forward();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Gagal memuat item keranjang.'),
            backgroundColor: JewelryColors.maroon,
          ),
        );
      }
    }
  }

  // --- Hapus Item Keranjang ---
  Future<void> _removeItem(int productId) async {
    // Tampilkan konfirmasi dulu
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: JewelryColors.beigeLight,
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: JewelryColors.maroon,
              size: 28,
            ),
            const SizedBox(width: 10),
            const Text(
              'Hapus Item?',
              style: TextStyle(
                color: JewelryColors.maroonDark,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin menghapus item ini dari keranjang?',
          style: TextStyle(color: JewelryColors.maroon),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Batal',
              style: TextStyle(color: JewelryColors.maroon),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: JewelryColors.maroon,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _dbHelper.removeCartItem(productId);
      _loadCartItems();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: JewelryColors.gold),
                const SizedBox(width: 10),
                const Text('Item dihapus dari keranjang.'),
              ],
            ),
            backgroundColor: JewelryColors.maroonDark,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  // --- Proses Checkout ---
  Future<void> _checkout() async {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.shopping_cart_outlined, color: JewelryColors.gold),
              const SizedBox(width: 10),
              const Text('Keranjang kosong!'),
            ],
          ),
          backgroundColor: JewelryColors.maroon,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    // Tampilkan loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: JewelryColors.beigeLight,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: JewelryColors.maroon.withOpacity(0.3),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: JewelryColors.gold,
                strokeWidth: 3,
              ),
              const SizedBox(height: 20),
              const Text(
                'Memproses pesanan...',
                style: TextStyle(
                  color: JewelryColors.maroon,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    double totalIDR = _cartItems.fold(
      0.0,
      (sum, item) => sum + (item.productPriceIDR * item.quantity),
    );
    final totalAmountString = _convertPrice(totalIDR);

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
        // Tutup loading dialog
        Navigator.of(context).pop();

        // Panggil notifikasi NATIVE TRAY
        await NotificationService().showNotification(
          0,
          'Checkout Berhasil!',
          'Pesanan Anda senilai $totalAmountString telah dicatat.',
        );

        // Tampilkan success dialog dengan animasi
        await showDialog(
          context: context,
          builder: (context) => _buildSuccessDialog(totalAmountString),
        );

        // Navigasi setelah notifikasi
        Navigator.of(context).pop(); // Tutup cart page
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OrdersPage(userId: widget.userId),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        // Tutup loading dialog
        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal checkout: ${e.toString()}'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  // --- Success Dialog ---
  Widget _buildSuccessDialog(String totalAmount) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [JewelryColors.beigeLight, JewelryColors.beige],
          ),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: JewelryColors.gold, width: 2),
          boxShadow: [
            BoxShadow(
              color: JewelryColors.maroon.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon Success dengan animasi
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [JewelryColors.gold, JewelryColors.goldLight],
                ),
                boxShadow: [
                  BoxShadow(
                    color: JewelryColors.gold.withOpacity(0.5),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Pesanan Berhasil!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: JewelryColors.maroonDark,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: JewelryColors.maroon.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: JewelryColors.maroon.withOpacity(0.3),
                ),
              ),
              child: Column(
                children: [
                  const Text(
                    'Total Pembelian:',
                    style: TextStyle(
                      fontSize: 14,
                      color: JewelryColors.maroon,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    totalAmount,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: JewelryColors.maroonDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Pesanan Anda telah dicatat dan akan segera diproses.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: JewelryColors.maroon),
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: JewelryColors.maroonDark,
                foregroundColor: JewelryColors.beigeLight,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 5,
              ),
              child: const Text(
                'Tutup',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Fungsi Konversi Harga ---
  String _convertPrice(double priceIDR) {
    final rates = widget.exchangeRates;
    final selectedCurrency = widget.selectedCurrency;

    if (rates.isEmpty || rates['IDR'] == null) {
      return NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp',
        decimalDigits: 0,
      ).format(priceIDR);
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

    final format = NumberFormat.currency(
      locale: selectedCurrency == Currency.IDR ? 'id_ID' : 'en_US',
      symbol: symbol,
      decimalDigits: convertedPrice >= 1000 ? 0 : 2,
    );
    return format.format(convertedPrice);
  }

  @override
  Widget build(BuildContext context) {
    double grandTotalIDR = _cartItems.fold(
      0.0,
      (sum, item) => sum + (item.productPriceIDR * item.quantity),
    );
    int totalItems = _cartItems.fold(0, (sum, item) => sum + item.quantity);

    return Scaffold(
      backgroundColor: JewelryColors.beigeLight,
      appBar: AppBar(
        title: Row(
          children: [
            Icon(
              Icons.shopping_bag_rounded,
              color: JewelryColors.gold,
              size: 26,
            ),
            const SizedBox(width: 10),
            const Text(
              'Keranjang Belanja',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 20,
                letterSpacing: 0.5,
                color: JewelryColors.beigeLight,
              ),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [JewelryColors.maroonDark, JewelryColors.maroon],
            ),
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: JewelryColors.gold),
      ),
      body: Column(
        children: [
          // Header Info
          if (!_isLoading && _cartItems.isNotEmpty)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [JewelryColors.beige, JewelryColors.beigeLight],
                ),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: JewelryColors.gold.withOpacity(0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: JewelryColors.maroon.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildInfoChip(
                    icon: Icons.shopping_cart_rounded,
                    label: 'Total Item',
                    value: '$totalItems',
                  ),
                  Container(
                    height: 40,
                    width: 1,
                    color: JewelryColors.maroon.withOpacity(0.3),
                  ),
                  _buildInfoChip(
                    icon: Icons.inventory_2_rounded,
                    label: 'Produk',
                    value: '${_cartItems.length}',
                  ),
                ],
              ),
            ),

          // List Items
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: JewelryColors.gold,
                          strokeWidth: 3,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Memuat keranjang...',
                          style: TextStyle(
                            color: JewelryColors.maroon,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                : _cartItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: JewelryColors.beige,
                            border: Border.all(
                              color: JewelryColors.maroon.withOpacity(0.3),
                              width: 3,
                            ),
                          ),
                          child: Icon(
                            Icons.shopping_cart_outlined,
                            size: 80,
                            color: JewelryColors.maroon.withOpacity(0.4),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Keranjang Anda Kosong',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: JewelryColors.maroon,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Tambahkan produk untuk melanjutkan',
                          style: TextStyle(color: JewelryColors.rose),
                        ),
                      ],
                    ),
                  )
                : FadeTransition(
                    opacity: _fadeAnimation,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _cartItems.length,
                      itemBuilder: (context, index) {
                        final item = _cartItems[index];
                        return _buildCartItem(item, index);
                      },
                    ),
                  ),
          ),

          // Summary dan Checkout
          if (_cartItems.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [JewelryColors.beigeLight, JewelryColors.beige],
                ),
                boxShadow: [
                  BoxShadow(
                    color: JewelryColors.maroon.withOpacity(0.2),
                    blurRadius: 15,
                    offset: const Offset(0, -5),
                  ),
                ],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(25),
                  topRight: Radius.circular(25),
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Total Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          JewelryColors.maroonDark,
                          JewelryColors.maroon,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: JewelryColors.gold, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: JewelryColors.maroon.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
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
                              'Total Pembayaran',
                              style: TextStyle(
                                fontSize: 14,
                                color: JewelryColors.beige,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _convertPrice(grandTotalIDR),
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: JewelryColors.gold,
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
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Checkout Button
                  ElevatedButton(
                    onPressed: _cartItems.isEmpty ? null : _checkout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: JewelryColors.maroonDark,
                      foregroundColor: JewelryColors.beigeLight,
                      disabledBackgroundColor: Colors.grey.shade300,
                      minimumSize: const Size(double.infinity, 60),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 8,
                      shadowColor: JewelryColors.maroon.withOpacity(0.5),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.payment_rounded,
                          size: 26,
                          color: JewelryColors.gold,
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'CHECKOUT SEKARANG',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // Info Chip Widget
  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: JewelryColors.maroon, size: 28),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: JewelryColors.rose,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: JewelryColors.maroonDark,
          ),
        ),
      ],
    );
  }

  // Cart Item Widget
  Widget _buildCartItem(CartItem item, int index) {
    double itemTotal = item.productPriceIDR * item.quantity;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with gradient overlay
            Stack(
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: JewelryColors.gold, width: 2),
                    image: DecorationImage(
                      image: NetworkImage(item.productImageUrl),
                      fit: BoxFit.cover,
                      onError: (o, s) {},
                    ),
                  ),
                  child: item.productImageUrl.isEmpty
                      ? Container(
                          decoration: BoxDecoration(
                            color: JewelryColors.beige,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            Icons.diamond_outlined,
                            size: 40,
                            color: JewelryColors.maroon.withOpacity(0.3),
                          ),
                        )
                      : null,
                ),
                // Quantity badge
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [JewelryColors.gold, JewelryColors.goldLight],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Text(
                      '×${item.quantity}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 15),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: JewelryColors.maroonDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: JewelryColors.beige,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: JewelryColors.maroon.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.shopping_basket_rounded,
                          size: 14,
                          color: JewelryColors.maroon,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Qty: ${item.quantity}',
                          style: const TextStyle(
                            color: JewelryColors.maroon,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          JewelryColors.maroonDark,
                          JewelryColors.maroon,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _convertPrice(itemTotal),
                      style: const TextStyle(
                        color: JewelryColors.gold,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Delete Button
            Container(
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red.shade200, width: 2),
              ),
              child: IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.red.shade700,
                  size: 24,
                ),
                onPressed: () => _removeItem(item.productId),
                tooltip: 'Hapus Item',
                padding: const EdgeInsets.all(8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
