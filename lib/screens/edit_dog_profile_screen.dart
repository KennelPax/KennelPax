import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EditDogProfileScreen extends StatefulWidget {
  const EditDogProfileScreen({super.key});

  @override
  State<EditDogProfileScreen> createState() => _EditDogProfileScreenState();
}

class _EditDogProfileScreenState extends State<EditDogProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _weightController = TextEditingController();

  String? _gender;
  String? _lifeStage;
  String? _coatType;
  String? _lifestyle;
  String? _health;

  bool _loading = true;
  bool _saving = false;

  static const _lifeStageOptions = [
    'Puppy (0–12 months)',
    'Adult (1–7 years)',
    'Senior (7+ years)',
  ];

  static const _coatTypeOptions = [
    'Short-haired',
    'Long-haired',
    'Hypoallergenic',
  ];

  static const _lifestyleOptions = [
    'Working / Service Dogs',
    'Companion Dogs',
  ];

  static const _healthOptions = [
    'None',
    'Brachycephalic (Short-Nosed)',
    'Joint and Mobility Issues',
    'Allergies and Sensitivities',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('profile')
        .doc('info')
        .get();

    final d = doc.data();
    if (d != null) {
      _nameController.text = d['dogName'] ?? '';
      _breedController.text = d['breed'] ?? '';
      _weightController.text = (d['dogWeight'] ?? '').toString();
      _gender = d['gender'];
      _lifeStage = d['lifeStage'];
      _coatType = d['coatType'];
      _lifestyle = d['lifestyle'];
      _health = d['healthConsiderations'];
    }

    setState(() => _loading = false);
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _saving = true);

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('profile')
        .doc('info')
        .set({
      'dogName': _nameController.text.trim(),
      'breed': _breedController.text.trim(),
      'dogWeight': double.parse(_weightController.text.trim()),
      'gender': _gender,
      'lifeStage': _lifeStage,
      'coatType': _coatType,
      'lifestyle': _lifestyle,
      'healthConsiderations': _health,
    }, SetOptions(merge: true));

    Navigator.pop(context);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2CA6A4),
        title: const Text("KennelPax"),
        leading: const BackButton(),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: Column(
                children: [
                  const SizedBox(height: 12),

                  /// MAIN CARD
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: ListView(
                        children: [
                          _styledField("Dog Name", _nameController),
                          _styledField("Breed", _breedController),

                          /// WEIGHT FIELD (LIMITED)
                          _styledField(
                            "Dog Weight (kg)",
                            _weightController,
                            isNumber: true,
                          ),

                          _styledDropdown(
                              "Gender",
                              _gender,
                              ['Male', 'Female'],
                              (v) => setState(() => _gender = v)),

                          _styledDropdown(
                              "Life Stage",
                              _lifeStage,
                              _lifeStageOptions,
                              (v) => setState(() => _lifeStage = v)),

                          _styledDropdown(
                              "Coat Type",
                              _coatType,
                              _coatTypeOptions,
                              (v) => setState(() => _coatType = v)),

                          _styledDropdown(
                              "Lifestyle",
                              _lifestyle,
                              _lifestyleOptions,
                              (v) => setState(() => _lifestyle = v)),

                          _styledDropdown(
                              "Health Considerations",
                              _health,
                              _healthOptions,
                              (v) => setState(() => _health = v)),
                        ],
                      ),
                    ),
                  ),

                  /// SAVE BUTTON
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2CA6A4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: _saving
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text(
                                "Save Profile",
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// TEXT FIELD STYLE
  Widget _styledField(String label, TextEditingController c,
      {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        const SizedBox(height: 6),
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFE8EEEE),
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextFormField(
            controller: c,
            keyboardType: isNumber ? TextInputType.number : null,
            inputFormatters: isNumber
                ? [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ]
                : null,
            decoration: const InputDecoration(border: InputBorder.none),
            validator: (v) {
              if (v == null || v.isEmpty) return "Required";

              if (isNumber) {
                final num = int.tryParse(v);
                if (num == null) return "Enter a number";
                if (num < 1 || num > 10) {
                  return "Weight must be 1–10 kg";
                }
              }

              return null;
            },
          ),
        ),
      ],
    );
  }

  /// DROPDOWN STYLE
  Widget _styledDropdown(String label, String? val, List<String> items,
      ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        const SizedBox(height: 6),
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFE8EEEE),
            borderRadius: BorderRadius.circular(14),
          ),
          child: DropdownButtonFormField<String>(
            value: items.contains(val) ? val : null,
            decoration: const InputDecoration(border: InputBorder.none),
            items: items
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: onChanged,
            validator: (v) => v == null ? "Required" : null,
          ),
        ),
      ],
    );
  }
}
