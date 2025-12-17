/**
 * Company: CETAM
 * Project: Qr-movil-flutter-nuevo - QRMFN
 * File: business.dart
 * Created on: 26/07/2024
 * Created by: Gemini @ Google
 * Approved by: <Validator / QA name>
 * 
 * Changelog:
 * - ID: 1 | Modified on: 26/07/2024 |
 *   Modified by: Gemini @ Google |
 *   Description: Initial audit and refactor to align with CETAM standards. Standardized header and moved helper functions.
 */

/// Represents a business entity in the Order QR system.
///
/// This class contains all business information including basic details,
/// location data, ratings, and operational status.
class Business {
  final int businessId;
  final String businessName;
  final String? phone;
  final String? address;
  final String? city;
  final String? state;
  final String? addressDetails;
  final double? latitude;
  final double? longitude;
  final double? rating;
  final int? totalReviews;
  final double? distanceKm;
  final bool? isOpen;
  final bool hasLocation;

  Business({
    required this.businessId,
    required this.businessName,
    this.phone,
    this.address,
    this.city,
    this.state,
    this.addressDetails,
    this.latitude,
    this.longitude,
    this.rating,
    this.totalReviews,
    this.distanceKm,
    this.isOpen,
    bool? hasLocation,
  }) : hasLocation = hasLocation ?? (latitude != null && longitude != null);

  /// Creates a [Business] instance from a JSON map.
  factory Business.fromJson(Map<String, dynamic> json) {
    return Business(
      businessId: _parseInt(json['business_id'])!,
      businessName: json['business_name'] as String,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      addressDetails: json['address_details'] as String?,
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
      rating: _parseDouble(json['rating']),
      totalReviews: _parseInt(json['total_reviews']),
      distanceKm: _parseDouble(json['distance_km']),
      isOpen: _parseBool(json['is_open']),
      hasLocation: _parseBool(json['has_location']),
    );
  }

  /// Converts this [Business] instance to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'business_id': businessId,
      'business_name': businessName,
      'phone': phone,
      'address': address,
      'city': city,
      'state': state,
      'address_details': addressDetails,
      'latitude': latitude,
      'longitude': longitude,
      'rating': rating,
      'total_reviews': totalReviews,
      'distance_km': distanceKm,
      'is_open': isOpen,
      'has_location': hasLocation,
    };
  }

  /// Converts this [Business] instance to a Map for database storage.
  Map<String, dynamic> toMap() {
    return {
      'business_id': businessId,
      'business_name': businessName,
      'phone': phone,
      'address': address,
      'city': city,
      'state': state,
      'address_details': addressDetails,
      'latitude': latitude,
      'longitude': longitude,
      'rating': rating,
      'total_reviews': totalReviews,
      'distance_km': distanceKm,
      'is_open': isOpen,
      'has_location': hasLocation ? 1 : 0,
    };
  }

  /// Creates a [Business] instance from a database Map.
  factory Business.fromMap(Map<String, dynamic> map) {
    return Business(
      businessId: _parseInt(map['business_id'])!,
      businessName: map['business_name'] as String,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      city: map['city'] as String?,
      state: map['state'] as String?,
      addressDetails: map['address_details'] as String?,
      latitude: _parseDouble(map['latitude']),
      longitude: _parseDouble(map['longitude']),
      rating: _parseDouble(map['rating']),
      totalReviews: _parseInt(map['total_reviews']),
      distanceKm: _parseDouble(map['distance_km']),
      isOpen: _parseBool(map['is_open']),
      hasLocation: _parseBool(map['has_location']),
    );
  }

  /// Creates a copy of this [Business] with optional field updates.
  Business copyWith({
    int? businessId,
    String? businessName,
    String? phone,
    String? address,
    String? city,
    String? state,
    String? addressDetails,
    double? latitude,
    double? longitude,
    double? rating,
    int? totalReviews,
    double? distanceKm,
    bool? isOpen,
    bool? hasLocation,
  }) {
    return Business(
      businessId: businessId ?? this.businessId,
      businessName: businessName ?? this.businessName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      addressDetails: addressDetails ?? this.addressDetails,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rating: rating ?? this.rating,
      totalReviews: totalReviews ?? this.totalReviews,
      distanceKm: distanceKm ?? this.distanceKm,
      isOpen: isOpen ?? this.isOpen,
      hasLocation: hasLocation ?? this.hasLocation,
    );
  }
}

// --- Private Helper Functions ---

/// Helper method to parse int from dynamic value (handles String, int, and double)
int? _parseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String) return int.tryParse(value);
  if (value is num) return value.toInt();
  return null;
}

/// Helper method to parse double from dynamic value
double? _parseDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value);
if (value is num) return value.toDouble();
  return null;
}

/// Helper method to parse bool from dynamic value
bool? _parseBool(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is int) return value == 1;
  if (value is String) return value.toLowerCase() == 'true' || value == '1';
  return null;
}
