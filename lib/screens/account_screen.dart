import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_core/firebase_core.dart';

import 'edit_dog_profile_screen.dart';
import 'login_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final FirebaseDatabase _db;

  String _dogName = 'Loading...';
  String _statusMessage = 'Please enable a KennelPax';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<DatabaseEvent>? _foodSub;
  StreamSubscription<DatabaseEvent>? _doorSub;
  StreamSubscription<DatabaseEvent>? _tempSub;

  bool _foodAlertSent = false;
  bool _foodRecoveredSent = false;

  bool _doorAlertSent = false;
  bool _doorRecoveredSent = false;

  bool _tempAlertSent = false;

  final List<_AlertItem> _alerts = [];

  bool _isOwnerDevice = false;

  @override
  void initState() {
    super.initState();

    _db = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL:
          "https://kennelpax-8870a-default-rtdb.asia-southeast1.firebasedatabase.app",
    );

    _loadDogProfile();
    _checkIfOwnerDevice();
  }

  // ================= DEVICE OWNERSHIP CHECK =================
  Future<void> _checkIfOwnerDevice() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ownerSnap = await _db.ref('sensors/system/ownerEmail').get();
    final ownerEmail = ownerSnap.value?.toString();

    if (!mounted) return;

    if (user.email != null && user.email == ownerEmail) {
      setState(() {
        _isOwnerDevice = true;
        _statusMessage = 'This device is linked to the smart cage.';
      });
      _setupAlerts();
    } else {
      setState(() {
        _isOwnerDevice = false;
        _statusMessage =
            'Notifications disabled — this device is not linked to the smart cage.';
      });
    }
  }

  // ================= NOTIFICATIONS SETUP =================
  Future<void> _setupAlerts() async {
    await _initNotifications();
    _listenFoodLevel();
    _listenDoorStatus();
    _listenTemperature();
  }

  Future<void> _initNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _notifications.initialize(settings);

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'kennelpax_alerts',
      'Kennel Alerts',
      importance: Importance.max,
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(channel);
    await androidPlugin?.requestNotificationsPermission();
  }

  Future<void> _showSystemNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'kennelpax_alerts',
      'Kennel Alerts',
      importance: Importance.max,
      priority: Priority.high,
    );

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  }

  void _addAlert(String message, {required bool isSafe}) {
    setState(() {
      _alerts.insert(
        0,
        _AlertItem(
          message: "${DateTime.now().toLocal()} — $message",
          isSafe: isSafe,
        ),
      );
      if (_alerts.length > 20) _alerts.removeLast();
    });
  }

  // ================= SENSOR LISTENERS =================

  // 🥫 FOOD ALERT
  void _listenFoodLevel() {
    final ref = _db.ref('sensors/food/levelPercent');
    ref.keepSynced(true);

    _foodSub = ref.onValue.listen((event) {
      final level =
          int.tryParse(event.snapshot.value?.toString() ?? '100') ?? 100;

      if (level <= 15 && !_foodAlertSent) {
        _foodAlertSent = true;
        _foodRecoveredSent = false;

        _addAlert(
          "Low Food Level — Please refill the container",
          isSafe: false,
        );

        _showSystemNotification(
          'Low Food Level',
          '⚠️ Food level is at $level%. Please refill.',
        );
      }

      if (level > 15 && _foodAlertSent && !_foodRecoveredSent) {
        _foodRecoveredSent = true;
        _foodAlertSent = false;

        _addAlert(
          "Food Container Refilled — Level back to normal",
          isSafe: true,
        );

        _showSystemNotification(
          'Food Refilled',
          '✅ Food container has been refilled.',
        );
      }
    });
  }

  // 🚪 DOOR ALERT
  void _listenDoorStatus() {
    final ref = _db.ref('sensors/cage/doorStatus');
    ref.keepSynced(true);

    _doorSub = ref.onValue.listen((event) {
      final status = event.snapshot.value?.toString();

      if (status == 'OPEN' && !_doorAlertSent) {
        _doorAlertSent = true;
        _doorRecoveredSent = false;

        _addAlert(
          "Cage Door Open — Possible escape risk",
          isSafe: false,
        );

        _showSystemNotification(
          'Cage Door Open',
          '🚨 The dog cage door is OPEN!',
        );
      }

      if (status == 'CLOSED' && _doorAlertSent && !_doorRecoveredSent) {
        _doorRecoveredSent = true;
        _doorAlertSent = false;

        _addAlert(
          "Cage Door Closed — Cage is now secure",
          isSafe: true,
        );

        _showSystemNotification(
          'Door Closed',
          '✅ The cage door has been securely closed.',
        );
      }
    });
  }

  // 🌡️ TEMPERATURE ALERT
  void _listenTemperature() {
    final ref = _db.ref('sensors/environment/temperature');
    ref.keepSynced(true);

    _tempSub = ref.onValue.listen((event) {
      final temp = (event.snapshot.value as num?)?.toDouble() ?? 0;

      if (temp >= 40 && !_tempAlertSent) {
        _tempAlertSent = true;

        _addAlert(
          "High Temperature — Environment too hot",
          isSafe: false,
        );

        _showSystemNotification(
          'High Temperature',
          '🔥 The environment temperature is too hot!',
        );
      }

      if (temp < 38) _tempAlertSent = false;
    });
  }

  // ================= DOG PROFILE =================
  Future<void> _loadDogProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('profile')
        .doc('info')
        .get();

    if (!mounted) return;

    setState(() {
      _dogName = doc.data()?['dogName'] ?? 'No Dog Name';
    });
  }

  @override
  void dispose() {
    _foodSub?.cancel();
    _doorSub?.cancel();
    _tempSub?.cancel();
    super.dispose();
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FBFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4C8F8B),
        title: const Text('KennelPax'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _showLogoutDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          _buildProfileCard(),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              _statusMessage,
              style: TextStyle(
                color: _isOwnerDevice ? Colors.green : Colors.red,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(child: _buildNotificationsPanel()),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            const Icon(Icons.pets, size: 48),
            const SizedBox(height: 8),
            Text(
              _dogName,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EditDogProfileScreen(),
                  ),
                );
                _loadDogProfile();
              },
              child: const Text('Edit Profile'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationsPanel() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.notifications),
                  SizedBox(width: 8),
                  Text(
                    "Alerts & Notifications",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: !_isOwnerDevice
                  ? const Center(
                      child: Text(
                        "Notifications are disabled on this device",
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : _alerts.isEmpty
                      ? const Center(
                          child: Text(
                            "No alerts yet",
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _alerts.length,
                          itemBuilder: (context, index) {
                            final alert = _alerts[index];
                            return ListTile(
                              leading: Icon(
                                alert.isSafe
                                    ? Icons.check_circle
                                    : Icons.warning,
                                color:
                                    alert.isSafe ? Colors.green : Colors.red,
                              ),
                              title: Text(
                                alert.message,
                                style: const TextStyle(fontSize: 13),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Do you want to logout?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('No')),
          ElevatedButton(
            onPressed: _logout,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }
}

// ================= ALERT MODEL =================
class _AlertItem {
  final String message;
  final bool isSafe;

  _AlertItem({required this.message, required this.isSafe});
}
