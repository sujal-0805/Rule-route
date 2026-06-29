// ignore_for_file: unnecessary_getters_setters

import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class GeofenceZoneStruct extends BaseStruct {
  GeofenceZoneStruct({
    String? zoneName,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    String? restrictionAlert,
  })  : _zoneName = zoneName,
        _latitude = latitude,
        _longitude = longitude,
        _radiusMeters = radiusMeters,
        _restrictionAlert = restrictionAlert;

  // "zoneName" field.
  String? _zoneName;
  String get zoneName => _zoneName ?? '';
  set zoneName(String? val) => _zoneName = val;

  bool hasZoneName() => _zoneName != null;

  // "latitude" field.
  double? _latitude;
  double get latitude => _latitude ?? 0.0;
  set latitude(double? val) => _latitude = val;

  void incrementLatitude(double amount) => latitude = latitude + amount;

  bool hasLatitude() => _latitude != null;

  // "longitude" field.
  double? _longitude;
  double get longitude => _longitude ?? 0.0;
  set longitude(double? val) => _longitude = val;

  void incrementLongitude(double amount) => longitude = longitude + amount;

  bool hasLongitude() => _longitude != null;

  // "radiusMeters" field.
  double? _radiusMeters;
  double get radiusMeters => _radiusMeters ?? 0.0;
  set radiusMeters(double? val) => _radiusMeters = val;

  void incrementRadiusMeters(double amount) =>
      radiusMeters = radiusMeters + amount;

  bool hasRadiusMeters() => _radiusMeters != null;

  // "restrictionAlert" field.
  String? _restrictionAlert;
  String get restrictionAlert => _restrictionAlert ?? '';
  set restrictionAlert(String? val) => _restrictionAlert = val;

  bool hasRestrictionAlert() => _restrictionAlert != null;

  static GeofenceZoneStruct fromMap(Map<String, dynamic> data) =>
      GeofenceZoneStruct(
        zoneName: data['zoneName'] as String?,
        latitude: castToType<double>(data['latitude']),
        longitude: castToType<double>(data['longitude']),
        radiusMeters: castToType<double>(data['radiusMeters']),
        restrictionAlert: data['restrictionAlert'] as String?,
      );

  static GeofenceZoneStruct? maybeFromMap(dynamic data) => data is Map
      ? GeofenceZoneStruct.fromMap(data.cast<String, dynamic>())
      : null;

  Map<String, dynamic> toMap() => {
        'zoneName': _zoneName,
        'latitude': _latitude,
        'longitude': _longitude,
        'radiusMeters': _radiusMeters,
        'restrictionAlert': _restrictionAlert,
      }.withoutNulls;

  @override
  Map<String, dynamic> toSerializableMap() => {
        'zoneName': serializeParam(
          _zoneName,
          ParamType.String,
        ),
        'latitude': serializeParam(
          _latitude,
          ParamType.double,
        ),
        'longitude': serializeParam(
          _longitude,
          ParamType.double,
        ),
        'radiusMeters': serializeParam(
          _radiusMeters,
          ParamType.double,
        ),
        'restrictionAlert': serializeParam(
          _restrictionAlert,
          ParamType.String,
        ),
      }.withoutNulls;

  static GeofenceZoneStruct fromSerializableMap(Map<String, dynamic> data) =>
      GeofenceZoneStruct(
        zoneName: deserializeParam(
          data['zoneName'],
          ParamType.String,
          false,
        ),
        latitude: deserializeParam(
          data['latitude'],
          ParamType.double,
          false,
        ),
        longitude: deserializeParam(
          data['longitude'],
          ParamType.double,
          false,
        ),
        radiusMeters: deserializeParam(
          data['radiusMeters'],
          ParamType.double,
          false,
        ),
        restrictionAlert: deserializeParam(
          data['restrictionAlert'],
          ParamType.String,
          false,
        ),
      );

  @override
  String toString() => 'GeofenceZoneStruct(${toMap()})';

  @override
  bool operator ==(Object other) {
    return other is GeofenceZoneStruct &&
        zoneName == other.zoneName &&
        latitude == other.latitude &&
        longitude == other.longitude &&
        radiusMeters == other.radiusMeters &&
        restrictionAlert == other.restrictionAlert;
  }

  @override
  int get hashCode => const ListEquality()
      .hash([zoneName, latitude, longitude, radiusMeters, restrictionAlert]);
}

GeofenceZoneStruct createGeofenceZoneStruct({
  String? zoneName,
  double? latitude,
  double? longitude,
  double? radiusMeters,
  String? restrictionAlert,
}) =>
    GeofenceZoneStruct(
      zoneName: zoneName,
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
      restrictionAlert: restrictionAlert,
    );
