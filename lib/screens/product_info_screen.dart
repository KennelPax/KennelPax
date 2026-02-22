import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ProductInfoScreen extends StatelessWidget {
  final QueryDocumentSnapshot productDoc;

  const ProductInfoScreen({super.key, required this.productDoc});

  @override
  Widget build(BuildContext context) {
    final data = productDoc.data() as Map<String, dynamic>;

    final imageUrl = data['image_url'] ?? '';
    final name = data['name'] ?? '';
    final description = data['description'] ?? '';
    final price = data['average_price'] ?? '';
    final stock = data['stock'];
    final brand = data['brand'];
    final dogSizeLabel = data['dog_size_label'];
    final mainCategory = data['category'];
    final productCode = data['product_code'];

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => Navigator.pop(context)),
        actions: const [
          // share icon placeholder
          Padding(
            padding: EdgeInsets.only(right: 8),
            child: Icon(Icons.share),
          )
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 3 / 4,
                child: imageUrl.isNotEmpty
                    ? Image.network(imageUrl, fit: BoxFit.cover)
                    : const Center(child: Icon(Icons.image_not_supported)),
              ),
              const SizedBox(height: 16),
              Text(
                name,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '$price',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              if (mainCategory != null)
                Text('Category: $mainCategory'),
              if (brand != null) Text('Brand: $brand'),
              if (dogSizeLabel != null) Text('Dog Size: $dogSizeLabel'),
              if (stock != null) Text('Stock: $stock'),
              if (productCode != null) Text('Code: $productCode'),
              const SizedBox(height: 16),
              const Text(
                'Description:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(description),
            ],
          ),
        ),
      ),
    );
  }
}
