import '../models/weather_models.dart';

/// AWC JSON + raw 报文轻量解码（与 TAF-Portable 思路一致，无第三方解析库）。
DecodedMetar decodeMetarFromAwc(Map<String, dynamic> rec, String icao) {
  final raw = (rec['rawOb'] ?? rec['rawMETAR'] ?? '').toString();
  var obs = _fmtTime(rec['reportTime'] ?? rec['obsTime']);

  var windDir = _s(rec['wdir']);
  var windSpd = _s(rec['wspd']);
  var gust = _s(rec['wgst']);
  var vis = _s(rec['visib']);
  var wx = _s(rec['wxString']);
  var clouds = _cloudsFromAwc(rec['clouds']);
  var temp = _s(rec['temp']);
  var dew = _s(rec['dewp']);
  var alt = _s(rec['altim']);
  var flt = _s(rec['fltCat'] ?? rec['flightCategory']);

  if (raw.isNotEmpty) {
    final fb = _metarRegex(raw);
    windDir = windDir.isEmpty ? fb['windDir']! : windDir;
    windSpd = windSpd.isEmpty ? fb['windSpd']! : windSpd;
    gust = gust.isEmpty ? fb['gust']! : gust;
    vis = vis.isEmpty ? fb['vis']! : vis;
    wx = wx.isEmpty ? fb['wx']! : wx;
    clouds = clouds.isEmpty ? fb['clouds']! : clouds;
    temp = temp.isEmpty ? fb['temp']! : temp;
    dew = dew.isEmpty ? fb['dew']! : dew;
    alt = alt.isEmpty ? fb['alt']! : alt;
  }

  return DecodedMetar(
    icao: (rec['icaoId'] ?? rec['stationId'] ?? icao).toString().toUpperCase(),
    obsTime: obs,
    wind: _windLabel(windDir, windSpd, gust),
    visibility: vis.isEmpty ? '—' : vis,
    weather: wx.isEmpty ? '—' : wx,
    clouds: clouds.isEmpty ? '—' : clouds,
    temperature: temp.isEmpty ? '—' : '$temp °C',
    dewpoint: dew.isEmpty ? '—' : '$dew °C',
    altimeter: alt.isEmpty ? '—' : 'Q$alt',
    flightRules: flt.isEmpty ? '—' : flt,
    raw: raw,
  );
}

DecodedTaf decodeTafFromAwc(Map<String, dynamic> rec, String icao) {
  final raw = (rec['rawTAF'] ?? rec['rawOb'] ?? '').toString();
  final issue = _fmtTime(rec['issueTime'] ?? rec['obsTime']);
  final validFrom = _fmtTime(rec['validTimeFrom']);
  final validTo = _fmtTime(rec['validTimeTo']);

  var windDir = _s(rec['wdir']);
  var windSpd = _s(rec['wspd']);
  var vis = _s(rec['visib']);
  var wx = _s(rec['wxString']);
  var clouds = _cloudsFromAwc(rec['clouds']);

  if (raw.isNotEmpty && (windDir.isEmpty || vis.isEmpty)) {
    final fb = _tafBaseRegex(raw);
    windDir = windDir.isEmpty ? fb['windDir']! : windDir;
    windSpd = windSpd.isEmpty ? fb['windSpd']! : windSpd;
    vis = vis.isEmpty ? fb['vis']! : vis;
    wx = wx.isEmpty ? fb['wx']! : wx;
    clouds = clouds.isEmpty ? fb['clouds']! : clouds;
  }

  return DecodedTaf(
    icao: (rec['icaoId'] ?? rec['stationId'] ?? icao).toString().toUpperCase(),
    issueTime: issue.isEmpty ? '—' : issue,
    validFrom: validFrom.isEmpty ? '—' : validFrom,
    validTo: validTo.isEmpty ? '—' : validTo,
    wind: _windLabel(windDir, windSpd, ''),
    visibility: vis.isEmpty ? '—' : vis,
    weather: wx.isEmpty ? '—' : wx,
    clouds: clouds.isEmpty ? '—' : clouds,
    raw: raw,
    changeGroups: _extractChangeGroups(raw),
  );
}

String _s(dynamic v) => v == null ? '' : v.toString();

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
  return '${dt.year}-$d ${h}:${m} UTC';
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

String _windLabel(String dir, String spd, String gust) {
  if (dir.isEmpty && spd.isEmpty) return '—';
  final g = gust.isNotEmpty ? ' G$gust' : '';
  return '$dir°/${spd}kt$g';
}

Map<String, String> _metarRegex(String raw) {
  final wind = RegExp(r'\b(\d{3}|VRB)(\d{2,3})(?:G(\d{2,3}))?KT\b').firstMatch(raw);
  final vis = RegExp(r'\b(\d{4}|CAVOK)\b').firstMatch(raw);
  final temp = RegExp(r'\b(M?\d{2})/(M?\d{2})\b').firstMatch(raw);
  final qnh = RegExp(r'\bQ(\d{4})\b').firstMatch(raw);
  final clouds = RegExp(r'\b(FEW|SCT|BKN|OVC|VV)(\d{3})?\b').allMatches(raw);
  final wx = RegExp(
    r'\s((?:\+|-)?(?:VC)?(?:RE|MI|BC|PR|DR|BL|SH|FZ)?(?:DZ|RA|SN|SG|IC|PL|GR|GS|UP|BR|FG|FU|VA|DU|SA|HZ|PY|PO|SQ|FC|SS|DS)+)\s',
  ).firstMatch(' $raw ');

  return {
    'windDir': wind?.group(1) ?? '',
    'windSpd': wind?.group(2) ?? '',
    'gust': wind?.group(3) ?? '',
    'vis': vis?.group(1) ?? '',
    'wx': wx?.group(1)?.trim() ?? '',
    'clouds': clouds.map((m) => '${m.group(1)}${m.group(2) ?? ''}').join(' '),
    'temp': _parseTemp(temp?.group(1)),
    'dew': _parseTemp(temp?.group(2)),
    'alt': qnh?.group(1) ?? '',
  };
}

Map<String, String> _tafBaseRegex(String raw) {
  // 取 VALID 行之后第一段风/能见度等（简化）
  final body = raw.replaceAll('\n', ' ');
  return _metarRegex(body);
}

String _parseTemp(String? token) {
  if (token == null || token.isEmpty) return '';
  return token.replaceFirst('M', '-');
}

List<String> _extractChangeGroups(String raw) {
  if (raw.isEmpty) return [];
  final re = RegExp(r'\b(TEMPO|BECMG|PROB\d{2}|FM\d{4})\b[^=]*', caseSensitive: false);
  return re.allMatches(raw).map((m) => m.group(0)!.trim()).take(8).toList();
}
