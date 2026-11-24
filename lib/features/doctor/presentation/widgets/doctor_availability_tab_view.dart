import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../../../core/utils/time_utils.dart';
import '../../domain/entities/doctor_entity.dart';

class DoctorAvailabilityTabView extends StatefulWidget {
  final DoctorEntity doctor;

  const DoctorAvailabilityTabView({super.key, required this.doctor});

  @override
  State<DoctorAvailabilityTabView> createState() =>
      _DoctorAvailabilityTabViewState();
}

class _DoctorAvailabilityTabViewState extends State<DoctorAvailabilityTabView> {
  late String _selectedDayKey;

  static const List<Map<String, String>> _weekdays = [
    {'key': 'mon', 'name': 'Mon', 'fullName': 'Monday'},
    {'key': 'tue', 'name': 'Tue', 'fullName': 'Tuesday'},
    {'key': 'wed', 'name': 'Wed', 'fullName': 'Wednesday'},
    {'key': 'thu', 'name': 'Thu', 'fullName': 'Thursday'},
    {'key': 'fri', 'name': 'Fri', 'fullName': 'Friday'},
    {'key': 'sat', 'name': 'Sat', 'fullName': 'Saturday'},
    {'key': 'sun', 'name': 'Sun', 'fullName': 'Sunday'},
  ];

  @override
  void initState() {
    super.initState();
    // Default selected day: current weekday or first working day
    final todayWeekdayIndex = (DateTime.now().weekday - 1).clamp(0, 6);
    final todayKey = _weekdays[todayWeekdayIndex]['key']!;

    final normalizedWorkingDays = widget.doctor.workingDays
        .map((d) => d.toLowerCase().trim())
        .toSet();

    if (normalizedWorkingDays.isEmpty ||
        normalizedWorkingDays.any((wd) => wd.startsWith(todayKey))) {
      _selectedDayKey = todayKey;
    } else {
      // Find first available working day, fallback to todayKey
      final firstWorking = _weekdays.firstWhere(
        (d) => normalizedWorkingDays.any((wd) => wd.startsWith(d['key']!)),
        orElse: () => _weekdays[todayWeekdayIndex],
      );
      _selectedDayKey = firstWorking['key']!;
    }
  }

  bool _isWorkingDay(String key) {
    final normalizedWorkingDays = widget.doctor.workingDays
        .map((d) => d.toLowerCase().trim())
        .toSet();
    if (normalizedWorkingDays.isEmpty) return true;
    return normalizedWorkingDays.any(
      (wd) => wd.startsWith(key) || wd == key,
    );
  }

  @override
  Widget build(BuildContext context) {
    final doctor = widget.doctor;
    final timingsDisplay = TimeUtils.formatTimeRange(
      doctor.startTime ?? '09:00',
      doctor.endTime ?? '14:00',
    );

    final selectedDayInfo = _weekdays.firstWhere(
      (d) => d['key'] == _selectedDayKey,
      orElse: () => _weekdays.first,
    );
    final isSelectedDayWorking = _isWorkingDay(_selectedDayKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Weekly Schedule',
          style: TextStyle(
            color: ClinicQColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Select a day to view consultation hours and availability.',
          style: TextStyle(
            color: ClinicQColors.textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),

        // 1. Weekly Days Selection Strip (Day Name + Open/Off without dots)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ClinicQColors.cardBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: _weekdays.map((day) {
                final key = day['key']!;
                final isSelected = key == _selectedDayKey;
                final isWorking = _isWorkingDay(key);

                return _buildDayCard(
                  dayName: day['name']!,
                  isSelected: isSelected,
                  isWorking: isWorking,
                  onTap: () {
                    setState(() {
                      _selectedDayKey = key;
                    });
                  },
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 2. Selected Day Shift & Hours Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ClinicQColors.cardBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isSelectedDayWorking
                          ? ClinicQColors.primaryTeal.withValues(alpha: 0.1)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isSelectedDayWorking
                          ? Icons.schedule_rounded
                          : Icons.event_busy_rounded,
                      color: isSelectedDayWorking
                          ? ClinicQColors.primaryTeal
                          : const Color(0xFF94A3B8),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${selectedDayInfo['fullName']} Shift',
                          style: const TextStyle(
                            color: ClinicQColors.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isSelectedDayWorking
                              ? 'Outpatient Consultations'
                              : 'Doctor is off duty',
                          style: const TextStyle(
                            color: ClinicQColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSelectedDayWorking
                          ? const Color(0xFFD1FAE5)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: isSelectedDayWorking
                              ? const Color(0xFF059669)
                              : const Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isSelectedDayWorking ? 'Available' : 'Off Day',
                          style: TextStyle(
                            color: isSelectedDayWorking
                                ? const Color(0xFF047857)
                                : const Color(0xFF64748B),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (isSelectedDayWorking)
                // Timings Container
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time_filled_rounded,
                        size: 16,
                        color: ClinicQColors.primaryTeal,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          timingsDisplay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ClinicQColors.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '~${doctor.durationMinutes}m / patient',
                          style: const TextStyle(
                            color: Color(0xFF0369A1),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Dr. ${doctor.name} does not take appointments on ${selectedDayInfo['fullName']}s. Please choose an active day to book a token.',
                          style: const TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDayCard({
    required String dayName,
    required bool isSelected,
    required bool isWorking,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(right: 8),
        width: 54,
        height: 66,
        decoration: BoxDecoration(
          color: isSelected
              ? ClinicQColors.primaryTeal
              : isWorking
                  ? Colors.white
                  : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? ClinicQColors.primaryTeal
                : isWorking
                    ? const Color(0xFFE2E8F0)
                    : const Color(0xFFF1F5F9),
            width: isSelected ? 1.5 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: ClinicQColors.primaryTeal.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Day Name (e.g. Thu)
            Text(
              dayName,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isSelected
                    ? Colors.white
                    : isWorking
                        ? ClinicQColors.textPrimary
                        : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 4),
            // Status text (Open / Off)
            Text(
              isWorking ? 'Open' : 'Off',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.9)
                    : isWorking
                        ? ClinicQColors.primaryTeal
                        : const Color(0xFFCBD5E1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
