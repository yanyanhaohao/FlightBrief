import '../models/weather_models.dart';

/// AWC JSON + raw 报文解码（优先 AWC 结构化字段，raw 补全/纠正）。
DecodedMetar decodeMetarFromAwc(Map<String, dynamic> rec, String icao, {String languageCode = 'zh'}) {
  final raw = (rec['rawOb'] ?? rec['rawMETAR'] ?? '').toString();
  var obs = _fmtTime(rec['reportTime'] ?? rec['obsTime']);

  var windDir = _s(rec['wdir']);
  var windSpd = _s(rec['wspd']);
  var gust = _s(rec['wgst']);
  var windUnit = 'kt';
  var varFrom = '';
  var varTo = '';
  var vis = _s(rec['visib']);
  var wx = _s(rec['wxString']);
  var clouds = _cloudsFromAwc(rec['clouds']);
  var temp = _s(rec['temp']);
  var dew = _s(rec['dewp']);
  var alt = _s(rec['altim']);
  var flt = _s(rec['fltCat'] ?? rec['flightCategory']);

  if (raw.isNotEmpty) {
    final parsed = _parseMetarRaw(raw);
    windDir = _pick(windDir, parsed.windDir);
    windSpd = _pick(windSpd, parsed.windSpd);
    gust = _pick(gust, parsed.gust);
    if (parsed.windUnit.isNotEmpty) windUnit = parsed.windUnit;
    varFrom = parsed.varFrom;
    varTo = parsed.varTo;
    vis = _pickVis(vis, parsed.visibility, raw);
    wx = _pick(wx, parsed.weather);
    clouds = _pickClouds(clouds, parsed.clouds, raw);
    temp = _pick(temp, parsed.temperature);
    dew = _pick(dew, parsed.dewpoint);
    alt = _pick(alt, parsed.altimeter);
  }

  return DecodedMetar(
    icao: (rec['icaoId'] ?? rec['stationId'] ?? icao).toString().toUpperCase(),
    obsTime: obs,
    wind: _windLabel(windDir, windSpd, gust, unit: windUnit, varFrom: varFrom, varTo: varTo, languageCode: languageCode),
    visibility: vis.isEmpty ? '—' : vis,
    weather: _weatherLabel(wx, raw),
    clouds: clouds.isEmpty ? '—' : clouds,
    temperature: temp.isEmpty ? '—' : '$temp °C',
    dewpoint: dew.isEmpty ? '—' : '$dew °C',
    altimeter: alt.isEmpty ? '—' : _altimeterLabel(alt, raw),
    flightRules: flt.isEmpty ? '—' : flt,
    trend: _parseMetarTrend(raw),
    raw: raw,
  );
}

DecodedTaf decodeTafFromAwc(Map<String, dynamic> rec, String icao, {String languageCode = 'zh'}) {
  final raw = (rec['rawTAF'] ?? rec['rawOb'] ?? '').toString();
  final issue = _fmtTime(rec['issueTime'] ?? rec['obsTime']);
  final validFrom = _fmtTime(rec['validTimeFrom']);
  final validTo = _fmtTime(rec['validTimeTo']);

  var windDir = _s(rec['wdir']);
  var windSpd = _s(rec['wspd']);
  var windUnit = 'kt';
  var varFrom = '';
  var varTo = '';
  var vis = _s(rec['visib']);
  var wx = _s(rec['wxString']);
  var clouds = _cloudsFromAwc(rec['clouds']);

  var tempExtremes = <String>[];
  var changeGroups = <String>[];

  if (raw.isNotEmpty) {
    final parsed = _parseTafRaw(raw);
    windDir = _pick(windDir, parsed.windDir);
    windSpd = _pick(windSpd, parsed.windSpd);
    if (parsed.windUnit.isNotEmpty) windUnit = parsed.windUnit;
    varFrom = parsed.varFrom;
    varTo = parsed.varTo;
    vis = _pickVis(vis, parsed.visibility, raw);
    wx = _pick(wx, parsed.weather);
    clouds = _pickClouds(clouds, parsed.clouds, raw);
    tempExtremes = parsed.tempExtremes;
    changeGroups = parsed.changeGroups;
  }

  return DecodedTaf(
    icao: (rec['icaoId'] ?? rec['stationId'] ?? icao).toString().toUpperCase(),
    issueTime: issue.isEmpty ? '—' : issue,
    validFrom: validFrom.isEmpty ? '—' : validFrom,
    validTo: validTo.isEmpty ? '—' : validTo,
    wind: _windLabel(windDir, windSpd, '', unit: windUnit, varFrom: varFrom, varTo: varTo, languageCode: languageCode),
    visibility: vis.isEmpty ? '—' : vis,
    weather: _weatherLabel(wx, raw),
    clouds: clouds.isEmpty ? '—' : clouds,
    raw: raw,
    changeGroups: [...tempExtremes, ...changeGroups],
  );
}

