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
          SnackBar(content: Text('${product.name} ditambahkan ke Favorit!')),
        );
      } else {
        _favoriteProductIds.remove(product.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${product.name} dihapus dari Favorit.')),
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
        const SnackBar(content: Text('Pilih lokasi toko terlebih dahulu!')),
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
        radius: 35,
        backgroundImage: FileImage(File(_profileImagePath!)),
      );
    } else {
      avatarWidget = CircleAvatar(
        radius: 35,
        backgroundColor: Colors.white,
        child: Icon(Icons.person, size: 40, color: Colors.amber[700]),
      );
    }

    return Scaffold(
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            UserAccountsDrawerHeader(
              accountName: Text(
                _currentUsername,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              accountEmail: Text(_userEmail ?? 'Selamat datang!'),
              currentAccountPicture: avatarWidget,
              decoration: BoxDecoration(color: Colors.amber[700]),
              onDetailsPressed: () => _onDrawerItemSelected(context, 'profile'),
            ),
            ListTile(
              leading: const Icon(Icons.home, color: Colors.amber),
              title: const Text('Katalog Utama'),
              onTap: () => _onDrawerItemSelected(context, 'home'),
            ),
            ListTile(
              leading: const Icon(Icons.account_circle, color: Colors.blueGrey),
              title: const Text('Profil Saya'),
              onTap: () => _onDrawerItemSelected(context, 'profile'),
            ),
            ListTile(
              leading: const Icon(Icons.favorite, color: Colors.pink),
              title: const Text('Favorit'),
              onTap: () => _onDrawerItemSelected(context, 'favorites'),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart, color: Colors.green),
              title: const Text('Keranjang'),
              onTap: () => _onDrawerItemSelected(context, 'cart'),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long, color: Colors.teal),
              title: const Text('Catatan Pesanan'),
              onTap: () => _onDrawerItemSelected(context, 'orders'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout'),
              onTap: () => _onDrawerItemSelected(context, 'logout'),
            ),
          ],
        ),
      ),
      appBar: AppBar(
        title: const Text(
          'Katalog Perhiasan',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.amber[700],
        elevation: 0,
        actions: [
          PopupMenuButton<Currency>(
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
            icon: const Icon(Icons.monetization_on),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter, Zona Waktu, dan Search Bar
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                if (_isLoading)
                  const LinearProgressIndicator(color: Colors.amber),

                // Bar zona waktu (scroll horizontal) - WIB, WITA, WIT, London
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: _buildZoneTimeScroll(),
                    ),
                  ),
                ),

                // Dropdown Pilihan Kota
                if (!_isLoading && _availableCities.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: DropdownButtonFormField<String>(
                      value: _selectedCity,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                        ),
                        labelText: 'Pilih Kota',
                        prefixIcon: Icon(
                          Icons.location_city,
                          color: Colors.amber,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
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
                                      fontWeight: FontWeight.w500),
                                ),
                              ),
                            )
                            .toList();
                      }(),
                      onChanged: _filterStoresByCity,
                    ),
                  ),

                // Kartu info waktu & status kota terpilih
                if (_selectedCity != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Card(
                      color: Colors.amber[50],
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.schedule,
                              size: 28,
                              color: Colors.black87,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Zona: $_selectedCityZoneLabel',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Waktu Sekarang: $_selectedCityTimeFormatted',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              children: [
                                Icon(
                                  _storeStatus == 'Buka'
                                      ? Icons.store
                                      : Icons.store_mall_directory_outlined,
                                  color: _storeStatus == 'Buka'
                                      ? Colors.green
                                      : Colors.red,
                                  size: 28,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _storeStatus,
                                  style: TextStyle(
                                    color: _storeStatus == 'Buka'
                                        ? Colors.green[800]
                                        : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Dropdown Pilihan Toko
                if (_selectedCity != null && _filteredStores.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: DropdownButtonFormField<Store>(
                      isExpanded: true,
                      value: _selectedStore,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                        ),
                        labelText: 'Pilih Toko di ${_selectedCity ?? ''}',
                        prefixIcon: const Icon(
                          Icons.store,
                          color: Colors.amber,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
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
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                range,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                  fontStyle: FontStyle.italic,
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

                // Search
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari Produk (nama/deskripsi)...',
                      prefixIcon: const Icon(Icons.search, color: Colors.amber),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 15,
                        horizontal: 10,
                      ),
                    ),
                    onChanged: (value) {
                      _currentQuery = value.toLowerCase();
                      _applyFilter();
                    },
                  ),
                ),

                // Filter Kategori
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    labelText: 'Filter Kategori',
                    prefixIcon: Icon(Icons.category, color: Colors.amber),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 15,
                    ),
                  ),
                  items: _categories.map((String category) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(
                        category,
                        style: const TextStyle(fontWeight: FontWeight.w500),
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
              ],
            ),
          ),

          // Katalog Produk + Pagination
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.amber),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: _filteredProducts.isEmpty
                            ? const Center(
                                child: Text(
                                  'Produk tidak ditemukan.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.all(8),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 0.7,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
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
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber),
      ),
      child: Row(
        children: [
          const Icon(Icons.access_time, size: 16),
          const SizedBox(width: 6),
          Text(
            '$label  $time',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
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
        IconButton(
          onPressed: _currentPage > 0
              ? () {
                  setState(() {
                    _currentPage--;
                  });
                }
              : null,
          icon: const Icon(Icons.arrow_back),
        ),
        Text(
          'Halaman ${_currentPage + 1} dari $_totalPages',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        IconButton(
          onPressed: _currentPage < _totalPages - 1
              ? () {
                  setState(() {
                    _currentPage++;
                  });
                }
              : null,
          icon: const Icon(Icons.arrow_forward),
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
            ),
          );
        }
      },
      child: Card(
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar Produk
              Expanded(
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.broken_image,
                        size: 50,
                        color: Colors.grey[400],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Nama Produk
              Text(
                product.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              // Kategori
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  product.category,
                  style: TextStyle(
                    color: Colors.amber[800],
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // Harga
              Text(
                _convertPrice(product.priceIDR),
                style: const TextStyle(
                  color: Color(0xFFC62828),
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              // Tombol Favorit
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  icon: Icon(
                    _favoriteProductIds.contains(product.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: _favoriteProductIds.contains(product.id)
                        ? Colors.red
                        : Colors.grey[400],
                  ),
                  onPressed: () => _toggleFavorite(product),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
