import 'package:flutter/material.dart';
import 'pages/login_page.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  // Ubah menjadi async
  // Pastikan binding Flutter siap
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Notifikasi
  await NotificationService().init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Katalog Perhiasan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.amber,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      // Mulai dari halaman Login
      home: const LoginPage(),
    );
  }
}
