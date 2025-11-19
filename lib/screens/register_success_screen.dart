import 'package:flutter/material.dart';
import 'login_screen.dart';
import '../widgets/auth_layout.dart';

class RegisterSuccessScreen extends StatelessWidget {
  final String email;
  const RegisterSuccessScreen({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: false,
      title: 'KennelPax',
      subtitle:
          'Your email has been verified successfully.\nYou can now log in to your account.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Registration Complete',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            'You can now log in using:\n$email',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: authButtonStyle(),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Go to Login'),
          ),
        ],
      ),
    );
  }
}
