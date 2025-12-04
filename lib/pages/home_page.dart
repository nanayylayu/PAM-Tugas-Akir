import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:io';

import '../models/product_model.dart';
import '../models/store_model.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';
import 'detail_page.dart';
import 'login_page.dart';
import 'favorites_page.dart';
import 'profile_page.dart';
import 'cart_page.dart';
import 'orders_page.dart';

// Tema Warna Perhiasan Elegan
class JewelryColors {
  static const Color maroon = Color(0xFF5D1A1A); // Maroon gelap
  static const Color maroonDark = Color(0xFF3D0C0C); // Maroon sangat gelap
  static const Color beige = Color(0xFFF5E6D3); // Beige lembut
  static const Color beigeLight = Color(0xFFFFF8F0); // Beige terang
  static const Color gold = Color(0xFFD4AF37); // Emas
  static const Color goldLight = Color(0xFFFFD700); // Emas terang
  static const Color rose = Color(0xFFB76E79); // Rose gold
  }


// Enum untuk Mata Uang
enum Currency { IDR, USD, EUR, WON }

// Enum Zona Waktu
enum TimeZoneCategory { WIB, WITA, WIT, LONDON }

// Struktur jam operasional sederhana
class _OperatingHours {
  final int openHour; // 0-23
  final int closeHour; // 0-23 (exclusive)
  const _OperatingHours({required this.openHour, required this.closeHour});
}

class HomePage extends StatefulWidget {
  final int userId;
  final String username;

  const HomePage({super.key, required this.userId, required this.username});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ApiService _apiService = ApiService();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  // State Data Produk
  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  Map<String, double> _exchangeRates = {};
  Set<String> _categories = {'Semua'};

  // State Toko dan Kota
  List<Store> _allStores = [];
  Set<String> _availableCities = {};
  List<Store> _filteredStores = [];
  String? _selectedCity;
  Store? _selectedStore;

  Set<int> _favoriteProductIds = {};

  // State Kontrol
  bool _isLoading = true;
  Currency _selectedCurrency = Currency.IDR;
  String _currentQuery = '';
  String _selectedCategory = 'Semua';

  // Data user yang bisa berubah
  late String _currentUsername;
  String? _profileImagePath;
  String? _userEmail;

  // Controller untuk Search Bar
  final TextEditingController _searchController = TextEditingController();

  // ===== WAKTU REALTIME =====
  Timer? _clockTimer;
  final Map<TimeZoneCategory, DateTime> _zoneTimes = {
    TimeZoneCategory.WIB: DateTime.now().toUtc().add(const Duration(hours: 7)),
    TimeZoneCategory.WITA: DateTime.now().toUtc().add(const Duration(hours: 8)),
    TimeZoneCategory.WIT: DateTime.now().toUtc().add(const Duration(hours: 9)),
    TimeZoneCategory.LONDON: DateTime.now().toUtc(), // UTC
  };

  String _selectedCityTimeFormatted = '-';
  String _selectedCityZoneLabel = '-';
  String _storeStatus = '-';

  // ===== PAGINATION PRODUK =====
  static const int _productsPerPage = 10;
  int _currentPage = 0;

  int get _totalPages =>
      _filteredProducts.isEmpty ? 1 : (_filteredProducts.length / _productsPerPage).ceil();

  List<Product> _getCurrentPageProducts() {
    if (_filteredProducts.isEmpty) return [];
    final start = _currentPage * _productsPerPage;
    int end = start + _productsPerPage;
    if (end > _filteredProducts.length) end = _filteredProducts.length;
    if (start >= _filteredProducts.length) return [];
    return _filteredProducts.sublist(start, end);
  }

