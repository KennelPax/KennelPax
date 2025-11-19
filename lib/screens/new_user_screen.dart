import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/auth_layout.dart';
import 'main_shell.dart';

class NewUserScreen extends StatefulWidget {
  const NewUserScreen({super.key});

  @override
  State<NewUserScreen> createState() => _NewUserScreenState();
}

class _NewUserScreenState extends State<NewUserScreen> {
  final _formKey = GlobalKey<FormState>();

  final _dogNameController = TextEditingController();
  final _breedController = TextEditingController();

  String? _gender;
  String? _lifeStage;
  String? _breedSize;
  String? _coatType;
  String? _lifestyle;
  String? _health;

  bool _loading = false;
  String? _error;

  final _genders = ['Male', 'Female'];
  final _lifeStages = [
    'Puppy (0–12 months)',
    'Adult (1–7 years)',
    'Senior (7+ years)',
  ];
  final _breedSizes = ['Small', 'Medium', 'Large', 'Giant'];
  final _coatTypes = [
    'Hairless',
    'Short-Haired',
    'Long-Haired',
    'Hypoallergenic',
  ];
  final _lifestyles = [
    'Working/Service Dog',
    'Companion',
  ];
  final _healthOptions = [
    'None',
    'Brachycephalic (Short-Nosed)',
    'Joint and Mobility Issues',
    'Allergies and Sensitivities',
  ];

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if ([
      _gender,
      _lifeStage,
      _breedSize,
      _coatType,
      _lifestyle,
      _health
    ].any((e) => e == null)) {
      setState(() {
        _error = 'Please fill out all fields.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _error = 'No logged in user.';
          _loading = false;
        });
        return;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('profile')
          .doc('info')
          .set({
        'dogName': _dogNameController.text.trim(),
        'breed': _breedController.text.trim(),
        'gender': _gender,
        'lifeStage': _lifeStage,
        'breedSize': _breedSize,
        'coatType': _coatType,
        'lifestyle': _lifestyle,
        'healthConsiderations': _health,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Hello and welcome to KennelPax!',
      subtitle: "Please enter your dog's information:",
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _dogNameController,
              decoration: authInputDecoration("Dog's Name"),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? "Please enter your dog's name" : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _breedController,
              decoration: authInputDecoration("Breed"),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? "Please enter breed" : null,
            ),
            const SizedBox(height: 12),

            // Gender
            DropdownButtonFormField<String>(
              decoration: authInputDecoration('Gender'),
              value: _gender,
              items: _genders
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _gender = v),
              validator: (v) => v == null ? 'Please select gender' : null,
            ),
            const SizedBox(height: 12),

            // Life Stage
            DropdownButtonFormField<String>(
              decoration: authInputDecoration('Life Stage'),
              value: _lifeStage,
              items: _lifeStages
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _lifeStage = v),
              validator: (v) => v == null ? 'Please select life stage' : null,
            ),
            const SizedBox(height: 12),

            // Breed Size
            DropdownButtonFormField<String>(
              decoration: authInputDecoration('Breed Size'),
              value: _breedSize,
              items: _breedSizes
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _breedSize = v),
              validator: (v) => v == null ? 'Please select breed size' : null,
            ),
            const SizedBox(height: 12),

            // Coat Type
            DropdownButtonFormField<String>(
              decoration: authInputDecoration('Coat Type'),
              value: _coatType,
              items: _coatTypes
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _coatType = v),
              validator: (v) => v == null ? 'Please select coat type' : null,
            ),
            const SizedBox(height: 12),

            // Lifestyle
            DropdownButtonFormField<String>(
              decoration: authInputDecoration('Lifestyle'),
              value: _lifestyle,
              items: _lifestyles
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _lifestyle = v),
              validator: (v) => v == null ? 'Please select lifestyle' : null,
            ),
            const SizedBox(height: 12),

            // Health
            DropdownButtonFormField<String>(
              decoration: authInputDecoration('Health Considerations'),
              value: _health,
              items: _healthOptions
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _health = v),
              validator: (v) =>
                  v == null ? 'Please select health considerations' : null,
            ),
            const SizedBox(height: 16),

            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: Colors.red),
              ),
            const SizedBox(height: 12),

            _loading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _submit,
                    style: authButtonStyle(),
                    child: const Text('Submit'),
                  ),
          ],
        ),
      ),
    );
  }
}
