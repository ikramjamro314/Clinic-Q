import 'package:flutter/material.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ClinicQ Logo without background
        Image.asset(
          'assets/images/clinicq_logo.png',
          height: 68,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 6),
        // ClinicQ Brand Text
        const Text(
          'ClinicQ',
          style: TextStyle(
            color: Color(0xFF0F172A), // Premium dark text color
            fontWeight: FontWeight.w900,
            fontSize: 32,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        // Subtitle
        const Text(
          'Empowering your healthcare journey',
          style: TextStyle(
            color: Color(0xFF64748B), // Subtle grey subtitle
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
