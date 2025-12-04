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
  bool _obscurePassword = true;

  // Tema Warna Perhiasan
  static const Color maroonDark = Color(0xFF4A1C1C);
  static const Color maroonPrimary = Color(0xFF6B2C2C);
  static const Color beigeLight = Color(0xFFF5E6D3);
  static const Color beigePrimary = Color(0xFFE8D5C4);
  static const Color goldAccent = Color(0xFFD4AF37);
  static const Color textDark = Color(0xFF2C1810);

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
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: beigeLight),
              const SizedBox(width: 12),
              const Expanded(child: Text('Profil berhasil diperbarui!')),
            ],
          ),
          backgroundColor: maroonPrimary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
      
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 12),
              Expanded(child: Text('Gagal memperbarui profil.')),
            ],
          ),
          backgroundColor: maroonDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? Function(String?)? validator,
    bool isPassword = false,
    bool isReadOnly = false,
    int maxLines = 1,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword && _obscurePassword,
        readOnly: isReadOnly,
        maxLines: maxLines,
        style: TextStyle(color: isReadOnly ? Colors.grey[600] : textDark),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: isReadOnly ? Colors.grey : maroonPrimary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: beigePrimary),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: isReadOnly ? Colors.grey[300]! : beigePrimary,
              width: 1.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: maroonPrimary, width: 2),
          ),
          prefixIcon: Icon(
            icon,
            color: isReadOnly ? Colors.grey : goldAccent,
          ),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                    color: maroonPrimary.withOpacity(0.6),
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                )
              : null,
          fillColor: isReadOnly ? Colors.grey[100] : beigeLight.withOpacity(0.3),
          filled: true,
        ),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: beigeLight,
      appBar: AppBar(
        title: const Text(
          'Edit Profil',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: maroonDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [maroonDark, maroonPrimary],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Profile
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 40),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [maroonDark, maroonPrimary],
                ),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: goldAccent, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 60,
                            backgroundColor: beigeLight,
                            backgroundImage: _imagePath != null 
                                ? FileImage(File(_imagePath!)) 
                                : null,
                            child: _imagePath == null
                                ? Icon(
                                    Icons.person,
                                    size: 60,
                                    color: maroonPrimary,
                                  )
                                : null,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: goldAccent,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.user.username,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.user.email,
                      style: TextStyle(
                        fontSize: 14,
                        color: beigeLight,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Form Section
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Section: Data Pribadi
                    Row(
                      children: [
                        Icon(Icons.person_outline, color: maroonPrimary, size: 24),
                        const SizedBox(width: 12),
                        Text(
                          'Data Pribadi',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 8, bottom: 20),
                      height: 2,
                      width: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [goldAccent, goldAccent.withOpacity(0)],
                        ),
                      ),
                    ),

                    _buildTextField(
                      label: 'Email',
                      controller: TextEditingController(text: widget.user.email),
                      icon: Icons.email_outlined,
                      isReadOnly: true,
                    ),
                    
                    _buildTextField(
                      label: 'Username',
                      controller: _usernameController,
                      icon: Icons.person_outline,
                      validator: (value) => (value == null || value.isEmpty) 
                          ? 'Username tidak boleh kosong' 
                          : null,
                    ),
                    
                    _buildTextField(
                      label: 'Nomor HP',
                      controller: _phoneController,
                      icon: Icons.phone_outlined,
                    ),
                    
                    _buildTextField(
                      label: 'Kesan & Pesan',
                      controller: _messageController,
                      icon: Icons.message_outlined,
                      maxLines: 3,
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Section: Keamanan
                    Row(
                      children: [
                        Icon(Icons.lock_outline, color: maroonPrimary, size: 24),
                        const SizedBox(width: 12),
                        Text(
                          'Ubah Password',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 8, bottom: 20),
                      height: 2,
                      width: 60,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [goldAccent, goldAccent.withOpacity(0)],
                        ),
                      ),
                    ),
                    
                    _buildTextField(
                      label: 'Password Baru (Kosongkan jika tidak diubah)',
                      controller: _newPasswordController,
                      icon: Icons.lock_open,
                      isPassword: true,
                      validator: (value) => (value != null && 
                          value.isNotEmpty && 
                          value.length < 6) 
                          ? 'Password minimal 6 karakter' 
                          : null,
                    ),
                    
                    const SizedBox(height: 32),
                    
                    // Tombol Simpan
                    Container(
                      width: double.infinity,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [maroonDark, maroonPrimary],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: maroonPrimary.withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _updateProfile,
                        icon: const Icon(Icons.save, color: Colors.white),
                        label: const Text(
                          'SIMPAN PERUBAHAN',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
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