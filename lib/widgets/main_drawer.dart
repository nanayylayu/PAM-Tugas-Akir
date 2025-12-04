// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'dart:io';
import '../services/database_helper.dart'; // Digunakan untuk fetch data user
import '../models/user_model.dart'; // Digunakan untuk model User

class MainDrawer extends StatelessWidget {
  final String currentUsername;
  final int currentUserId;
  final Function(String routeName) onNavigate;

  const MainDrawer({
    super.key,
    required this.currentUsername,
    required this.currentUserId,
    required this.onNavigate,
  });

  // Helper untuk membangun header Drawer
  Widget _buildDrawerHeader(BuildContext context, User? user) {
    // Tentukan Avatar
    Widget avatarWidget;
    if (user != null &&
        user.photoPath != null &&
        File(user.photoPath!).existsSync()) {
      avatarWidget = CircleAvatar(
        radius: 35,
        backgroundImage: FileImage(File(user.photoPath!)),
        backgroundColor: Colors.white,
      );
    } else {
      avatarWidget = CircleAvatar(
        radius: 35,
        backgroundColor: Colors.white,
        child: Icon(Icons.person, size: 40, color: Colors.amber[70]),
      );
    }

    return Container(
      height: 180,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      alignment: Alignment.bottomLeft,
      color: Colors.amber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          avatarWidget,
          const SizedBox(height: 8),
          Text(
            user?.username ?? currentUsername,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 20,
              color: Colors.white,
            ),
          ),
          Text(
            user?.email ?? 'Memuat Email...',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  // Widget pembangun item list
  Widget _buildListTile(String title, IconData icon, VoidCallback tapHandler) {
    return ListTile(
      leading: Icon(icon, size: 26, color: Colors.blueGrey),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'RobotoCondensed',
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      onTap: tapHandler,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Gunakan FutureBuilder untuk memuat data user (termasuk path foto)
    return Drawer(
      child: FutureBuilder<User?>(
        future: DatabaseHelper().getUserById(currentUserId),
        builder: (context, snapshot) {
          final user = snapshot.data;

          return Column(
            children: <Widget>[
              // Header Drawer
              _buildDrawerHeader(context, user),

              const SizedBox(height: 20),

              // --- Item Menu ---
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildListTile(
                      'Katalog Utama',
                      Icons.home,
                      () => onNavigate('home'),
                    ),
                    _buildListTile(
                      'Profil Pengguna',
                      Icons.account_circle,
                      () => onNavigate('profile'),
                    ),
                    _buildListTile(
                      'Favorit',
                      Icons.favorite,
                      () => onNavigate('favorites'),
                    ),
                    _buildListTile(
                      'Keranjang',
                      Icons.shopping_cart,
                      () => onNavigate('cart'),
                    ),
                    _buildListTile(
                      'Catatan Pesanan',
                      Icons.receipt_long,
                      () => onNavigate('orders'),
                    ),
                  ],
                ),
              ),

              const Divider(),

              // Logout (di bagian bawah)
              _buildListTile(
                'Logout',
                Icons.exit_to_app,
                () => onNavigate('logout'),
              ),
            ],
          );
        },
      ),
    );
  }
}
