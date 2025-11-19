import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'register_verification_screen.dart';
import '../widgets/auth_layout.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _error = 'Please enter both email and password.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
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

      setState(() => _loading = false);

      // Navigate to 5-character code verification screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RegisterVerificationScreen(email: email),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unexpected error occurred during registration.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      title: 'KennelPax',
      subtitle: 'Create your account using your email and password.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Register',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            decoration: authInputDecoration('Email'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: authInputDecoration('Password'),
          ),
          const SizedBox(height: 8),
          if (_error != null) ...[
            Text(
              _error!,
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
            const SizedBox(height: 8),
          ],
          _loading
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  style: authButtonStyle(),
                  onPressed: _register,
                  child: const Text('Register'),
                ),
        ],
      ),
    );
  }
}
