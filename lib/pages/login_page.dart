// ignore_for_file: unused_import, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/database_helper.dart';
import '../models/user_model.dart';
import 'register_page.dart';
import 'home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  bool _isCheckingLogin = true; 

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  // --- Cek Status Login Persisten ---
  void _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUserId = prefs.getInt('userId');
    final savedUsername = prefs.getString('username');

    if (savedUserId != null && savedUsername != null) {
      _navigateToHome(savedUserId, savedUsername, true);
    } else {
      setState(() {
        _isCheckingLogin = false;
      });
    }
  }

  // --- Navigasi ke Home Page ---
  void _navigateToHome(int userId, String username, bool isPersisted) {
    if (mounted) {
      if (!isPersisted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Selamat datang, $username!')),
        );
      }
      
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => HomePage(
            userId: userId, 
            username: username, 
          ),
        ),
        (Route<dynamic> route) => false,
      );
    }
  }

  // --- Logika Login ---
  void _login() async {
    if (_formKey.currentState!.validate()) {
      final user = await _dbHelper.login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (user != null && user.id != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('userId', user.id!);
        await prefs.setString('username', user.username);
        
        _navigateToHome(user.id!, user.username, false);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email atau Password salah.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingLogin) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.amber),
              SizedBox(height: 16),
              Text('Memeriksa sesi login...', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(
                  Icons.diamond,
                  size: 80,
                  color: Colors.amber,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Or Blanc',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.amber),
                ),
                const Text(
                  'Katalog Perhiasan & Emas',
                  style: TextStyle(fontSize: 16, color: Colors.blueGrey),
                ),
                const SizedBox(height: 40),
                
                // --- Input Email ---
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.email, color: Colors.amber),
                  ),
                  validator: (value) => (value == null || value.isEmpty) ? 'Email harus diisi' : null,
                ),
                const SizedBox(height: 16),
                
                // --- Input Password ---
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.lock, color: Colors.amber),
                  ),
                  validator: (value) => (value == null || value.isEmpty) ? 'Password harus diisi' : null,
                ),
                
                const SizedBox(height: 30),
                
                // --- Tombol Login ---
                ElevatedButton(
                  onPressed: _login,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    backgroundColor: Colors.amber,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text(
                    'MASUK',
                    style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 20),
                
                // --- Link Register ---
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const RegisterPage()),
                    );
                  },
                  child: Text('Belum punya akun? Daftar di sini.', style: TextStyle(color: Colors.amber[700], fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