class _RawFields {
  const _RawFields({
    this.windDir = '',
    this.windSpd = '',
    this.gust = '',
    this.windUnit = 'kt',
    this.varFrom = '',
    this.varTo = '',
    this.visibility = '',
    this.weather = '',
    this.clouds = '',
    this.temperature = '',
    this.dewpoint = '',
    this.altimeter = '',
    this.tempExtremes = const [],
    this.changeGroups = const [],
  });

  final String windDir;
  final String windSpd;
  final String gust;
  final String windUnit;
  final String varFrom;
  final String varTo;
  final String visibility;
  final String weather;
  final String clouds;
  final String temperature;
  final String dewpoint;
  final String altimeter;
  final List<String> tempExtremes;
  final List<String> changeGroups;
}

String _s(dynamic v) => v == null ? '' : v.toString();

String _pick(String awc, String raw) => awc.isNotEmpty ? awc : raw;

String _pickVis(String awc, String raw, String fullRaw) {
  if (RegExp(r'\bCAVOK\b').hasMatch(fullRaw)) return 'CAVOK';
  if (awc.isNotEmpty && !_visLooksLikeMisparse(awc, fullRaw)) return awc;
  return raw.isNotEmpty ? raw : awc;
}

String _pickClouds(String awc, String raw, String fullRaw) {
  if (RegExp(r'\bCAVOK\b').hasMatch(fullRaw) && awc.isEmpty && raw.isEmpty) return 'CAVOK';
  if (awc.isNotEmpty) return awc;
  return raw;
}

bool _visLooksLikeMisparse(String vis, String raw) {
  if (!RegExp(r'^\d{4}$').hasMatch(vis)) return false;
  final valid = RegExp(r'\b(\d{4})/(\d{4})\b').firstMatch(raw.replaceAll('\n', ' '));
  if (valid != null && valid.group(1) == vis) return true;
  if (RegExp(r'\bT[XN]\d{2}/$vis').hasMatch(raw)) return true;
  return false;
}

String _parseMetarTrend(String raw) {
  if (RegExp(r'\bNOSIG\b').hasMatch(raw)) return 'NOSIG';
  return '';
}

String _weatherLabel(String wx, String raw) {
  if (wx.isNotEmpty) return wx;
  if (RegExp(r'\bCAVOK\b').hasMatch(raw)) return '—';
  if (RegExp(r'\bNSW\b').hasMatch(raw)) return 'NSW';
  if (RegExp(r'\bNOSIG\b').hasMatch(raw)) return '—';
  return '—';
}

String _altimeterLabel(String alt, String raw) {
  if (alt.isEmpty) return alt;
  if (RegExp(r'\bA\d{4}\b').hasMatch(raw) && !RegExp(r'\bQ\d{4}\b').hasMatch(raw)) {
    final inch = (int.parse(alt) / 100).toStringAsFixed(2);
    return '$inch inHg';
  }
  return '$alt hPa';
}

String _fmtTime(dynamic v) {
  if (v == null || v == '') return '';
  if (v is num) {
    final dt = DateTime.fromMillisecondsSinceEpoch((v * 1000).toInt(), isUtc: true);
    return _utcStr(dt);
  }
  final text = v.toString();
  try {
    final dt = DateTime.parse(text.replaceFirst('Z', '+00:00')).toUtc();
    return _utcStr(dt);
  } catch (_) {
    return text;
  }
}

