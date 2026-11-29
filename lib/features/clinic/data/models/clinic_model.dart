import '../../../../core/utils/json_list_parser.dart';
import '../../domain/entities/clinic_entity.dart';

class ClinicModel extends ClinicEntity {
  const ClinicModel({
    required super.id,
    required super.name,
    super.imageUrl,
    required super.specialtyTag,
    required super.rating,
    required super.reviewCount,
    required super.openingHours,
    required super.address,
    required super.doctorCount,
    required super.phone,
    required super.patientCount,
    required super.specialistCount,
    required super.yearsExperience,
    super.isOpen = true,
    super.ownerId,
    super.clinicName,
    super.tagline,
    super.description,
    super.city,
    super.state,
    super.zipCode,
    super.email,
    super.website,
    super.openTime,
    super.closeTime,
    super.workingDays,
    super.specialties,
    super.facilities,
    super.emergencyServices,
    super.createdAt,
    super.updatedAt,
  });

  factory ClinicModel.fromJson(Map<String, dynamic> json) {
    final rawSpecialties = parseStringList(json['specialties']);
    final rawWorkingDays = parseStringList(json['workingDays']);
    final rawFacilities = parseStringList(json['facilities']);

    final open = json['openTime'] as String? ?? '';
    final close = json['closeTime'] as String? ?? '';
    final computedOpeningHours = (open.isNotEmpty && close.isNotEmpty)
        ? '${rawWorkingDays.isNotEmpty ? rawWorkingDays.join(', ') : 'Daily'}: $open - $close'
        : (json['openingHours'] as String? ?? '09:00 - 21:00');

    final clinicTitle = (json['clinicName'] as String?)?.trim().isNotEmpty == true
        ? (json['clinicName'] as String).trim()
        : ((json['name'] as String?)?.trim().isNotEmpty == true
            ? (json['name'] as String).trim()
            : 'Clinic');

    final rawImageUrl = json['imageUrl'] as String? ??
        json['photoUrl'] as String? ??
        json['image'] as String? ??
        json['logo'] as String?;

    final ratingVal = (json['rating'] as num?)?.toDouble() ??
        (json['avgRating'] as num?)?.toDouble() ??
        0.0;

    final reviewCountVal = (json['reviewCount'] as num?)?.toInt() ??
        (json['totalReviews'] as num?)?.toInt() ??
        (json['reviewsCount'] as num?)?.toInt() ??
        0;

    final doctorCountVal = (json['doctorCount'] as num?)?.toInt() ??
        (json['totalDoctors'] as num?)?.toInt() ??
        (json['doctors'] is List ? (json['doctors'] as List).length : 0);

    final phoneVal = json['phone'] as String? ??
        json['phoneNumber'] as String? ??
        json['contactNumber'] as String? ??
        '';

    final patientCountVal = json['patientCount'] as String? ??
        (reviewCountVal > 0 ? '${reviewCountVal * 3}+' : '50+');

    final specialistCountVal = json['specialistCount'] as String? ??
        (rawSpecialties.isNotEmpty ? '${rawSpecialties.length}' : '1+');

    final yearsExpVal = json['yearsExperience'] as String? ??
        (json['experienceYears'] != null
            ? '${json['experienceYears']}Yrs+'
            : '5Yrs+');

    bool isOpenVal = true;
    if (json['isOpen'] != null) {
      isOpenVal = json['isOpen'] as bool;
    } else if (rawWorkingDays.isNotEmpty) {
      const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final todayName = weekdays[DateTime.now().weekday - 1];
      final worksToday = rawWorkingDays.any(
        (d) =>
            d.toLowerCase().startsWith(todayName.toLowerCase().substring(0, 3)),
      );
      isOpenVal = worksToday;
    }

    final parsedId = (json['id'] ??
            json['_id'] ??
            json['clinicId'] ??
            json['clinic_id'])
        ?.toString() ??
        '';

    return ClinicModel(
      id: parsedId,
      name: clinicTitle,
      imageUrl: rawImageUrl,
      specialtyTag: rawSpecialties.isNotEmpty ? rawSpecialties.first : 'General',
      rating: ratingVal,
      reviewCount: reviewCountVal,
      openingHours: computedOpeningHours,
      address: json['address'] as String? ?? '',
      doctorCount: doctorCountVal,
      phone: phoneVal,
      patientCount: patientCountVal,
      specialistCount: specialistCountVal,
      yearsExperience: yearsExpVal,
      isOpen: isOpenVal,
      ownerId: json['ownerId'] as String?,
      clinicName: clinicTitle,
      tagline: json['tagline'] as String?,
      description: json['description'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      zipCode: json['zipCode'] as String?,
      email: json['email'] as String?,
      website: json['website'] as String?,
      openTime: json['openTime'] as String?,
      closeTime: json['closeTime'] as String?,
      workingDays: rawWorkingDays,
      specialties: rawSpecialties,
      facilities: rawFacilities,
      emergencyServices: json['emergencyServices'] as bool? ?? false,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
      'specialtyTag': specialtyTag,
      'rating': rating,
      'reviewCount': reviewCount,
      'openingHours': openingHours,
      'address': address,
      'doctorCount': doctorCount,
      'phone': phone,
      'patientCount': patientCount,
      'specialistCount': specialistCount,
      'yearsExperience': yearsExperience,
      'isOpen': isOpen,
      'ownerId': ownerId,
      'clinicName': clinicName,
      'tagline': tagline,
      'description': description,
      'city': city,
      'state': state,
      'zipCode': zipCode,
      'email': email,
      'website': website,
      'openTime': openTime,
      'closeTime': closeTime,
      'workingDays': workingDays,
      'specialties': specialties,
      'facilities': facilities,
      'emergencyServices': emergencyServices,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory ClinicModel.fromEntity(ClinicEntity entity) {
    return ClinicModel(
      id: entity.id,
      name: entity.name,
      imageUrl: entity.imageUrl,
      specialtyTag: entity.specialtyTag,
      rating: entity.rating,
      reviewCount: entity.reviewCount,
      openingHours: entity.openingHours,
      address: entity.address,
      doctorCount: entity.doctorCount,
      phone: entity.phone,
      patientCount: entity.patientCount,
      specialistCount: entity.specialistCount,
      yearsExperience: entity.yearsExperience,
      isOpen: entity.isOpen,
      ownerId: entity.ownerId,
      clinicName: entity.clinicName,
      tagline: entity.tagline,
      description: entity.description,
      city: entity.city,
      state: entity.state,
      zipCode: entity.zipCode,
      email: entity.email,
      website: entity.website,
      openTime: entity.openTime,
      closeTime: entity.closeTime,
      workingDays: entity.workingDays,
      specialties: entity.specialties,
      facilities: entity.facilities,
      emergencyServices: entity.emergencyServices,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
