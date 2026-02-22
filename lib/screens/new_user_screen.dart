import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  final _weightController = TextEditingController();

  String? _gender;
  String? _lifeStage;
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
  final _coatTypes = ['Short-haired', 'Long-haired', 'Hypoallergenic'];
  final _lifestyles = ['Working / Service Dogs', 'Companion Dogs'];
  final _healthOptions = [
    'None',
    'Brachycephalic (Short-Nosed)',
    'Joint and Mobility Issues',
    'Allergies and Sensitivities',
  ];

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if ([_gender, _lifeStage, _coatType, _lifestyle, _health]
        .any((e) => e == null)) {
      setState(() => _error = 'Please fill out all fields.');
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
        'dogWeight': int.parse(_weightController.text.trim()),
        'gender': _gender,
        'lifeStage': _lifeStage,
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
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _dogNameController.dispose();
    _breedController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Welcome to KennelPax',
      subtitle: 'Let us know more about your dog',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildCardField(
              TextFormField(
                controller: _dogNameController,
                decoration: _inputDecoration("Dog's Name"),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? "Enter dog's name" : null,
              ),
            ),
            const SizedBox(height: 12),

            _buildCardField(
              TextFormField(
                controller: _breedController,
                decoration: _inputDecoration("Breed"),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? "Enter breed" : null,
              ),
            ),
            const SizedBox(height: 12),

            /// ✅ LIMITED WEIGHT FIELD
            _buildCardField(
              TextFormField(
                controller: _weightController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: _inputDecoration("Dog Weight (1–10 kg)"),
                validator: (v) {
                  if (v == null || v.isEmpty) return "Enter weight";
                  final w = int.tryParse(v);
                  if (w == null) return "Numbers only";
                  if (w < 1 || w > 10) return "Weight must be 1–10 kg";
                  return null;
                },
              ),
            ),
            const SizedBox(height: 12),

            _buildCardField(
                _buildDropdown('Gender', _gender, _genders,
                    (v) => setState(() => _gender = v))),
            const SizedBox(height: 12),

            _buildCardField(
                _buildDropdown('Life Stage', _lifeStage, _lifeStages,
                    (v) => setState(() => _lifeStage = v))),
            const SizedBox(height: 12),

            _buildCardField(
                _buildDropdown('Coat Type', _coatType, _coatTypes,
                    (v) => setState(() => _coatType = v))),
            const SizedBox(height: 12),

            _buildCardField(
                _buildDropdown('Lifestyle', _lifestyle, _lifestyles,
                    (v) => setState(() => _lifestyle = v))),
            const SizedBox(height: 12),

            _buildCardField(
                _buildDropdown('Health Considerations', _health, _healthOptions,
                    (v) => setState(() => _health = v))),
            const SizedBox(height: 20),

            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),

            const SizedBox(height: 12),

            _loading
                ? const CircularProgressIndicator()
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4C8F8B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text('SUBMIT'),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardField(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFB7D7D5)),
      ),
      child: child,
    );
  }

  InputDecoration _inputDecoration(String label) {
    return const InputDecoration(border: InputBorder.none)
        .copyWith(labelText: label);
  }

  Widget _buildDropdown(
      String label,
      String? value,
      List<String> items,
      void Function(String?) onChanged) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(labelText: label, border: InputBorder.none),
      value: value,
      items:
          items.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? 'Select $label' : null,
    );
  }
}
