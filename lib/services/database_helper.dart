// ignore_for_file: unused_import

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'package:bcrypt/bcrypt.dart'; // Digunakan untuk hashing
import '../models/user_model.dart';
import '../models/cart_item_model.dart'; 
import '../models/order_note_model.dart'; 

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    String path = join(await getDatabasesPath(), 'jewelry_catalog.db');
    return await openDatabase(
      path,
      version: 5, // Versi terakhir
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  void _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE favorites (
          product_id INTEGER PRIMARY KEY,
          is_favorite INTEGER DEFAULT 1
        )
      ''');
    }
    
    if (oldVersion < 3) { 
      await db.execute('''
        CREATE TABLE products_cache (
          id INTEGER PRIMARY KEY,
          json_data TEXT,
          timestamp INTEGER
        )
      ''');
    }

    if (oldVersion < 4) {
      // Menambahkan field baru ke tabel users
      await db.execute('ALTER TABLE users ADD COLUMN photo_path TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN phone_number TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN message TEXT');
    }
    
    if (oldVersion < 5) {
      // Menambahkan tabel cart dan orders
      await db.execute('''
        CREATE TABLE cart (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          product_id INTEGER UNIQUE,
          product_name TEXT,
          price_idr REAL,
          image_url TEXT,
          quantity INTEGER
        )
      ''');
      await db.execute('''
        CREATE TABLE orders (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          total_amount_idr REAL,
          items_json TEXT,
          order_date INTEGER
        )
      ''');
    }
  }

  void _onCreate(Database db, int version) async {
    // Tabel users (v4)
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT,
        email TEXT UNIQUE,
        password TEXT,
        photo_path TEXT,
        phone_number TEXT,
        message TEXT
      )
    ''');
    
    // TABEL favorites (v2)
    await db.execute('''
      CREATE TABLE favorites (
        product_id INTEGER PRIMARY KEY,
        is_favorite INTEGER DEFAULT 1
      )
    ''');

    // TABEL products_cache (v3)
    await db.execute('''
      CREATE TABLE products_cache (
        id INTEGER PRIMARY KEY,
        json_data TEXT,
        timestamp INTEGER
      )
    ''');

    // TABEL cart (v5)
    await db.execute('''
      CREATE TABLE cart (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER UNIQUE,
        product_name TEXT,
        price_idr REAL,
        image_url TEXT,
        quantity INTEGER
      )
    ''');

    // TABEL orders (v5)
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        total_amount_idr REAL,
        items_json TEXT,
        order_date INTEGER
      )
    ''');
  }

  // --- Operasi CRUD User ---
  
  // REGISTER: Gunakan BCrypt untuk Hashing Password
  Future<int> registerUser(User user) async {
    Database db = await database;
    // Menggunakan gensalt() dari library bcrypt_library
    final hashedPassword = BCrypt.hashpw(user.password, BCrypt.gensalt());
    
    final map = user.toMap();
    map['password'] = hashedPassword; 

    return await db.insert('users', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // LOGIN: Gunakan BCrypt untuk Memverifikasi Password
  Future<User?> login(String email, String password) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );

    if (maps.isNotEmpty) {
      final userMap = maps.first;
      final storedHash = userMap['password'] as String;
      
      if (BCrypt.checkpw(password, storedHash)) {
        return User.fromMap(userMap);
      }
    }
    return null;
  }
  
  // PERBAIKAN: Fungsi getUserByEmail yang hilang
  Future<User?> getUserByEmail(String email) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );

    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }
  
  Future<User?> getUserById(int id) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateUser(User user, {bool hashPassword = false}) async {
    final db = await database;
    final map = user.toMap();

    if (hashPassword) {
        final hashedPassword = BCrypt.hashpw(user.password, BCrypt.gensalt());
        map['password'] = hashedPassword;
    }
    
    return await db.update(
      'users',
      map,
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // --- OPERASI FAVORIT ---
  Future<List<int>> getFavoriteProductIds() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('favorites', columns: ['product_id']);
    return List.generate(maps.length, (i) => maps[i]['product_id'] as int);
  }

  Future<void> toggleFavorite(int productId, bool isFavorite) async {
    final db = await database;
    if (isFavorite) { await db.insert('favorites', {'product_id': productId, 'is_favorite': 1}, conflictAlgorithm: ConflictAlgorithm.replace); } 
    else { await db.delete('favorites', where: 'product_id = ?', whereArgs: [productId]); }
  }

  // --- OPERASI CACHE ---
  Future<void> saveProductsCache(String jsonData) async {
    final db = await database;
    await db.delete('products_cache'); 
    await db.insert('products_cache', {'id': 1, 'json_data': jsonData, 'timestamp': DateTime.now().millisecondsSinceEpoch}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getProductsCache() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('products_cache', where: 'id = 1');
    if (maps.isNotEmpty) { return maps.first; } return null;
  }
  
  // --- OPERASI KERANJANG (CART) ---

  Future<CartItem?> getCartItemByProductId(int productId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'cart',
      where: 'product_id = ?',
      whereArgs: [productId],
    );
    if (maps.isNotEmpty) { return CartItem.fromMap(maps.first); } return null;
  }

  Future<void> addOrUpdateCartItem(CartItem item) async {
    final db = await database;
    final existingItem = await getCartItemByProductId(item.productId);

    if (existingItem != null) {
      final newQuantity = existingItem.quantity + item.quantity;
      await db.update(
        'cart',
        {'quantity': newQuantity},
        where: 'product_id = ?',
        whereArgs: [item.productId],
      );
    } else {
      await db.insert('cart', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<List<CartItem>> getCartItems() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('cart');
    return List.generate(maps.length, (i) => CartItem.fromMap(maps[i]));
  }

  Future<void> removeCartItem(int productId) async {
    final db = await database;
    await db.delete('cart', where: 'product_id = ?', whereArgs: [productId]);
  }

  Future<void> clearCart() async {
    final db = await database;
    await db.delete('cart');
  }

  // --- OPERASI CATATAN PEMESANAN (ORDERS) ---

  Future<int> placeOrder(OrderNote order) async {
    final db = await database;
    return await db.insert('orders', order.toMap());
  }

  Future<List<OrderNote>> getOrderHistory() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'orders',
      orderBy: 'order_date DESC',
    );
    return List.generate(maps.length, (i) => OrderNote.fromMap(maps[i]));
  }
  
  Future<void> deleteOrder(int orderId) async {
    final db = await database;
    await db.delete('orders', where: 'id = ?', whereArgs: [orderId]);
  }
}
