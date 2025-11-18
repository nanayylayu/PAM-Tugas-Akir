// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/product_model.dart';
import '../models/store_model.dart';
import '../models/cart_item_model.dart';
import '../services/database_helper.dart';
import 'home_page.dart';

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

class _DetailPageState extends State<DetailPage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  @override
  void initState() {
    super.initState();
  }

  // --- Fungsi Launch Map (berdasarkan URL dari API) ---
  Future<void> _launchMap() async {
    final store = widget.store;

    if (store.mapsUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Link Google Maps toko tidak tersedia.')),
        );
      }
      return;
    }

    final uri = Uri.tryParse(store.mapsUrl);

    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('URL Maps tidak valid.')),
        );
      }
      return;
    }

    try {
      bool launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Gagal membuka Google Maps. Pastikan aplikasi Maps terinstal.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Terjadi error saat membuka Maps: ${e.toString()}'),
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text('Tambahkan ${product.name}'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              final totalHarga = _convertPrice(product.priceIDR * quantity);

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Harga per unit: ${_convertPrice(product.priceIDR)}',
                    style: const TextStyle(color: Colors.blueGrey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total Sementara: $totalHarga',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.red,
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          color: Colors.amber,
                        ),
                        onPressed: () {
                          if (quantity > 1) {
                            setState(() {
                              quantity--;
                            });
                          }
                        },
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          quantity.toString(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add_circle_outline,
                          color: Colors.amber,
                        ),
                        onPressed: () {
                          setState(() {
                            quantity++;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'BATAL',
                style: TextStyle(
                  color: Colors.blueGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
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
                      content: Text(
                          '$quantity x ${product.name} ditambahkan ke keranjang.'),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
              child: const Text(
                'TAMBAH',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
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
      appBar: AppBar(
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.amber[700],
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Produk
            Container(
              height: 300,
              width: double.infinity,
              color: Colors.white,
              child: Image.network(
                product.imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.broken_image,
                  size: 80,
                  color: Colors.grey[400],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama & Harga
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    priceDisplay,
                    style: const TextStyle(
                      fontSize: 32,
                      color: Color(0xFFC62828),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Divider(height: 30, thickness: 1.5),

                  // Detail Toko
                  const Text(
                    'Informasi Toko',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Toko:', store.name),
                      _buildInfoRow(
                        'Lokasi:',
                        '${store.address}, ${store.city}, ${store.province}',
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _launchMap,
                        icon: const Icon(Icons.map, size: 20),
                        label: const Text(
                          'Lihat Lokasi di Peta',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueGrey,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 30, thickness: 1.5),

                  // Deskripsi
                  const Text(
                    'Deskripsi Produk',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    product.description,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Tombol Aksi: Tambah ke Keranjang
                  ElevatedButton.icon(
                    onPressed: _addToCart,
                    icon: const Icon(Icons.shopping_cart),
                    label: const Text(
                      'TAMBAH KE KERANJANG',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper untuk baris info
  Widget _buildInfoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}
