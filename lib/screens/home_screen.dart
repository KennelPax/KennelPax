import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:webview_flutter/webview_flutter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final FirebaseDatabase _db;

  String _ownerName = 'Loading...';
  double _temperature = 0;
  int _foodLevel = 0;
  String? _streamUrl;

  bool _isOwner = false;
  bool _checkingOwner = true;

  StreamSubscription<DatabaseEvent>? _tempSub;
  StreamSubscription<DatabaseEvent>? _foodSub;
  StreamSubscription<DatabaseEvent>? _cameraSub;

  WebViewController? _webController;

  @override
  void initState() {
    super.initState();

    _db = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL:
          'https://kennelpax-8870a-default-rtdb.asia-southeast1.firebasedatabase.app',
    );

    _loadOwnerName();
    _checkIfOwnerAndStart();
  }

  /// ✅ FIXED OWNER NAME LOADER
  Future<void> _loadOwnerName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Try root user document first
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      String? name;

      if (userDoc.exists) {
        final data = userDoc.data();

        name = data?['ownerName'] ??
            data?['name'] ??
            data?['fullName'];
      }

      // If still null, try profile/info
      if (name == null || name.toString().trim().isEmpty) {
        final profileDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('profile')
            .doc('info')
            .get();

        if (profileDoc.exists) {
          name = profileDoc.data()?['ownerName'];
        }
      }

      if (!mounted) return;

      setState(() {
        _ownerName =
            (name != null && name.toString().trim().isNotEmpty)
                ? name
                : 'Owner';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _ownerName = 'Owner');
    }
  }

  Future<void> _checkIfOwnerAndStart() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final snapshot = await _db.ref('sensors/system/ownerEmail').get();
    final ownerEmail = snapshot.value?.toString();

    if (!mounted) return;

    if (ownerEmail == user.email) {
      setState(() {
        _isOwner = true;
        _checkingOwner = false;
      });

      _listenTemperature();
      _listenFoodLevel();
      _listenCameraStream();
    } else {
      setState(() {
        _isOwner = false;
        _checkingOwner = false;
      });
    }
  }

  void _listenTemperature() {
    final ref = _db.ref('sensors/environment/temperature');
    _tempSub = ref.onValue.listen((event) {
      final val = (event.snapshot.value as num?)?.toDouble() ?? 0;
      if (!mounted) return;
      setState(() => _temperature = val);
    });
  }

  void _listenFoodLevel() {
    final ref = _db.ref('sensors/food/levelPercent');
    _foodSub = ref.onValue.listen((event) {
      final val = int.tryParse(event.snapshot.value.toString()) ?? 0;
      if (!mounted) return;
      setState(() => _foodLevel = val);
    });
  }

  void _listenCameraStream() {
    final ref = _db.ref('sensors/camera/streamUrl');
    _cameraSub = ref.onValue.listen((event) {
      final url = event.snapshot.value?.toString() ?? '';
      if (url.isNotEmpty && !kIsWeb) _initWebView(url);
      setState(() => _streamUrl = url);
    });
  }

  void _initWebView(String url) {
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(url));
  }

  @override
  void dispose() {
    _tempSub?.cancel();
    _foodSub?.cancel();
    _cameraSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tempWarning = _temperature >= 40;
    final foodWarning = _foodLevel <= 20;

    return Scaffold(
      backgroundColor: const Color(0xFFF6FBFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4C8F8B),
        title: const Text('KennelPax'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                _infoCard(
                  icon: 'assets/icons/dog.png',
                  title: 'Hi',
                  value: _ownerName,
                ),
                const SizedBox(width: 8),
                _infoCard(
                  icon: 'assets/icons/thermometer.png',
                  title: 'Temperature',
                  value: '${_temperature.toStringAsFixed(1)} °C',
                  showWarning: tempWarning,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _infoCard(
                  icon: 'assets/icons/food.png',
                  title: 'Food Level',
                  value: '$_foodLevel%',
                  showWarning: foodWarning,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(child: _buildCameraView()),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    if (!_isOwner || _streamUrl == null || _webController == null) {
      return const Center(child: Text("Camera Offline"));
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: WebViewWidget(controller: _webController!),
    );
  }

  Widget _infoCard({
    required String icon,
    required String title,
    required String value,
    bool showWarning = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Image.asset(icon, width: 32),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                Row(
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    if (showWarning)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(Icons.warning,
                            color: Colors.orange, size: 18),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
