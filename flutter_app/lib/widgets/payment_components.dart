import 'package:flutter/material.dart';

class PaymentLoader extends StatelessWidget {
  const PaymentLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: Color.fromRGBO(255, 107, 53, 0.1),
        shape: BoxShape.circle,
      ),
      child: const Center(
        child: CircularProgressIndicator(color: Color(0xFFFF6B35), strokeWidth: 3),
      ),
    );
  }
}

class PaymentWaiting extends StatelessWidget {
  final String icon;
  const PaymentWaiting({required this.icon, super.key});

  @override
  Widget build(BuildContext context) {
    return Text(icon, style: const TextStyle(fontSize: 64));
  }
}

class PaymentSuccess extends StatelessWidget {
  const PaymentSuccess({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: const BoxDecoration(color: Color(0xFF2ECC71), shape: BoxShape.circle),
      child: const Icon(Icons.check, color: Colors.white, size: 44),
    );
  }
}

class PollingIndicator extends StatelessWidget {
  final int count;
  const PollingIndicator({required this.count, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Vérification ${count}/15',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: count / 15,
          backgroundColor: Colors.grey.shade200,
          color: const Color(0xFFFF6B35),
          minHeight: 6,
        ),
      ],
    );
  }
}
