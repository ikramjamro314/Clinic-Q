import 'package:flutter/material.dart';
import '../../domain/entities/doctor_entity.dart';

class DoctorProfileStatsBar extends StatelessWidget {
  final DoctorEntity doctor;

  const DoctorProfileStatsBar({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9), // Soft reference background
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          _buildStatColumn(
            'Rs. ${doctor.price.toInt()}',
            'Consultation',
          ),
          _buildStatDivider(),
          _buildStatColumn(
            '${doctor.durationMinutes} mins',
            'Avg Duration',
          ),
          _buildStatDivider(),
          _buildStatColumn(
            '${doctor.maxTokensPerDay ?? 30} max',
            'Daily Tokens',
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String value, String label) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(
      height: 28,
      width: 1,
      color: const Color(0xFFCBD5E1),
    );
  }
}
