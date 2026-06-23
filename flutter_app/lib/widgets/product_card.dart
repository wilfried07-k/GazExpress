import 'package:flutter/material.dart';
import '../models/models.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;

  const ProductCard({required this.product, super.key});

  Widget _buildProductImage(String imageUrl, double poids) {
    final path = imageUrl.trim();
    final isAsset = path.isNotEmpty && path.startsWith('assets/');

    return isAsset
        ? Image.asset(
            path,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _emoji(poids),
                  style: const TextStyle(fontSize: 44),
                ),
                const SizedBox(height: 6),
                Text(
                  path,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, color: Colors.red),
                ),
              ],
            ),
          )
        : Image.network(
            path,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Text(
              _emoji(poids),
              style: const TextStyle(fontSize: 44),
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        '/order',
        arguments: product,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image produit (emoji placeholder)
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0EB),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: product.imageUrl.isNotEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: _buildProductImage(product.imageUrl, product.poids),
                        )
                      : Text(
                          _emoji(product.poids),
                          style: const TextStyle(fontSize: 44),
                        ),
                ),
              ),
            ),

            // Infos
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.nom,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Color(0xFF1A1A2E),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.marque,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${product.prix.toStringAsFixed(0)} F',
                        style: const TextStyle(
                          color: Color(0xFFFF6B35),
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF6B35),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _emoji(double poids) {
    if (poids <= 6) return '🫙';
    if (poids <= 12.5) return '🛢️';
    return '⛽';
  }
}
