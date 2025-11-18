// lib/services/api_service.dart
// ignore_for_file: constant_identifier_names

import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/product_model.dart';
import '../models/store_model.dart';
import 'database_helper.dart';

class ApiService {
  // URL API
  final String _productApiUrl =
      'https://gist.githubusercontent.com/nanayylayu/ce3ae7ab8fef97c767f69abd6bc9a3ea/raw/182058877006aa5d057c0977fb60c5405691c543/gistfile1.txt';

  final String _storeApiUrl =
      'https://gist.githubusercontent.com/nanayylayu/40aed9f9e1877a29507dd75fa7e488f6/raw/5fbb302682424d07cbe30dc7788196cfc0877079/gistfile1.txt';

  final String _exchangeRateApiUrl =
      'https://v6.exchangerate-api.com/v6/b76630b7e9b32b445b024768/latest/USD';

  final DatabaseHelper _dbHelper = DatabaseHelper();

  static const int CACHE_DURATION_HOURS = 1;

  // =========================
  // ====== PRODUK API =======
  // =========================

  Future<List<Product>> fetchProducts() async {
    final cachedData = await _dbHelper.getProductsCache();

    // pakai cache jika masih valid (< 1 jam)
    if (cachedData != null) {
      final cacheTimestamp = cachedData['timestamp'] as int;
      final now = DateTime.now().millisecondsSinceEpoch;
      final expirationTime =
          cacheTimestamp + (CACHE_DURATION_HOURS * 60 * 60 * 1000);

      if (now < expirationTime) {
        final dynamic decoded = json.decode(cachedData['json_data']);
        if (decoded is List) {
          return decoded
              .map<Product>(
                  (e) => Product.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    }

    try {
      final response = await http.get(Uri.parse(_productApiUrl));

      if (response.statusCode == 200) {
        // simpan ke cache
        await _dbHelper.saveProductsCache(response.body);

        final dynamic decoded = json.decode(response.body);

        if (decoded is List) {
          return decoded
              .map<Product>(
                  (e) => Product.fromJson(e as Map<String, dynamic>))
              .toList();
        } else {
          throw Exception(
              'Format API Produk tidak valid: root harus berupa List.');
        }
      } else {
        throw Exception(
            'Gagal mengambil data produk dari API (status ${response.statusCode})');
      }
    } catch (e) {
      // kalau gagal (misal offline) dan ada cache, pakai cache walau sudah kadaluarsa
      if (cachedData != null) {
        final dynamic decoded = json.decode(cachedData['json_data']);
        if (decoded is List) {
          return decoded
              .map<Product>(
                  (e) => Product.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
      throw Exception('Gagal memuat data. Periksa koneksi internet. ($e)');
    }
  }

  // =======================
  // ====== TOKO API =======
  // =======================

  Future<List<Store>> fetchStores() async {
    final response = await http.get(Uri.parse(_storeApiUrl));

    if (response.statusCode == 200) {
      final dynamic decoded = json.decode(response.body);

      // *** BAGIAN YANG DIPERBAIKI ***
      // API kamu mengembalikan LIST langsung: [ {...}, {...} ]
      if (decoded is List) {
        return decoded
            .map<Store>((e) => Store.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      // fallback kalau suatu saat API diubah jadi { "data": [ ... ] }
      if (decoded is Map && decoded['data'] is List) {
        final list = decoded['data'] as List;
        return list
            .map<Store>((e) => Store.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      throw Exception(
          'Format API Toko tidak valid: root harus List atau Map dengan key "data".');
    } else {
      throw Exception(
          'Gagal mengambil data toko (status ${response.statusCode})');
    }
  }

  // ============================
  // ====== EXCHANGE RATES ======
  // ============================

  Future<Map<String, double>> fetchExchangeRates() async {
    final response = await http.get(Uri.parse(_exchangeRateApiUrl));

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = json.decode(response.body);
      final Map<String, dynamic> rates = jsonResponse['conversion_rates'];

      return {
        'USD': 1.0,
        'IDR': (rates['IDR'] as num?)?.toDouble() ?? 0.0,
        'EUR': (rates['EUR'] as num?)?.toDouble() ?? 0.0,
        'WON': (rates['KRW'] as num?)?.toDouble() ?? 0.0,
      };
    } else {
      throw Exception(
          'Gagal mengambil data kurs (status ${response.statusCode})');
    }
  }
}
