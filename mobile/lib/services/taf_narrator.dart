import '../l10n/app_strings.dart';

/// Turns raw TAF change-group / TX-TN tokens into readable sentences.
class TafNarrator {
  TafNarrator._();

  static String narrate(String rawGroup, AppStrings l) {
    final g = rawGroup.trim();
    if (g.isEmpty) return g;

    final upper = g.toUpperCase();
    if (upper.startsWith('TX')) return _narrateTempExtreme(g, isMax: true, l: l);
    if (upper.startsWith('TN')) return _narrateTempExtreme(g, isMax: false, l: l);
    if (upper.startsWith('TEMPO')) return _narrateTempo(g, l);
    if (upper.startsWith('BECMG')) return _narrateBecmg(g, l);
    if (RegExp(r'^PROB\d{2}', caseSensitive: false).hasMatch(g)) return _narrateProb(g, l);
    if (upper.startsWith('FM')) return _narrateFm(g, l);
    return _describeWxBody(g, l);
  }

  static String _narrateTempExtreme(String token, {required bool isMax, required AppStrings l}) {
    final m = RegExp(r'^T[XN](\d{2})/(\d{2})(\d{2})Z', caseSensitive: false).firstMatch(token);
    if (m == null) return token;
    final temp = int.parse(m.group(1)!);
    final day = int.parse(m.group(2)!);
    final hour = int.parse(m.group(3)!);
    final when = l.tafTimeOnDay(day, hour);
    return isMax ? l.tafMaxTemp(temp, when) : l.tafMinTemp(temp, when);
  }

  static String _narrateTempo(String group, AppStrings l) {
    final m = RegExp(r'^TEMPO\s+(\d{4}/\d{4})\s*(.*)$', caseSensitive: false).firstMatch(group);
    if (m == null) return _describeWxBody(group, l);
    final period = _formatPeriod(m.group(1)!, l);
    final body = m.group(2)!.trim();
    return l.tafTempoLine(period, _describeWxBody(body, l, allowEmpty: true));
  }

  static String _narrateBecmg(String group, AppStrings l) {
    final m = RegExp(r'^BECMG\s+(\d{4}/\d{4})\s*(.*)$', caseSensitive: false).firstMatch(group);
    if (m == null) return _describeWxBody(group, l);
    final period = _formatPeriod(m.group(1)!, l);
    final body = m.group(2)!.trim();
    return l.tafBecmgLine(period, _describeWxBody(body, l, allowEmpty: true));
  }

  static String _narrateProb(String group, AppStrings l) {
    final m = RegExp(r'^PROB(\d{2})\s+(TEMPO\s+\d{4}/\d{4}\s*)?(.*)$', caseSensitive: false).firstMatch(group);
    if (m == null) return _describeWxBody(group, l);
    final prob = int.parse(m.group(1)!);
    final rest = m.group(3)!.trim();
    final tempo = m.group(2)?.trim();
    if (tempo != null && tempo.isNotEmpty) {
      final tm = RegExp(r'TEMPO\s+(\d{4}/\d{4})', caseSensitive: false).firstMatch(tempo);
      if (tm != null) {
        return l.tafProbTempoLine(prob, _formatPeriod(tm.group(1)!, l), _describeWxBody(rest, l, allowEmpty: true));
      }
    }
    return l.tafProbLine(prob, _describeWxBody(rest, l, allowEmpty: true));
  }

  static String _narrateFm(String group, AppStrings l) {
    final m = RegExp(r'^FM(\d{2})(\d{2})(\d{2})?\s*(.*)$', caseSensitive: false).firstMatch(group);
    if (m == null) return _describeWxBody(group, l);
    final day = int.parse(m.group(1)!);
    final hour = int.parse(m.group(2)!);
    final minute = m.group(3) != null ? int.parse(m.group(3)!) : 0;
    final when = l.tafFromTime(day, hour, minute: minute);
    return l.tafFmLine(when, _describeWxBody(m.group(4)!.trim(), l, allowEmpty: true));
  }

