import '../models/sigmet_models.dart';

class PirepReport {
  PirepReport({
    required this.pirepType,
    required this.point,
    required this.obsTime,
    this.receiptTime,
    this.icaoId = '',
    this.acType = '',
    this.fltLvl,
    this.fltLvlType = '',
    this.wxString = '',
    this.icgInt1 = '',
    this.icgType1 = '',
    this.icgBas1,
    this.icgTop1,
    this.icgInt2 = '',
    this.tbInt1 = '',
    this.tbType1 = '',
    this.tbFreq1 = '',
    this.tbBas1,
    this.tbTop1,
    this.tbInt2 = '',
    this.rawOb = '',
  });

  final String pirepType;
  final GeoPoint point;
  final DateTime obsTime;
  final DateTime? receiptTime;
  final String icaoId;
  final String acType;
  final int? fltLvl;
  final String fltLvlType;
  final String wxString;
  final String icgInt1;
  final String icgType1;
  final int? icgBas1;
  final int? icgTop1;
  final String icgInt2;
  final String tbInt1;
  final String tbType1;
  final String tbFreq1;
  final int? tbBas1;
  final int? tbTop1;
  final String tbInt2;
  final String rawOb;

  bool get isAirep => pirepType.toUpperCase().contains('AIREP');

  bool get isUrgent => pirepType.toUpperCase().contains('URGENT');

  bool get hasIcing => !_isNegOrEmpty(icgInt1) || !_isNegOrEmpty(icgInt2);

  bool get hasTurbulence => !_isNegOrEmpty(tbInt1) || !_isNegOrEmpty(tbInt2);

  bool get hasSignificantWx => wxString.trim().isNotEmpty && !_isNegOrEmpty(wxString);

  /// Red-warning style marker on map.
  bool get isHazardous => isUrgent || hasIcing || hasTurbulence || hasSignificantWx;

  static bool _isNegOrEmpty(String s) {
    final u = s.trim().toUpperCase();
    if (u.isEmpty) return true;
    if (u == 'NONE') return true;
    if (u.contains('NEG')) return true;
    return false;
  }
}

class RoutePirepMatch {
  RoutePirepMatch({required this.report, required this.distanceNm});

  final PirepReport report;
  final double distanceNm;
}
