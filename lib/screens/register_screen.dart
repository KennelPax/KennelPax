import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/auth_service.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _ownerNameController =
      TextEditingController();
  final TextEditingController _emailController =
      TextEditingController();
  final TextEditingController _passwordController =
      TextEditingController();

  bool _loading = false;
  String? _error;
  String? _infoMessage;

  static const Color primaryColor = Color(0xFF4F9A9A);

  @override
  void dispose() {
    _ownerNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final ownerName = _ownerNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (ownerName.isEmpty && email.isEmpty && password.isEmpty) {
      setState(() {
        _error = "Please enter owner's name.";
        _infoMessage = null;
      });
      return;
    }

    if (ownerName.isEmpty) {
      setState(() {
        _error = "Please enter owner's name.";
        _infoMessage = null;
      });
      return;
    }

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _error = 'Please enter both email and password.';
        _infoMessage = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _infoMessage = null;
    });

    final auth = AuthService();
    final result = await auth.registerUser(email, password);

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _loading = false;
        _error = result;
      });
      return;
    }

    /// ✅ Save Owner Name to Firestore
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('profile')
          .doc('info')
          .set({
        'ownerName': ownerName,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    setState(() {
      _loading = false;
      _infoMessage =
          'Registration successful!\nA verification email has been sent to $email.';
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    });
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            const BorderSide(color: primaryColor, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 20),

                /// LOGO
                Column(
                  children: [
                    Image.asset(
                      'assets/images/kennelpax_logo.png',
                      height: 120,
                    ),
                    const SizedBox(height: 40),
                    const Text(
                      'Create your account using your email and password.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.black54),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                /// REGISTER CARD
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color:
                            Colors.black.withOpacity(0.05),
                        blurRadius: 12,
                        offset:
                            const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Register',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      /// ✅ Owner Name (NEW)
                      TextField(
                        controller:
                            _ownerNameController,
                        decoration: _inputDecoration(
                            "Owner's Name"),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller:
                            _emailController,
                        keyboardType:
                            TextInputType
                                .emailAddress,
                        decoration:
                            _inputDecoration(
                                'Email'),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller:
                            _passwordController,
                        obscureText: true,
                        decoration:
                            _inputDecoration(
                                'Password'),
                      ),

                      const SizedBox(height: 12),

                      if (_error != null)
                        Text(
                          _error!,
                          style:
                              const TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),

                      if (_infoMessage != null)
                        Text(
                          _infoMessage!,
                          style:
                              const TextStyle(
                            color: Colors.green,
                            fontSize: 13,
                          ),
                        ),

                      const SizedBox(height: 14),

                      _loading
                          ? const Center(
                              child:
                                  CircularProgressIndicator())
                          : ElevatedButton(
                              onPressed:
                                  _register,
                              style:
                                  ElevatedButton
                                      .styleFrom(
                                backgroundColor:
                                    primaryColor,
                                padding: const EdgeInsets
                                    .symmetric(
                                        vertical:
                                            14),
                                shape:
                                    RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                              12),
                                ),
                              ),
                              child:
                                  const Text(
                                'SUBMIT',
                                style:
                                    TextStyle(
                                  fontSize:
                                      16,
                                  fontWeight:
                                      FontWeight
                                          .w600,
                                  color: Colors
                                      .white,
                                ),
                              ),
                            ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
