// ignore_for_file: unnecessary_to_list_in_spreads

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../models/order_note_model.dart';
import '../models/cart_item_model.dart';
import '../services/database_helper.dart';

class OrdersPage extends StatefulWidget {
  final int userId;

  const OrdersPage({super.key, required this.userId});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<OrderNote> _orderHistory = [];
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
    _loadOrderHistory();
  }

  Future<void> _loadOrderHistory() async {
    setState(() => _isLoading = true);
    try {
      final history = await _dbHelper.getOrderHistory();
      setState(() {
        _orderHistory = history;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white),
                SizedBox(width: 12),
                Expanded(child: Text('Gagal memuat riwayat pesanan.')),
              ],
            ),
            backgroundColor: maroonDark,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  Future<void> _deleteOrder(int orderId) async {
    await _dbHelper.deleteOrder(orderId);
    _loadOrderHistory();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: beigeLight),
              const SizedBox(width: 12),
              const Expanded(child: Text('Pesanan ditandai selesai dan dihapus.')),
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

  List<CartItem> _parseItemsJson(String jsonString) {
    try {
      final list = json.decode(jsonString) as List<dynamic>;
      return list.map((map) => CartItem.fromMap(map)).toList();
    } catch (_) {
      return [];
    }
  }

  String _formatIDRPrice(double price) {
    final format = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    return format.format(price);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beigeLight,
      appBar: AppBar(
        title: const Text(
          'Catatan Pemesanan',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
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
                    'Memuat riwayat pesanan...',
                    style: TextStyle(
                      color: maroonPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          : _orderHistory.isEmpty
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
                          Icons.receipt_long_outlined,
                          size: 64,
                          color: maroonPrimary.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Belum Ada Pesanan',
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
                          'Mulai berbelanja dan lihat riwayat pesanan Anda di sini',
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
                          Icon(Icons.history, color: goldAccent, size: 20),
                          const SizedBox(width: 12),
                          Text(
                            '${_orderHistory.length} Riwayat Pesanan',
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
                        itemCount: _orderHistory.length,
                        itemBuilder: (context, index) {
                          final order = _orderHistory[index];
                          return _buildOrderCard(order);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildOrderCard(OrderNote order) {
    final items = _parseItemsJson(order.itemsJson);
    final dateFormatter = DateFormat('dd MMM yyyy, HH:mm');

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
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          childrenPadding: const EdgeInsets.all(16),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: beigePrimary,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: goldAccent.withOpacity(0.3)),
            ),
            child: Icon(Icons.receipt_long, color: maroonPrimary, size: 24),
          ),
          title: Text(
            'Pesanan #${order.id ?? 'N/A'}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: textDark,
              fontSize: 16,
              letterSpacing: 0.3,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.attach_money, size: 16, color: goldAccent),
                const SizedBox(width: 4),
                Text(
                  _formatIDRPrice(order.totalAmountIDR),
                  style: TextStyle(
                    color: maroonDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          trailing: Container(
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green, size: 24),
              onPressed: () => _deleteOrder(order.id!),
              tooltip: 'Tandai Selesai',
            ),
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: beigeLight.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 16, color: maroonPrimary),
                      const SizedBox(width: 8),
                      Text(
                        dateFormatter.format(order.orderDate),
                        style: TextStyle(
                          color: maroonPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 1,
                    color: beigePrimary,
                  ),
                  const SizedBox(height: 16),
                  ...items.map((item) => Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: beigePrimary),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: goldAccent.withOpacity(0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: Image.network(
                                  item.productImageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: beigePrimary,
                                      child: Icon(
                                        Icons.diamond_outlined,
                                        size: 30,
                                        color: maroonPrimary.withOpacity(0.5),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 2,
                                    style: TextStyle(
                                      color: textDark,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: beigePrimary,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'x${item.quantity}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: maroonPrimary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        _formatIDRPrice(item.productPriceIDR * item.quantity),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: maroonDark,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}