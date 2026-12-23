import 'package:flutter/material.dart';
import 'package:madebyhands/core/legal/terms_document.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BuyerBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: Color(0xFF8B261D)),
          title: const Text(
            'Privacy Policy',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF8B261D),
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF6EE).withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF8B261D).withValues(alpha: 0.3),
                width: 1.0,
              ),
            ),
            child: const TermsDocument(
              document: LegalDocument.privacy,
              headingColor: Color(0xFF8B261D),
              bodyColor: Color(0xFF3D000E),
              mutedColor: Color(0xFF8A8F82),
            ),
          ),
        ),
      ),
    );
  }
}
