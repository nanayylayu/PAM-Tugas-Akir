// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; 
import 'dart:io';
import '../models/user_model.dart';
import '../services/database_helper.dart';

class ProfilePage extends StatefulWidget {
  final User user;
  final Function(String newUsername) onUserUpdate;

  const ProfilePage({
    super.key,
    required this.user,
    required this.onUserUpdate,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _dbHelper = DatabaseHelper();
  final ImagePicker _picker = ImagePicker();
  
  late TextEditingController _usernameController;
  late TextEditingController _phoneController;
  late TextEditingController _messageController;
  late TextEditingController _newPasswordController;
  
  String? _imagePath;
  bool _isPasswordChanged = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.user.username);
    _phoneController = TextEditingController(text: widget.user.phoneNumber ?? '');
    _messageController = TextEditingController(text: widget.user.message ?? '');
    _newPasswordController = TextEditingController();
    _imagePath = widget.user.photoPath;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  // --- Ambil Gambar ---
  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _imagePath = pickedFile.path;
      });
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final newUsername = _usernameController.text.trim();
    final newPassword = _newPasswordController.text.trim();
    
    _isPasswordChanged = newPassword.isNotEmpty;

    final updatedUser = User(
      id: widget.user.id,
      email: widget.user.email,
      username: newUsername,
      password: _isPasswordChanged ? newPassword : widget.user.password, 
      photoPath: _imagePath,
      phoneNumber: _phoneController.text.trim(),
      message: _messageController.text.trim(),
    );

    final result = await _dbHelper.updateUser(
      updatedUser, 
      hashPassword: _isPasswordChanged,
    );

    if (result > 0) {
      widget.onUserUpdate(newUsername);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui!')),
      );
      
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memperbarui profil.')),
      );
    }
  }

  // Helper untuk input field
  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {String? Function(String?)? validator, bool isPassword = false, bool isReadOnly = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        readOnly: isReadOnly,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          prefixIcon: Icon(icon, color: isReadOnly ? Colors.grey : Colors.amber),
          fillColor: isReadOnly ? Colors.grey[100] : Colors.white,
          filled: true,
        ),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profil', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.amber[700],
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 30),
              decoration: BoxDecoration(
                color: Colors.amber[700],
              ),
              child: Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    children: [
                      // Avatar
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.white,
                        backgroundImage: _imagePath != null ? FileImage(File(_imagePath!)) : null,
                        child: _imagePath == null
                            ? Icon(Icons.person, size: 50, color: Colors.amber[700])
                            : null,
                      ),
                      // Ikon Edit
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 15,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.edit, size: 15, color: Colors.blueGrey[700]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // --- Judul Data Pribadi ---
                    const SizedBox(height: 10),
                    const Text('Data Pribadi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const Divider(color: Colors.amber),

                    // Email (Read-only)
                    _buildTextField('Email', TextEditingController(text: widget.user.email), Icons.email, isReadOnly: true),
                    
                    // Username
                    _buildTextField('Username', _usernameController, Icons.person_outline, 
                      validator: (value) => (value == null || value.isEmpty) ? 'Username tidak boleh kosong' : null),
                    
                    // No HP
                    _buildTextField('Nomor HP', _phoneController, Icons.phone, isReadOnly: false),
                    
                    // Kesan Pesan
                    _buildTextField('Kesan & Pesan', _messageController, Icons.message, isReadOnly: false),
                    
                    const SizedBox(height: 30),
                    
                    // --- Judul Keamanan ---
                    const Text('Ubah Password', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const Divider(color: Colors.amber),
                    
                    // New Password
                    _buildTextField('Password Baru (Kosongkan jika tidak diubah)', _newPasswordController, Icons.lock_open, 
                      isPassword: true,
                      validator: (value) => (value != null && value.isNotEmpty && value.length < 6) ? 'Password minimal 6 karakter' : null),
                    
                    const SizedBox(height: 30),
                    
                    // Tombol Simpan
                    ElevatedButton.icon(
                      onPressed: _updateProfile,
                      icon: const Icon(Icons.save),
                      label: const Text('SIMPAN PERUBAHAN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        backgroundColor: Colors.amber,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
