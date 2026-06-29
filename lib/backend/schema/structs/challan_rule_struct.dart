// ignore_for_file: unnecessary_getters_setters

import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class ChallanRuleStruct extends BaseStruct {
  ChallanRuleStruct({
    String? vehicleType,
    String? category,
    String? offenseName,
    int? fineAmount,
    String? legalSection,
    String? actionTaken,
    String? country,
    String? currency,
  })  : _vehicleType = vehicleType,
        _category = category,
        _offenseName = offenseName,
        _fineAmount = fineAmount,
        _legalSection = legalSection,
        _actionTaken = actionTaken,
        _country = country,
        _currency = currency;

  // "vehicleType" field.
  String? _vehicleType;
  String get vehicleType => _vehicleType ?? '';
  set vehicleType(String? val) => _vehicleType = val;

  bool hasVehicleType() => _vehicleType != null;

  // "category" field.
  String? _category;
  String get category => _category ?? '';
  set category(String? val) => _category = val;

  bool hasCategory() => _category != null;

  // "offenseName" field.
  String? _offenseName;
  String get offenseName => _offenseName ?? '';
  set offenseName(String? val) => _offenseName = val;

  bool hasOffenseName() => _offenseName != null;

  // "fineAmount" field.
  int? _fineAmount;
  int get fineAmount => _fineAmount ?? 0;
  set fineAmount(int? val) => _fineAmount = val;

  void incrementFineAmount(int amount) => fineAmount = fineAmount + amount;

  bool hasFineAmount() => _fineAmount != null;

  // "legalSection" field.
  String? _legalSection;
  String get legalSection => _legalSection ?? '';
  set legalSection(String? val) => _legalSection = val;

  bool hasLegalSection() => _legalSection != null;

  // "actionTaken" field.
  String? _actionTaken;
  String get actionTaken => _actionTaken ?? '';
  set actionTaken(String? val) => _actionTaken = val;

  bool hasActionTaken() => _actionTaken != null;

  // "country" field.
  String? _country;
  String get country => _country ?? '';
  set country(String? val) => _country = val;

  bool hasCountry() => _country != null;

  // "currency" field.
  String? _currency;
  String get currency => _currency ?? '';
  set currency(String? val) => _currency = val;

  bool hasCurrency() => _currency != null;

  static ChallanRuleStruct fromMap(Map<String, dynamic> data) =>
      ChallanRuleStruct(
        vehicleType: data['vehicleType'] as String?,
        category: data['category'] as String?,
        offenseName: data['offenseName'] as String?,
        fineAmount: castToType<int>(data['fineAmount']),
        legalSection: data['legalSection'] as String?,
        actionTaken: data['actionTaken'] as String?,
        country: data['country'] as String?,
        currency: data['currency'] as String?,
      );

  static ChallanRuleStruct? maybeFromMap(dynamic data) => data is Map
      ? ChallanRuleStruct.fromMap(data.cast<String, dynamic>())
      : null;

  Map<String, dynamic> toMap() => {
        'vehicleType': _vehicleType,
        'category': _category,
        'offenseName': _offenseName,
        'fineAmount': _fineAmount,
        'legalSection': _legalSection,
        'actionTaken': _actionTaken,
        'country': _country,
        'currency': _currency,
      }.withoutNulls;

  @override
  Map<String, dynamic> toSerializableMap() => {
        'vehicleType': serializeParam(
          _vehicleType,
          ParamType.String,
        ),
        'category': serializeParam(
          _category,
          ParamType.String,
        ),
        'offenseName': serializeParam(
          _offenseName,
          ParamType.String,
        ),
        'fineAmount': serializeParam(
          _fineAmount,
          ParamType.int,
        ),
        'legalSection': serializeParam(
          _legalSection,
          ParamType.String,
        ),
        'actionTaken': serializeParam(
          _actionTaken,
          ParamType.String,
        ),
        'country': serializeParam(
          _country,
          ParamType.String,
        ),
        'currency': serializeParam(
          _currency,
          ParamType.String,
        ),
      }.withoutNulls;

  static ChallanRuleStruct fromSerializableMap(Map<String, dynamic> data) =>
      ChallanRuleStruct(
        vehicleType: deserializeParam(
          data['vehicleType'],
          ParamType.String,
          false,
        ),
        category: deserializeParam(
          data['category'],
          ParamType.String,
          false,
        ),
        offenseName: deserializeParam(
          data['offenseName'],
          ParamType.String,
          false,
        ),
        fineAmount: deserializeParam(
          data['fineAmount'],
          ParamType.int,
          false,
        ),
        legalSection: deserializeParam(
          data['legalSection'],
          ParamType.String,
          false,
        ),
        actionTaken: deserializeParam(
          data['actionTaken'],
          ParamType.String,
          false,
        ),
        country: deserializeParam(
          data['country'],
          ParamType.String,
          false,
        ),
        currency: deserializeParam(
          data['currency'],
          ParamType.String,
          false,
        ),
      );

  @override
  String toString() => 'ChallanRuleStruct(${toMap()})';

  @override
  bool operator ==(Object other) {
    return other is ChallanRuleStruct &&
        vehicleType == other.vehicleType &&
        category == other.category &&
        offenseName == other.offenseName &&
        fineAmount == other.fineAmount &&
        legalSection == other.legalSection &&
        actionTaken == other.actionTaken &&
        country == other.country &&
        currency == other.currency;
  }

  @override
  int get hashCode => const ListEquality().hash([
        vehicleType,
        category,
        offenseName,
        fineAmount,
        legalSection,
        actionTaken,
        country,
        currency
      ]);
}

ChallanRuleStruct createChallanRuleStruct({
  String? vehicleType,
  String? category,
  String? offenseName,
  int? fineAmount,
  String? legalSection,
  String? actionTaken,
  String? country,
  String? currency,
}) =>
    ChallanRuleStruct(
      vehicleType: vehicleType,
      category: category,
      offenseName: offenseName,
      fineAmount: fineAmount,
      legalSection: legalSection,
      actionTaken: actionTaken,
      country: country,
      currency: currency,
    );
