import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../screens/main_shell.dart';
import '../widgets/auth_layout.dart';

class RegisterVerificationScreen extends StatefulWidget {
  final String email;
  const RegisterVerificationScreen({super.key, required this.email});

  @override
  State<RegisterVerificationScreen> createState() =>
      _RegisterVerificationScreenState();
}

class _RegisterVerificationScreenState
    extends State<RegisterVerificationScreen> {
  final TextEditingController _codeController = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verifyCode() async {
    final code = _codeController.text.trim();

    if (code.length != 5) {
      setState(() => _error = 'Please enter the 5-character code.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final auth = AuthService();
      final valid = await auth.verifyRegisterCode(widget.email, code);

      if (!mounted) return;

      if (!valid) {
        setState(() {
          _loading = false;
          _error = 'Incorrect code. Please try again.';
        });
        return;
      }

      // Mark Firestore verified flag
      await auth.markEmailVerified();

      setState(() => _loading = false);

      // Navigate to main app flow
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => MainShell()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unexpected error verifying code.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      title: 'Verify Your Email',
      subtitle:
          'Enter the 5-character code sent to your email to complete registration.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _codeController,
            decoration: const InputDecoration(
              labelText: '5-character code',
            ),
            maxLength: 5,
          ),
          const SizedBox(height: 12),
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
                  onPressed: _verifyCode,
                  child: const Text('Verify'),
                ),
        ],
      ),
    );
  }
}