String _utcStr(DateTime dt) {
  final d = dt.day.toString().padLeft(2, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '${dt.year}-$d $h:$m UTC';
}

String _cloudsFromAwc(dynamic clouds) {
  if (clouds is! List) return '';
  final parts = <String>[];
  for (final layer in clouds) {
    if (layer is! Map) continue;
    final cover = layer['cover']?.toString() ?? '';
    final base = layer['base'];
    if (cover.isNotEmpty && base != null) {
      final h = ((base as num).toInt() ~/ 100).toString().padLeft(3, '0');
      parts.add('$cover$h');
    } else if (cover.isNotEmpty) {
      parts.add(cover);
    }
  }
  return parts.join(' ');
}

String _windSpeedUnit(String unit) => unit.toLowerCase() == 'mps' ? 'm/s' : 'kt';

String _windLabel(
  String dir,
  String spd,
  String gust, {
  String unit = 'kt',
  String varFrom = '',
  String varTo = '',
  String languageCode = 'zh',
}) {
  if (dir.isEmpty && spd.isEmpty) return '—';
  final spdN = _normalizeNumber(spd);
  final u = _windSpeedUnit(unit);
  final isEn = languageCode == 'en';
  final gustPart = gust.isNotEmpty
      ? (isEn ? ' gust ${_normalizeNumber(gust)} $u' : ' 阵风${_normalizeNumber(gust)} $u')
      : '';
  final base = '$dir°/$spdN $u$gustPart';
  if (varFrom.isNotEmpty && varTo.isNotEmpty) {
    return '$base ($varFrom–$varTo°)';
  }
  return base;
}

String _normalizeNumber(String s) {
  final n = int.tryParse(s);
  return n != null ? n.toString() : s;
}

_RawFields _parseMetarRaw(String raw) {
  final body = _metarBody(raw);
  return _parseWxBody(body, includeTemp: true, includeQnh: true);
}

_RawFields _parseTafRaw(String raw) {
  final text = raw.replaceAll('\n', ' ').trim();
  final base = _tafBaseBody(text);
  final fields = _parseWxBody(base, includeTemp: false, includeQnh: false);
  return _RawFields(
    windDir: fields.windDir,
    windSpd: fields.windSpd,
    gust: fields.gust,
    windUnit: fields.windUnit,
    varFrom: fields.varFrom,
    varTo: fields.varTo,
    visibility: fields.visibility,
    weather: fields.weather,
    clouds: fields.clouds,
    tempExtremes: _extractTafTempExtremes(text),
    changeGroups: _extractChangeGroups(text),
  );
}

String _metarBody(String raw) {
  var text = raw.trim();
  if (text.toUpperCase().startsWith('METAR')) text = text.substring(5).trim();
  if (text.toUpperCase().startsWith('SPECI')) text = text.substring(5).trim();

  final withStation = RegExp(
    r'^[A-Z]{4}\s+(?:(?:COR|AUTO|NIL)\s+)*\d{6}Z\s+(.*)$',
    caseSensitive: false,
  ).firstMatch(text);
  if (withStation != null) return withStation.group(1)!.trim();

  final timeOnly = RegExp(r'\d{6}Z\s+(.*)$').firstMatch(text);
  return timeOnly?.group(1)?.trim() ?? text;
}

String _tafBaseBody(String text) {
  var t = text;
  if (t.toUpperCase().startsWith('TAF')) t = t.substring(3).trim();
  if (t.toUpperCase().startsWith('AMD') || t.toUpperCase().startsWith('COR')) {
    t = t.split(RegExp(r'\s+')).skip(1).join(' ');
  }

  final stationSkip = RegExp(r'^[A-Z]{4}\s+\d{6}Z\s+', caseSensitive: false);
  t = t.replaceFirst(stationSkip, '');

  final valid = RegExp(r'\b\d{4}/\d{4}\b').firstMatch(t);
  if (valid == null) return t.trim();

  final start = valid.end;
  final tail = t.substring(start);
  final endRe = RegExp(
    r'\b(TX\d{2}/\d{4}Z|TN\d{2}/\d{4}Z|TEMPO|BECMG|PROB\d{2}|FM\d{4}|RMK|=)',
    caseSensitive: false,
  );
  final endMatch = endRe.firstMatch(tail);
  final end = endMatch != null ? start + endMatch.start : t.length;
  return t.substring(start, end).trim();
}

_RawFields _parseWxBody(String body, {required bool includeTemp, required bool includeQnh}) {
  var windDir = '';
  var windSpd = '';
  var gust = '';
  var windUnit = 'kt';
  var varFrom = '';
  var varTo = '';
  var visibility = '';
  var weather = '';
  var clouds = '';
  var temperature = '';
  var dewpoint = '';
  var altimeter = '';

  final cavok = RegExp(r'\bCAVOK\b').hasMatch(body);

  final wind = RegExp(r'\b(VRB|\d{3})(\d{2,3})(G(\d{2,3}))?\s*(KT|MPS)\b').firstMatch(body);
  if (wind != null) {
    windDir = wind.group(1)!;
    windSpd = wind.group(2)!;
    gust = wind.group(4) ?? '';
    windUnit = wind.group(5)!.toLowerCase() == 'mps' ? 'MPS' : 'kt';
  }

  final varWind = RegExp(r'\b(\d{3})V(\d{3})\b').firstMatch(body);
  if (varWind != null) {
    varFrom = varWind.group(1)!;
    varTo = varWind.group(2)!;
  }

  if (cavok) {
    visibility = 'CAVOK';
  } else {
    visibility = _parseVisibility(body);
  }

  weather = _parseWeatherTokens(body);
  clouds = _parseCloudLayers(body);
  if (cavok && clouds.isEmpty) clouds = 'CAVOK';

  if (includeTemp) {
    final temp = _parseTempDew(body);
    temperature = temp.$1;
    dewpoint = temp.$2;
  }

  if (includeQnh) {
    final qnh = RegExp(r'\bQ(\d{4})\b').firstMatch(body);
    if (qnh != null) {
      altimeter = qnh.group(1)!;
    } else {
      final alt = RegExp(r'\bA(\d{4})\b').firstMatch(body);
      altimeter = alt?.group(1) ?? '';
    }
  }

  return _RawFields(
    windDir: windDir,
    windSpd: windSpd,
    gust: gust,
    windUnit: windUnit,
    varFrom: varFrom,
    varTo: varTo,
    visibility: visibility,
    weather: weather,
    clouds: clouds,
    temperature: temperature,
    dewpoint: dewpoint,
    altimeter: altimeter,
  );
}

String _parseVisibility(String body) {
  var rest = body;
  rest = rest.replaceFirst(RegExp(r'\b(VRB|\d{3})\d{2,3}(G\d{2,3})?\s*(KT|MPS)\b'), '');
  rest = rest.replaceFirst(RegExp(r'\b\d{3}V\d{3}\b'), '');

  final sm = RegExp(r'\b(P?\d+(?:/\d+)?SM)\b').firstMatch(rest);
  if (sm != null) return sm.group(1)!;

  final fracSm = RegExp(r'\b(M?\d/\d+SM)\b').firstMatch(rest);
  if (fracSm != null) return fracSm.group(1)!;

  final meters = RegExp(r'\b(\d{4})\b').firstMatch(rest);
  if (meters != null) return meters.group(1)!;

  return '';
}

String _parseWeatherTokens(String body) {
  final parts = <String>[];
  final re = RegExp(
    r'\b(?:(\+|-)?(?:VC)?(?:RE|MI|BC|PR|DR|BL|SH|FZ)?(?:DZ|RA|SN|SG|IC|PL|GR|GS|UP|BR|FG|FU|VA|DU|SA|HZ|PY|PO|SQ|FC|SS|DS|NSW)+)\b',
  );
  for (final m in re.allMatches(body)) {
    final token = m.group(0)!;
    if (token == 'CAVOK' || token == 'NOSIG' || token == 'RMK') continue;
    if (RegExp(r'^(FEW|SCT|BKN|OVC|VV|SKC|CLR|NSC)$').hasMatch(token)) continue;
    if (RegExp(r'^TX|^TN|^Q|^A').hasMatch(token)) continue;
    parts.add(token);
  }
  return parts.join(' ');
}

String _parseCloudLayers(String body) {
  final layers = RegExp(r'\b(FEW|SCT|BKN|OVC|VV|SKC|CLR|NSC)(\d{3})?(CB|TCU)?\b').allMatches(body);
  if (layers.isEmpty) return '';
  return layers.map((m) => '${m.group(1)}${m.group(2) ?? ''}${m.group(3) ?? ''}').join(' ');
}

(String, String) _parseTempDew(String body) {
  final cleaned = body.replaceAll(RegExp(r'\bT[XN]\d{2}/\d{4}Z\b'), '');
  final temp = RegExp(r'\b(M?\d{2})/(M?\d{2})\b').firstMatch(cleaned);
  if (temp == null) return ('', '');
  return (_parseTempToken(temp.group(1)), _parseTempToken(temp.group(2)));
}

String _parseTempToken(String? token) {
  if (token == null || token.isEmpty) return '';
  return token.replaceFirst('M', '-');
}

List<String> _extractTafTempExtremes(String raw) {
  return RegExp(r'\bT[XN]\d{2}/\d{4}Z\b')
      .allMatches(raw.replaceAll('\n', ' '))
      .map((m) => m.group(0)!)
      .toList();
}

List<String> _extractChangeGroups(String raw) {
  if (raw.isEmpty) return [];
  final text = raw.replaceAll('\n', ' ');
  final re = RegExp(
    r'\b(TEMPO|BECMG|PROB\d{2}|FM\d{4})\b[^=]*?(?=\b(?:TEMPO|BECMG|PROB\d{2}|FM\d{4}|TX|TN|RMK|=)|$)',
    caseSensitive: false,
  );
  return re.allMatches(text).map((m) => m.group(0)!.trim()).where((s) => s.isNotEmpty).take(8).toList();
}
