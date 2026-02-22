import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RecommendationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Map<String, dynamic>?> getCurrentDogProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('profile')
        .doc('info')
        .get();

    return doc.data() as Map<String, dynamic>?;
  }

  Map<String, String> profileToCodes(Map<String, dynamic> profile) {
    final lifeStage = profile['life_stage'] ?? '';
    final breedSize = profile['breed_size'] ?? '';
    final coatType = profile['coat_type'] ?? '';
    final lifestyle = profile['lifestyle'] ?? '';
    final health = profile['health_considerations'] ?? '';

    String lifeStageCode;
    if (lifeStage.startsWith('Puppy')) {
      lifeStageCode = 'PU';
    } else if (lifeStage.startsWith('Adult')) {
      lifeStageCode = 'AD';
    } else if (lifeStage.startsWith('Senior')) {
      lifeStageCode = 'SE';
    } else {
      lifeStageCode = 'LI';
    }

    String breedSizeCode;
    switch (breedSize) {
      case 'Small':
        breedSizeCode = 'SM';
        break;
      case 'Medium':
        breedSizeCode = 'ME';
        break;
      case 'Large':
        breedSizeCode = 'LA';
        break;
      case 'Giant':
        breedSizeCode = 'GI';
        break;
      default:
        breedSizeCode = 'BS';
    }

    String coatTypeCode;
    switch (coatType) {
      case 'Short-haired':
        coatTypeCode = 'SH';
        break;
      case 'Long-haired':
        coatTypeCode = 'LH';
        break;
      case 'Hypoallergenic':
        coatTypeCode = 'HY';
        break;
      default:
        coatTypeCode = 'CT';
    }

    String lifestyleCode;
    if (lifestyle.startsWith('Working')) {
      lifestyleCode = 'WS';
    } else if (lifestyle.startsWith('Companion')) {
      lifestyleCode = 'CO';
    } else {
      lifestyleCode = 'LS';
    }

    String healthCode;
    if (health.startsWith('None')) {
      healthCode = 'NO';
    } else if (health.startsWith('Brachycephalic')) {
      healthCode = 'BR';
    } else if (health.startsWith('Joint')) {
      healthCode = 'JM';
    } else if (health.startsWith('Allergies')) {
      healthCode = 'AS';
    } else {
      healthCode = 'NO';
    }

    return {
      'life': lifeStageCode,
      'size': breedSizeCode,
      'coat': coatTypeCode,
      'lifeStyle': lifestyleCode,
      'health': healthCode,
    };
  }

  bool productMatchesProfile(String productCode, Map<String, String> dogCodes) {
    final parts = productCode.split('-');
    if (parts.length < 5) return false;

    final lifeStage = parts[0];  // e.g. "PU", "AD", "LI", or "ADSE"
    final breedSize = parts[1];  // e.g. "SM", "BS", "SMME", "LAGI"
    final coatType = parts[2];
    final lifestyle = parts[3];
    final health = parts[4];

    final dogLife = dogCodes['life']!;
    final dogSize = dogCodes['size']!;
    final dogCoat = dogCodes['coat']!;
    final dogLifestyle = dogCodes['lifeStyle']!;
    final dogHealth = dogCodes['health']!;

    bool matchesMulti(String pattern, String dogCode, String anyCode) {
      if (pattern == anyCode) return true;          // LI, BS, CT, LS
      if (pattern == dogCode) return true;          // exact match
      return pattern.contains(dogCode);             // e.g. "ADSE".contains("AD")
    }

    final lifeStageOk = matchesMulti(lifeStage, dogLife, 'LI');
    final sizeOk = matchesMulti(breedSize, dogSize, 'BS');
    final coatOk = matchesMulti(coatType, dogCoat, 'CT');
    final lifestyleOk = matchesMulti(lifestyle, dogLifestyle, 'LS');

    bool healthOk;
    if (health == 'NOBRJMAS') {
      healthOk = true; // good for all
    } else {
      healthOk = health == dogHealth ||
          (health == 'NO' && dogHealth == 'NO');
    }

    return lifeStageOk && sizeOk && coatOk && lifestyleOk && healthOk;
  }

  Future<List<QueryDocumentSnapshot>> getRecommendedProducts({
    String? mainCategoryFilter,
  }) async {
    final profile = await getCurrentDogProfile();
    if (profile == null) return [];

    final dogCodes = profileToCodes(profile);

    Query query = _firestore.collection('products');
    if (mainCategoryFilter != null) {
      query = query.where('category', isEqualTo: mainCategoryFilter);
    }
    final snap = await query.get();

    final recommended = <QueryDocumentSnapshot>[];

    for (final doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final code = (data['product_code'] ?? '').toString();
      if (code.isEmpty) continue;

      if (productMatchesProfile(code, dogCodes)) {
        recommended.add(doc);
      }
    }

    return recommended;
  }
}
