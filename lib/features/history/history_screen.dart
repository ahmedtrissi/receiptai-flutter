import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Historique')),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🕓', style: TextStyle(fontSize: 56)),
            SizedBox(height: 16),
            Text('Historique des tickets',
              style: TextStyle(fontFamily: 'Poppins',
                  fontSize: 18, fontWeight: FontWeight.w600)),
            SizedBox(height: 8),
            Text('Disponible en Sprint 3',
              style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}