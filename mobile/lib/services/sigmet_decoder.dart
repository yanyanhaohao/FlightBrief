import 'package:intl/intl.dart';

import '../l10n/app_strings.dart';
import '../models/sigmet_models.dart';

class SigmetDecoder {
  static String hazardLabel(AppStrings l, String hazard, {String qualifier = ''}) =>
      l.hazardLabel(hazard, qualifier: qualifier);

  static List<String> detailLines(SigmetReport s, AppStrings l) {
    return [
      l.labelColon(l.fir, s.firName.isNotEmpty ? s.firName : s.firId),
      if (s.seriesId.isNotEmpty) l.labelColon(l.seriesId, s.seriesId),
      l.labelColon(l.hazardWx, hazardLabel(l, s.hazard, qualifier: s.qualifier)),
      l.labelColon(l.affectedAlt, l.sigmetAltitudeRange(s.baseFt, s.topFt)),
      l.labelColon(l.validity, l.sigmetValidity(s.validFrom, s.validTo, s.isActive)),
      if (l.sigmetMovement(s.movementDir, s.movementSpd).isNotEmpty)
        l.sigmetMovement(s.movementDir, s.movementSpd),
      if (s.receiptTime != null)
        l.labelColon(l.awcReceived, '${DateFormat('MM-dd HH:mm').format(s.receiptTime!.toUtc())} UTC'),
    ];
  }
}