  @override
  void initState() {
    super.initState();
    _currentUsername = widget.username;
    _fetchInitialData();
    _loadUserProfileData();
    _startRealtimeClock();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // --- Muat Data Profil Tambahan ---
  Future<void> _loadUserProfileData() async {
    final user = await _dbHelper.getUserById(widget.userId);
    if (user != null) {
      setState(() {
        _profileImagePath = user.photoPath;
        _currentUsername = user.username;
        _userEmail = user.email;
      });
    }
  }

  // --- Callback Update Username/Profile ---
  void _updateUsername(String newUsername) {
    _loadUserProfileData();
  }

  // --- Navigasi ke Profil ---
  Future<void> _navigateToProfile() async {
    final currentUser = await _dbHelper.getUserById(widget.userId);

    if (currentUser != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ProfilePage(user: currentUser, onUserUpdate: _updateUsername),
        ),
      ).then((_) => _loadUserProfileData());
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat data pengguna.')),
        );
      }
    }
  }

  // --- Fungsi Fetch Data Awal ---
  Future<void> _fetchInitialData() async {
    String? loadMessage;

    setState(() {
      _isLoading = true;
    });

    try {
      final productsFuture = _apiService.fetchProducts();
      final ratesFuture = _apiService.fetchExchangeRates();
      final favoritesFuture = _dbHelper.getFavoriteProductIds();
      final storesFuture = _apiService.fetchStores();

      final products = await productsFuture;
      final rates = await ratesFuture;
      final favorites = await favoritesFuture;
      final stores = await storesFuture;

      loadMessage = products.isEmpty
          ? 'Katalog dimuat, namun kosong.'
          : 'Katalog berhasil dimuat.';

      final categories = products.map((p) => p.category).toSet();
      _categories = {'Semua', ...categories};

      final cities = stores.map((s) => s.city).toSet();

      setState(() {
        _allProducts = products;
        _exchangeRates = rates;
        _filteredProducts = products;
        _favoriteProductIds = favorites.toSet();
        _allStores = stores;
        _availableCities = cities;
        _currentPage = 0;

        if (_selectedCity != null) {
          _filteredStores =
              stores.where((s) => s.city == _selectedCity).toList();
          if (!_filteredStores.contains(_selectedStore)) {
            _selectedStore = null;
          }
        }

        _isLoading = false;
      });
    } catch (e) {
      loadMessage = 'Gagal memuat data: ${e.toString()}';

      setState(() {
        _isLoading = false;
      });
    } finally {
      if (mounted && loadMessage != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loadMessage)));
      }
    }
  }

  // --- Fungsi Filter Toko Berdasarkan Kota ---
  void _filterStoresByCity(String? city) {
    setState(() {
      _selectedCity = city;
      _selectedStore = null;

      if (city == null) {
        _filteredStores = [];
        _selectedCityTimeFormatted = '-';
        _selectedCityZoneLabel = '-';
        _storeStatus = '-';
      } else {
        _filteredStores =
            _allStores.where((store) => store.city == city).toList();
        _updateSelectedCityTimeAndStoreStatus();
      }
    });
  }

  // --- Fungsi Toggle Favorit ---
  void _toggleFavorite(Product product) async {
    final isCurrentlyFavorite = _favoriteProductIds.contains(product.id);

    await _dbHelper.toggleFavorite(product.id, !isCurrentlyFavorite);

    setState(() {
      if (!isCurrentlyFavorite) {
        _favoriteProductIds.add(product.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.name} ditambahkan ke Favorit!'),
            backgroundColor: JewelryColors.maroon,
          ),
        );
      } else {
        _favoriteProductIds.remove(product.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.name} dihapus dari Favorit.'),
            backgroundColor: JewelryColors.maroonDark,
          ),
        );
      }
    });
  }

  // --- Fungsi Filter & Search ---
  void _applyFilter() {
    setState(() {
      _filteredProducts = _allProducts.where((product) {
        final matchesSearch =
            product.name.toLowerCase().contains(_currentQuery) ||
                product.description.toLowerCase().contains(_currentQuery);
        final matchesCategory =
            _selectedCategory == 'Semua' ||
                product.category == _selectedCategory;

        return matchesSearch && matchesCategory;
      }).toList();

      _currentPage = 0;
    });
  }

  // --- Fungsi Konversi Harga ---
  String _convertPrice(double priceIDR) {
    if (_exchangeRates.isEmpty || _exchangeRates['IDR'] == null) {
      final f = priceIDR.toStringAsFixed(priceIDR >= 1000 ? 0 : 2);
      return 'Rp ${f.replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      )}';
    }

    double rateIDRtoUSD = 1.0 / _exchangeRates['IDR']!;
    double priceUSD = priceIDR * rateIDRtoUSD;

    double convertedPrice = priceUSD;
    String symbol;

    switch (_selectedCurrency) {
      case Currency.IDR:
        convertedPrice = priceIDR;
        symbol = 'Rp';
        break;
      case Currency.USD:
        convertedPrice = priceUSD;
        symbol = r'$';
        break;
      case Currency.EUR:
        convertedPrice = priceUSD * (_exchangeRates['EUR'] ?? 1.0);
        symbol = '€';
        break;
      case Currency.WON:
        convertedPrice = priceUSD * (_exchangeRates['WON'] ?? 1.0);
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

  // --- Fungsi Logout ---
  void _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    await prefs.remove('username');

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (Route<dynamic> route) => false,
    );
  }

  // --- Penanganan Navigasi Drawer ---
  void _onDrawerItemSelected(BuildContext context, String routeName) {
    if ((routeName == 'favorites' ||
            routeName == 'cart' ||
            routeName == 'orders') &&
        _selectedStore == null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih lokasi toko terlebih dahulu!'),
          backgroundColor: JewelryColors.maroon,
        ),
      );
      return;
    }

    Navigator.pop(context);

    if (routeName == 'home') {
      return;
    } else if (routeName == 'profile') {
      _navigateToProfile();
    } else if (routeName == 'favorites') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FavoritesPage(
            selectedCurrency: _selectedCurrency,
            exchangeRates: _exchangeRates,
            onFavoriteRemoved: _fetchInitialData,
            store: _selectedStore!,
          ),
        ),
      ).then((_) => _fetchInitialData());
    } else if (routeName == 'cart') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CartPage(
            selectedCurrency: _selectedCurrency,
            exchangeRates: _exchangeRates,
            userId: widget.userId,
            username: _currentUsername,
            onCartCheckout: () {},
          ),
        ),
      );
    } else if (routeName == 'orders') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OrdersPage(userId: widget.userId),
        ),
      );
    } else if (routeName == 'logout') {
      _logout();
    }
  }

  // =========================
  // ===== WAKTU REALTIME ====
  // =========================

  void _startRealtimeClock() {
    _updateAllZonesNow();
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateAllZonesNow();
      if (_selectedCity != null) {
        _updateSelectedCityTimeAndStoreStatus();
      }
    });
  }

  void _updateAllZonesNow() {
    final utc = DateTime.now().toUtc();
    setState(() {
      _zoneTimes[TimeZoneCategory.WIB] = utc.add(const Duration(hours: 7));
      _zoneTimes[TimeZoneCategory.WITA] = utc.add(const Duration(hours: 8));
      _zoneTimes[TimeZoneCategory.WIT] = utc.add(const Duration(hours: 9));
      _zoneTimes[TimeZoneCategory.LONDON] = utc;
    });
  }

  // Mapping zona waktu berdasarkan kota/provinsi dari API
  TimeZoneCategory _getTimeZoneForCityOrProvince(String name) {
    final s = name.toLowerCase();

    // WIB: DKI Jakarta, Jawa Timur, Jawa Barat, Sumatera Utara
    const wibKeywords = [
      'dki jakarta',
      'jawa timur',
      'jawa barat',
      'sumatera utara',
    ];
    const wibCities = [
      'jakarta',
      'surabaya',
      'bandung',
      'medan',
    ];

    // WITA: Bali / Denpasar
    const witaKeywords = [
      'bali',
    ];
    const witaCities = [
      'denpasar',
    ];

    // WIT: belum ada di API saat ini
    const witKeywords = <String>[];
    const witCities = <String>[];

    // London
    const londonKeywords = [
      'london',
    ];
    const londonCities = [
      'london',
    ];

    if (wibKeywords.any((k) => s.contains(k)) ||
        wibCities.any((k) => s.contains(k))) {
      return TimeZoneCategory.WIB;
    }
    if (witaKeywords.any((k) => s.contains(k)) ||
        witaCities.any((k) => s.contains(k))) {
      return TimeZoneCategory.WITA;
    }
    if (witKeywords.any((k) => s.contains(k)) ||
        witCities.any((k) => s.contains(k))) {
      return TimeZoneCategory.WIT;
    }
    if (londonKeywords.any((k) => s.contains(k)) ||
        londonCities.any((k) => s.contains(k))) {
      return TimeZoneCategory.LONDON;
    }

    // Default mayoritas Indonesia → WIB
    return TimeZoneCategory.WIB;
  }

  String _fmt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  _OperatingHours _getOperatingHoursForStore(Store? store) {
    return const _OperatingHours(openHour: 8, closeHour: 21);
  }

  void _updateSelectedCityTimeAndStoreStatus() {
    if (_selectedCity == null) {
      setState(() {
        _selectedCityTimeFormatted = '-';
        _selectedCityZoneLabel = '-';
        _storeStatus = '-';
      });
      return;
    }

    final tzCat = _getTimeZoneForCityOrProvince(_selectedCity!);
    final nowLocal = _zoneTimes[tzCat] ?? DateTime.now().toUtc();
    final hours = _getOperatingHoursForStore(_selectedStore);

    final isOpen =
        nowLocal.hour >= hours.openHour && nowLocal.hour < hours.closeHour;
    final zoneLabel = switch (tzCat) {
      TimeZoneCategory.WIB => 'WIB',
      TimeZoneCategory.WITA => 'WITA',
      TimeZoneCategory.WIT => 'WIT',
      TimeZoneCategory.LONDON => 'LONDON',
    };

    setState(() {
      _selectedCityTimeFormatted = '${_fmt(nowLocal)} ($zoneLabel)';
      _selectedCityZoneLabel = zoneLabel;
      _storeStatus = isOpen ? 'Buka' : 'Tutup';
    });
  }

  @override
  Widget build(BuildContext context) {
    // Avatar Drawer
    Widget avatarWidget;
    if (_profileImagePath != null && File(_profileImagePath!).existsSync()) {
      avatarWidget = CircleAvatar(
        radius: 40,
        backgroundColor: JewelryColors.gold,
        child: CircleAvatar(
          radius: 37,
          backgroundImage: FileImage(File(_profileImagePath!)),
        ),
      );
    } else {
      avatarWidget = CircleAvatar(
        radius: 40,
        backgroundColor: JewelryColors.gold,
        child: CircleAvatar(
          radius: 37,
          backgroundColor: JewelryColors.beige,
          child: Icon(Icons.person, size: 45, color: JewelryColors.maroon),
        ),
      );
    }

    return Scaffold(
      backgroundColor: JewelryColors.beigeLight,
      drawer: Drawer(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [JewelryColors.maroonDark, JewelryColors.maroon],
            ),
          ),
          child: ListView(
            padding: EdgeInsets.zero,
            children: <Widget>[
              UserAccountsDrawerHeader(
                accountName: Text(
                  _currentUsername,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: JewelryColors.beigeLight,
                    letterSpacing: 1.2,
                  ),
                ),
                accountEmail: Text(
                  _userEmail ?? 'Selamat datang!',
                  style: const TextStyle(color: JewelryColors.beige),
                ),
                currentAccountPicture: avatarWidget,
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                ),
                onDetailsPressed: () => _onDrawerItemSelected(context, 'profile'),
              ),
              _buildDrawerItem(Icons.home_rounded, 'Katalog Utama', 'home'),
              _buildDrawerItem(Icons.account_circle_rounded, 'Profil Saya', 'profile'),
              _buildDrawerItem(Icons.favorite_rounded, 'Favorit', 'favorites'),
              _buildDrawerItem(Icons.shopping_cart_rounded, 'Keranjang', 'cart'),
              _buildDrawerItem(Icons.receipt_long_rounded, 'Catatan Pesanan', 'orders'),
              const Divider(color: JewelryColors.beige, thickness: 1, height: 30),
              _buildDrawerItem(Icons.logout_rounded, 'Logout', 'logout', isLogout: true),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.diamond, color: JewelryColors.gold, size: 28),
            const SizedBox(width: 8),
            const Text(
              'Koleksi Perhiasan',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 22,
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
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: JewelryColors.gold.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: PopupMenuButton<Currency>(
              initialValue: _selectedCurrency,
              onSelected: (Currency newCurrency) {
                setState(() {
                  _selectedCurrency = newCurrency;
                });
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<Currency>>[
                const PopupMenuItem<Currency>(
                  value: Currency.IDR,
                  child: Text('IDR (Rupiah)'),
                ),
                const PopupMenuItem<Currency>(
                  value: Currency.USD,
                  child: Text('USD (Dollar)'),
                ),
                const PopupMenuItem<Currency>(
                  value: Currency.EUR,
                  child: Text('EUR (Euro)'),
                ),
                const PopupMenuItem<Currency>(
                  value: Currency.WON,
                  child: Text('WON (₩)'),
                ),
              ],
              icon: const Icon(Icons.monetization_on_rounded, color: JewelryColors.gold),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter, Zona Waktu, dan Search Bar
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [JewelryColors.maroon.withOpacity(0.1), Colors.transparent],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  if (_isLoading)
                    const LinearProgressIndicator(
                      color: JewelryColors.gold,
                      backgroundColor: JewelryColors.beige,
                    ),

                  // Bar zona waktu (scroll horizontal)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      color: JewelryColors.beige,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: _buildZoneTimeScroll(),
                      ),
                    ),
                  ),

                  // Dropdown Pilihan Kota
                  if (!_isLoading && _availableCities.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: JewelryColors.maroon.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: DropdownButtonFormField<String>(
                          value: _selectedCity,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: JewelryColors.maroon.withOpacity(0.3)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: JewelryColors.maroon.withOpacity(0.3)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(color: JewelryColors.gold, width: 2),
                            ),
                            labelText: 'Pilih Kota',
                            labelStyle: const TextStyle(color: JewelryColors.maroon),
                            prefixIcon: const Icon(
                              Icons.location_city_rounded,
                              color: JewelryColors.gold,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 15,
                            ),
                          ),
                          items: () {
                            final cityList = _availableCities.toList()..sort();
                            return cityList
                                .map(
                                  (city) => DropdownMenuItem<String>(
                                    value: city,
                                    child: Text(
                                      city,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: JewelryColors.maroonDark,
                                      ),
                                    ),
                                  ),
                                )
                                .toList();
                          }(),
                          onChanged: _filterStoresByCity,
                        ),
                      ),
                    ),

                  // Kartu info waktu & status kota terpilih
                  if (_selectedCity != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              JewelryColors.maroon.withOpacity(0.8),
                              JewelryColors.maroonDark.withOpacity(0.9),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: JewelryColors.maroon.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: JewelryColors.gold.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.schedule_rounded,
                                  size: 32,
                                  color: JewelryColors.beigeLight,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Zona: $_selectedCityZoneLabel',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: JewelryColors.beige,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _selectedCityTimeFormatted,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: JewelryColors.beigeLight,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _storeStatus == 'Buka'
                                      ? Colors.green.withOpacity(0.3)
                                      : Colors.red.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _storeStatus == 'Buka'
                                        ? Colors.greenAccent
                                        : Colors.redAccent,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      _storeStatus == 'Buka'
                                          ? Icons.store_rounded
                                          : Icons.store_mall_directory_outlined,
                                      color: _storeStatus == 'Buka'
                                          ? Colors.greenAccent
                                          : Colors.redAccent,
                                      size: 28,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _storeStatus,
                                      style: TextStyle(
                                        color: _storeStatus == 'Buka'
                                            ? Colors.greenAccent
                                            : Colors.redAccent,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Dropdown Pilihan Toko
                  if (_selectedCity != null && _filteredStores.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: JewelryColors.maroon.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: DropdownButtonFormField<Store>(
                          isExpanded: true,
                          value: _selectedStore,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: JewelryColors.maroon.withOpacity(0.3)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: JewelryColors.maroon.withOpacity(0.3)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(color: JewelryColors.gold, width: 2),
                            ),
                            labelText: 'Pilih Toko di ${_selectedCity ?? ''}',
                            labelStyle: const TextStyle(color: JewelryColors.maroon),
                            prefixIcon: const Icon(
                              Icons.store_rounded,
                              color: JewelryColors.gold,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 15,
                            ),
                          ),
                          items: _filteredStores.map((Store store) {
                            final hours = _getOperatingHoursForStore(store);
                            final range =
                                '${hours.openHour.toString().padLeft(2, '0')}:00'
                                ' - ${hours.closeHour.toString().padLeft(2, '0')}:00';
                            return DropdownMenuItem<Store>(
                              value: store,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${store.name} - ${store.city}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: JewelryColors.maroonDark,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    range,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: JewelryColors.rose,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (Store? newStore) {
                            setState(() {
                              _selectedStore = newStore;
                              _updateSelectedCityTimeAndStoreStatus();
                            });
                          },
                          validator: (value) =>
                              value == null ? 'Pilih toko untuk melanjutkan' : null,
                        ),
                      ),
                    ),

                  // Search
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: JewelryColors.maroon.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: JewelryColors.maroonDark),
                        decoration: InputDecoration(
                          hintText: 'Cari Produk (nama/deskripsi)...',
                          hintStyle: TextStyle(color: JewelryColors.maroon.withOpacity(0.5)),
                          prefixIcon: const Icon(Icons.search_rounded, color: JewelryColors.gold),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide(color: JewelryColors.maroon.withOpacity(0.3)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide(color: JewelryColors.maroon.withOpacity(0.3)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: const BorderSide(color: JewelryColors.gold, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 15,
                            horizontal: 15,
                          ),
                        ),
                        onChanged: (value) {
                          _currentQuery = value.toLowerCase();
                          _applyFilter();
                        },
                      ),
                    ),
                  ),

                  // Filter Kategori
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: JewelryColors.maroon.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(color: JewelryColors.maroon.withOpacity(0.3)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(color: JewelryColors.maroon.withOpacity(0.3)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(color: JewelryColors.gold, width: 2),
                        ),
                        labelText: 'Filter Kategori',
                        labelStyle: const TextStyle(color: JewelryColors.maroon),
                        prefixIcon: const Icon(Icons.category_rounded, color: JewelryColors.gold),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 15,
                        ),
                      ),
                      items: _categories.map((String category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(
                            category,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: JewelryColors.maroonDark,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setState(() {
                            _selectedCategory = newValue;
                            _applyFilter();
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Katalog Produk + Pagination
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: JewelryColors.gold),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: _filteredProducts.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.diamond_outlined,
                                      size: 80,
                                      color: JewelryColors.maroon.withOpacity(0.3),
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Produk tidak ditemukan.',
                                      style: TextStyle(
                                        color: JewelryColors.maroon,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.all(12),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 0.68,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: _getCurrentPageProducts().length,
                                itemBuilder: (context, index) {
                                  final pageProducts =
                                      _getCurrentPageProducts();
                                  final product = pageProducts[index];
                                  return _buildProductCard(context, product);
                                },
                              ),
                      ),
                      if (_filteredProducts.length > _productsPerPage)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: JewelryColors.beige,
                            boxShadow: [
                              BoxShadow(
                                color: JewelryColors.maroon.withOpacity(0.1),
                                blurRadius: 6,
                                offset: const Offset(0, -2),
                              ),
                            ],
                          ),
                          child: _buildPaginationControls(),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ===== UI HELPER: Drawer Item =====
  Widget _buildDrawerItem(IconData icon, String title, String route, {bool isLogout = false}) {
    return ListTile(
      leading: Icon(
        icon,
        color: isLogout ? Colors.redAccent : JewelryColors.gold,
        size: 26,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: JewelryColors.beigeLight,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      onTap: () => _onDrawerItemSelected(context, route),
      hoverColor: JewelryColors.gold.withOpacity(0.1),
    );
  }

  // ===== UI HELPER: Zona Waktu & Pagination & Card Produk =====

  Widget _buildZoneTimeScroll() {
    final zones = [
      TimeZoneCategory.WIB,
      TimeZoneCategory.WITA,
      TimeZoneCategory.WIT,
      TimeZoneCategory.LONDON,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: zones.map((zone) {
          final label = switch (zone) {
            TimeZoneCategory.WIB => 'WIB',
            TimeZoneCategory.WITA => 'WITA',
            TimeZoneCategory.WIT => 'WIT',
            TimeZoneCategory.LONDON => 'London',
          };
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: _buildZoneTimePill(label, _zoneTimes[zone]),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildZoneTimePill(String label, DateTime? dt) {
    final time = dt == null ? '-' : _fmt(dt);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [JewelryColors.maroon.withOpacity(0.7), JewelryColors.maroonDark],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: JewelryColors.gold, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: JewelryColors.maroon.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.access_time_rounded, size: 18, color: JewelryColors.gold),
          const SizedBox(width: 8),
          Text(
            '$label  $time',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: JewelryColors.beigeLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _currentPage > 0
                  ? [JewelryColors.maroon, JewelryColors.maroonDark]
                  : [Colors.grey.shade300, Colors.grey.shade400],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: IconButton(
            onPressed: _currentPage > 0
                ? () {
                    setState(() {
                      _currentPage--;
                    });
                  }
                : null,
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: JewelryColors.maroonDark,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: JewelryColors.gold, width: 2),
          ),
          child: Text(
            'Halaman ${_currentPage + 1} dari $_totalPages',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: JewelryColors.beigeLight,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _currentPage < _totalPages - 1
                  ? [JewelryColors.maroon, JewelryColors.maroonDark]
                  : [Colors.grey.shade300, Colors.grey.shade400],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: IconButton(
            onPressed: _currentPage < _totalPages - 1
                ? () {
                    setState(() {
                      _currentPage++;
                    });
                  }
                : null,
            icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(BuildContext context, Product product) {
    return InkWell(
      onTap: () {
        if (_selectedStore != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DetailPage(
                product: product,
                selectedCurrency: _selectedCurrency,
                exchangeRates: _exchangeRates,
                store: _selectedStore!,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Pilih lokasi toko di atas untuk melihat detail produk.',
              ),
              backgroundColor: JewelryColors.maroon,
            ),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: JewelryColors.maroon.withOpacity(0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: JewelryColors.beige,
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Produk dengan Gradient Overlay
            Expanded(
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(18),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: JewelryColors.beige,
                        child: Icon(
                          Icons.diamond_outlined,
                          size: 60,
                          color: JewelryColors.maroon.withOpacity(0.3),
                        ),
                      ),
                    ),
                  ),
                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(18),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          JewelryColors.maroonDark.withOpacity(0.1),
                        ],
                      ),
                    ),
                  ),
                  // Tombol Favorit
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: Icon(
                          _favoriteProductIds.contains(product.id)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: _favoriteProductIds.contains(product.id)
                              ? Colors.red.shade700
                              : JewelryColors.maroon,
                        ),
                        onPressed: () => _toggleFavorite(product),
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Info Produk
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama Produk
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: JewelryColors.maroonDark,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  // Kategori
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [JewelryColors.beige, JewelryColors.beigeLight],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: JewelryColors.gold.withOpacity(0.5)),
                    ),
                    child: Text(
                      product.category,
                      style: const TextStyle(
                        color: JewelryColors.maroon,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Harga dengan background
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [JewelryColors.maroonDark, JewelryColors.maroon],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _convertPrice(product.priceIDR),
                      style: const TextStyle(
                        color: JewelryColors.gold,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 0.5,
                      ),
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
  }