  static String _formatPeriod(String ddhhDdhh, AppStrings l) {
    final parts = ddhhDdhh.split('/');
    if (parts.length != 2) return ddhhDdhh;
    return l.tafPeriod(
      int.parse(parts[0].substring(0, 2)),
      int.parse(parts[0].substring(2, 4)),
      int.parse(parts[1].substring(0, 2)),
      int.parse(parts[1].substring(2, 4)),
    );
  }

  static String _describeWxBody(String body, AppStrings l, {bool allowEmpty = false}) {
    if (body.isEmpty) return allowEmpty ? l.tafNoDetail : body;

    final parts = <String>[];
    final cavok = RegExp(r'\bCAVOK\b').hasMatch(body);

    final wind = RegExp(r'\b(VRB|\d{3})(\d{2,3})(G(\d{2,3}))?\s*(KT|MPS)\b').firstMatch(body);
    if (wind != null) {
      final varW = RegExp(r'\b(\d{3})V(\d{3})\b').firstMatch(body);
      parts.add(l.tafWindPhrase(
        wind.group(1)!,
        int.parse(wind.group(2)!),
        wind.group(5)!.toUpperCase() == 'MPS',
        gust: wind.group(4) != null ? int.parse(wind.group(4)!) : null,
        varFrom: varW?.group(1),
        varTo: varW?.group(2),
      ));
    }

    if (cavok) {
      parts.add(l.tafCavokPhrase);
    } else {
      final vis = _parseVisPhrase(body, l);
      if (vis.isNotEmpty) parts.add(vis);
    }

    final wx = _parseWxTokens(body, l);
    if (wx.isNotEmpty) parts.add(wx);

    final clouds = _parseCloudPhrase(body, l);
    if (clouds.isNotEmpty) parts.add(clouds);

    if (parts.isEmpty) return allowEmpty ? l.tafNoDetail : body;
    return parts.join(l.isEn ? '; ' : '；');
  }

  static String _parseVisPhrase(String body, AppStrings l) {
    var rest = body;
    rest = rest.replaceFirst(RegExp(r'\b(VRB|\d{3})\d{2,3}(G\d{2,3})?\s*(KT|MPS)\b'), '');
    rest = rest.replaceFirst(RegExp(r'\b\d{3}V\d{3}\b'), '');
    final sm = RegExp(r'\b(P?\d+(?:/\d+)?SM)\b').firstMatch(rest);
    if (sm != null) return l.visibilityValue(sm.group(1)!);
    final m = RegExp(r'\b(\d{4})\b').firstMatch(rest);
    if (m != null) return l.tafVisMeters(int.parse(m.group(1)!));
    return '';
  }

  static String _parseWxTokens(String body, AppStrings l) {
    final found = <String>[];
    final re = RegExp(
      r'\b(?:(\+|-)?(?:VC)?(?:RE|MI|BC|PR|DR|BL|SH|FZ)?(?:DZ|RA|SN|SG|IC|PL|GR|GS|UP|BR|FG|FU|VA|DU|SA|HZ|PY|PO|SQ|FC|SS|DS|NSW|TS)+)\b',
    );
    for (final m in re.allMatches(body)) {
      final token = m.group(0)!;
      if (RegExp(r'^(FEW|SCT|BKN|OVC|VV|CAVOK|NOSIG)$').hasMatch(token)) continue;
      final phrase = l.wxPhenomenon(token);
      if (phrase.isNotEmpty && !found.contains(phrase)) found.add(phrase);
    }
    return found.join(l.isEn ? ', ' : '，');
  }

  static String _parseCloudPhrase(String body, AppStrings l) {
    final layers = RegExp(r'\b(FEW|SCT|BKN|OVC|VV|SKC|CLR|NSC)(\d{3})?(CB|TCU)?\b').allMatches(body);
    if (layers.isEmpty) return '';
    return layers.map((m) => l.tafCloudLayer(m.group(1)!, m.group(2), m.group(3))).join(l.isEn ? ', ' : '，');
  }
}
