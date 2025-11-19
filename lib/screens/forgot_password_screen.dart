import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../widgets/auth_layout.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _loading = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    if (!mounted) return;

    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() {
        _error = 'Please enter your email address.';
        _info = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });

    final auth = AuthService();
    final result = await auth.sendForgotPasswordEmail(email);

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _loading = false;
        _error = result;
      });
    } else {
      setState(() {
        _loading = false;
        _info =
            'Password reset email sent to $email.\nPlease check your inbox and follow the instructions.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      title: 'KennelPax',
      subtitle: 'Enter your email to reset your password.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Forgot Password',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            decoration: authInputDecoration('Email'),
          ),
          const SizedBox(height: 12),
          if (_error != null) ...[
            Text(
              _error!,
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
            const SizedBox(height: 8),
          ],
          if (_info != null) ...[
            Text(
              _info!,
              style: const TextStyle(color: Colors.teal, fontSize: 13),
            ),
            const SizedBox(height: 8),
          ],
          _loading
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  style: authButtonStyle(),
                  onPressed: _sendResetEmail,
                  child: const Text('Send Reset Email'),
                ),
        ],
      ),
    );
  }
}
