// lib/models/user_model.dart

class User {
  final int? id;
  final String username;
  final String email;
  final String password; 
  final String? photoPath; // Path lokal foto profil
  final String? phoneNumber;
  final String? message; // Kesan Pesan

  User({
    this.id,
    required this.username,
    required this.email,
    required this.password,
    this.photoPath,
    this.phoneNumber,
    this.message,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'password': password,
      'photo_path': photoPath,
      'phone_number': phoneNumber,
      'message': message,
    };
  }

  // Helper untuk membuat objek User dari Map (hasil query SQLite)
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as int?,
      username: map['username'] as String,
      email: map['email'] as String,
      password: map['password'] as String,
      photoPath: map['photo_path'] as String?,
      phoneNumber: map['phone_number'] as String?,
      message: map['message'] as String?,
    );
  }
}