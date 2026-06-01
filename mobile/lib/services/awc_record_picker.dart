/// Pick the newest METAR/TAF record when AWC returns multiple entries.
Map<String, dynamic>? pickLatestMetarRecord(List<dynamic> list) {
  return _pickLatest(
    list,
    timeKeys: const ['obsTime', 'reportTime', 'receiptTime'],
  );
}

Map<String, dynamic>? pickLatestTafRecord(List<dynamic> list) {
  return _pickLatest(
    list,
    timeKeys: const ['issueTime', 'validTimeFrom', 'obsTime', 'receiptTime'],
  );
}

Map<String, dynamic>? _pickLatest(List<dynamic> list, {required List<String> timeKeys}) {
  if (list.isEmpty) return null;

  Map<String, dynamic>? best;
  var bestTime = -1;

  for (final item in list) {
    if (item is! Map) continue;
    final rec = Map<String, dynamic>.from(item);
    final t = _recordTimeMs(rec, timeKeys);
    if (t > bestTime) {
      bestTime = t;
      best = rec;
    }
  }

  if (best != null) return best;
  final first = list.first;
  return first is Map ? Map<String, dynamic>.from(first) : null;
}

int _recordTimeMs(Map<String, dynamic> rec, List<String> keys) {
  for (final key in keys) {
    final ms = _timeValueMs(rec[key]);
    if (ms > 0) return ms;
  }
  return 0;
}

int _timeValueMs(dynamic v) {
  if (v == null || v == '') return 0;
  if (v is num) {
    final n = v.toDouble();
    return n > 1e12 ? n.toInt() : (n * 1000).toInt();
  }
  final text = v.toString().trim();
  if (text.isEmpty) return 0;
  try {
    return DateTime.parse(text.replaceFirst('Z', '+00:00')).toUtc().millisecondsSinceEpoch;
  } catch (_) {
    return 0;
  }
}
