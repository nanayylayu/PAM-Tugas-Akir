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
          const SnackBar(content: Text('Gagal memuat riwayat pesanan.')),
        );
      }
    }
  }

  Future<void> _deleteOrder(int orderId) async {
    await _dbHelper.deleteOrder(orderId);
    _loadOrderHistory();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan ditandai selesai dan dihapus.')),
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
      appBar: AppBar(
        title: const Text('Catatan Pemesanan', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.amber[700],
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : _orderHistory.isEmpty
              ? const Center(child: Text('Belum ada riwayat pemesanan.', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _orderHistory.length,
                  itemBuilder: (context, index) {
                    final order = _orderHistory[index];
                    return _buildOrderCard(order);
                  },
                ),
    );
  }

  Widget _buildOrderCard(OrderNote order) {
    final items = _parseItemsJson(order.itemsJson);
    final dateFormatter = DateFormat('dd MMM yyyy, HH:mm');

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(Icons.receipt_long, color: Colors.teal[600]),
        title: Text('Pesanan #${order.id ?? 'N/A'}',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
        subtitle: Text('Total: ${_formatIDRPrice(order.totalAmountIDR)}',
            style: const TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.w700)),
        trailing: IconButton(
          icon: const Icon(Icons.check_circle_outline, color: Colors.green),
          onPressed: () => _deleteOrder(order.id!),
          tooltip: 'Tandai Selesai & Hapus',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Waktu Pemesanan: ${dateFormatter.format(order.orderDate)}',
                  style: const TextStyle(color: Colors.blueGrey),
                ),
                const Divider(),
                ...items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              image: DecorationImage(
                                image: NetworkImage(item.productImageUrl),
                                fit: BoxFit.cover,
                                onError: (o, s) =>
                                    const Icon(Icons.broken_image, size: 30, color: Colors.grey),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(item.productName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.black87)),
                          ),
                          Text('x${item.quantity}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, color: Colors.blueGrey)),
                          const SizedBox(width: 8),
                          Text(_formatIDRPrice(item.productPriceIDR * item.quantity),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
