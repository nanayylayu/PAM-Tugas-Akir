// ignore_for_file: unused_import

import 'dart:convert';

class OrderNote {
  final int? id; // ID pesanan
  final double totalAmountIDR;
  final String itemsJson; // Menyimpan detail keranjang dalam format JSON string
  final DateTime orderDate;

  OrderNote({
    this.id,
    required this.totalAmountIDR,
    required this.itemsJson,
    required this.orderDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'total_amount_idr': totalAmountIDR,
      'items_json': itemsJson,
      'order_date': orderDate.millisecondsSinceEpoch,
    };
  }

  factory OrderNote.fromMap(Map<String, dynamic> map) {
    return OrderNote(
      id: map['id'],
      totalAmountIDR: (map['total_amount_idr'] as num).toDouble(),
      itemsJson: map['items_json'] as String,
      orderDate: DateTime.fromMillisecondsSinceEpoch(map['order_date'] as int),
    );
  }
}
