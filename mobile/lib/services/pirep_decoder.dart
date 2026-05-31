import 'package:intl/intl.dart';

import '../l10n/app_strings.dart';
import '../models/pirep_models.dart';

class PirepDecoder {
  static String typeLabel(AppStrings l, PirepReport r) =>
      l.pirepTypeLabel(urgent: r.isUrgent, airep: r.isAirep);

  static List<String> detailLines(AppStrings l, RoutePirepMatch m) {
    final r = m.report;
    final fmt = DateFormat('MM-dd HH:mm');
    return [
      l.labelColon(l.pirepTypeLabelField, typeLabel(l, r)),
      l.labelColon(l.obsTime, '${fmt.format(r.obsTime.toUtc())} UTC'),
      if (r.receiptTime != null)
        l.labelColon(l.awcReceived, '${fmt.format(r.receiptTime!.toUtc())} UTC'),
      l.labelColon(
        l.position,
        '${r.point.lat.toStringAsFixed(2)}°, ${r.point.lon.toStringAsFixed(2)}°',
      ),
      l.distanceFromRouteNm(m.distanceNm.round()),
      l.labelColon(l.isEn ? 'Flight level' : '飞行高度', l.pirepFlLevel(r.fltLvl, r.fltLvlType)),
      if (r.acType.isNotEmpty) l.labelColon(l.aircraft, r.acType),
      if (r.icaoId.isNotEmpty) l.labelColon(l.station, r.icaoId),
      l.pirepIcingLine(r.hasIcing, r.icgInt1, r.icgType1, r.icgBas1, r.icgTop1, r.icgInt2),
      l.pirepTurbLine(r.hasTurbulence, r.tbInt1, r.tbType1, r.tbFreq1, r.tbBas1, r.tbTop1, r.tbInt2),
      if (r.wxString.isNotEmpty) l.labelColon(l.weather, r.wxString),
    ];
  }

  static String summaryTitle(AppStrings l, RoutePirepMatch m) {
    final r = m.report;
    return l.pirepSummaryTitle(
      urgent: r.isUrgent,
      hasIcing: r.hasIcing,
      hasTurb: r.hasTurbulence,
      hasWx: r.hasSignificantWx,
      wxString: r.wxString,
      airep: r.isAirep,
    );
  }
}
