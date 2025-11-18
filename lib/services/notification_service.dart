import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  // Buat instance plugin
  static final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Inisialisasi plugin
  Future<void> init() async {
    
    // 1. Pengaturan Inisialisasi Android
    // Gunakan ikon launcher default aplikasi
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // 2. Pengaturan Inisialisasi iOS/macOS
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true);

    // 3. Gabungkan pengaturan
    const InitializationSettings initializationSettings =
        InitializationSettings(
            android: initializationSettingsAndroid,
            iOS: initializationSettingsIOS);

    // 4. Inisialisasi plugin
    await _flutterLocalNotificationsPlugin.initialize(initializationSettings);
    
    // 5. Minta izin notifikasi (Penting untuk Android 13+)
    _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // Fungsi untuk menampilkan notifikasi
  Future<void> showNotification(int id, String title, String body) async {
    
    // Detail Notifikasi Android
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'checkout_channel_id', // ID Channel (harus unik)
      'Notifikasi Checkout',   // Nama Channel (terlihat di pengaturan)
      channelDescription: 'Channel untuk notifikasi checkout pesanan',
      importance: Importance.max, // Prioritas tertinggi
      priority: Priority.high,
      showWhen: true,
      playSound: true,
      enableVibration: true,
    );

    // Detail Notifikasi (umum)
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    // Tampilkan notifikasi
    await _flutterLocalNotificationsPlugin.show(
      id, // ID Notifikasi (0 = default)
      title,
      body,
      platformChannelSpecifics,
    );
  }
}