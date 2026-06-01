import 'dart:convert';

import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';

class AirportEntry {
  AirportEntry({
    required this.icao,
    required this.name,
    this.iata = '',
    this.city = '',
    this.country = '',
    this.metro = '',
    this.cityZh = '',
    this.nameZh = '',
    this.countryZh = const [],
    this.zh = const [],
  });

  final String icao;
  final String iata;
  final String name;
  final String city;
  final String country;
  final String metro;
  final String cityZh;
  final String nameZh;
  final List<String> countryZh;
  final List<String> zh;

  factory AirportEntry.fromJson(Map<String, dynamic> j) => AirportEntry(
        icao: (j['icao'] as String).toUpperCase(),
        iata: (j['iata'] as String? ?? '').toUpperCase(),
        name: j['name'] as String? ?? '',
        city: j['city'] as String? ?? '',
        country: j['country'] as String? ?? '',
        metro: j['metro'] as String? ?? '',
        cityZh: j['city_zh'] as String? ?? '',
        nameZh: j['name_zh'] as String? ?? '',
        countryZh: (j['country_zh'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        zh: (j['zh'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      );
}

/// Resolved to one ICAO, multiple candidates, or not found.
class AirportSearchResult {
  const AirportSearchResult._({
    this.icao,
    this.entry,
    this.note,
    this.query,
    this.candidates,
    this.message,
  });

  const AirportSearchResult.resolved({
    required String icao,
    AirportEntry? entry,
    String? note,
  }) : this._(icao: icao, entry: entry, note: note);

  const AirportSearchResult.ambiguous({
    required String query,
    required List<AirportEntry> candidates,
    required String message,
  }) : this._(query: query, candidates: candidates, message: message);

  const AirportSearchResult.notFound(String message) : this._(message: message);

  final String? icao;
  final AirportEntry? entry;
  final String? note;
  final String? query;
  final List<AirportEntry>? candidates;
  final String? message;

  bool get isResolved => icao != null;
  bool get isAmbiguous => candidates != null && candidates!.length > 1;
}

/// Global airport lookup (OurAirports + merged Chinese metadata) + ICAO passthrough for AWC.
class AirportCatalog {
  AirportCatalog._(this._byIcao, this._byIata, this._all);

  final Map<String, AirportEntry> _byIcao;
  final Map<String, AirportEntry> _byIata;
  final List<AirportEntry> _all;

  static AirportCatalog? _cached;

  static Future<AirportCatalog> load() async {
    if (_cached != null) return _cached!;
    final text = await rootBundle.loadString('assets/airports.json');
    final list = (jsonDecode(text) as List<dynamic>)
        .map((e) => AirportEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    final byIcao = {for (final a in list) a.icao: a};
    final byIata = <String, AirportEntry>{};
    for (final a in list) {
      if (a.iata.length == 3) byIata[a.iata] = a;
    }
    _cached = AirportCatalog._(byIcao, byIata, list);
    return _cached!;
  }

  AirportEntry? byIcao(String icao) => _byIcao[icao.toUpperCase()];
}

class AirportResolver {
  static Future<AirportSearchResult> search(String raw, AppStrings l) async {
    final text = raw.trim();
    if (text.isEmpty) {
      return AirportSearchResult.notFound(l.searchInputEmpty);
    }

    final labelIcao = RegExp(r'·\s*([A-Z0-9]{4})\b').firstMatch(text)?.group(1);
    if (labelIcao != null) {
      final cat = await AirportCatalog.load();
      final entry = cat.byIcao(labelIcao);
      return AirportSearchResult.resolved(
        icao: labelIcao.toUpperCase(),
        entry: entry,
        note: entry != null ? l.identifiedNote(_note(entry, text, l)) : null,
      );
    }

    final upper = text.toUpperCase().replaceAll(' ', '');
    if (RegExp(r'^[A-Z0-9]{4}$').hasMatch(upper)) {
      final cat = await AirportCatalog.load();
      final entry = cat.byIcao(upper);
      return AirportSearchResult.resolved(
        icao: upper,
        entry: entry,
        note: entry != null ? l.identifiedNote(_note(entry, text, l)) : null,
      );
    }

    final cat = await AirportCatalog.load();

    if (RegExp(r'^[A-Z]{3}$').hasMatch(upper)) {
      final entry = cat._byIata[upper];
      if (entry != null) {
        return AirportSearchResult.resolved(
          icao: entry.icao,
          entry: entry,
          note: l.identifiedByIata(upper, _note(entry, text, l)),
        );
      }
      return AirportSearchResult.notFound(l.iataNotFound(upper));
    }

    final matches = _findNameMatches(cat, text);
    if (matches.length == 1) {
      final a = matches.first;
      return AirportSearchResult.resolved(icao: a.icao, entry: a, note: l.identifiedNote(_note(a, text, l)));
    }
    if (matches.length > 1) {
      return AirportSearchResult.ambiguous(
        query: text,
        candidates: matches,
        message: l.ambiguousAirports(text, matches.length),
      );
    }

    return AirportSearchResult.notFound(l.airportNotFound(text));
  }

  /// Live suggestions while typing (local catalog only).
  static Future<List<AirportEntry>> suggest(String raw, {int limit = 10}) async {
    final text = raw.trim();
    if (text.isEmpty || !_shouldSuggest(text)) return [];

    final cat = await AirportCatalog.load();
    final compact = text.replaceAll(' ', '');
    final upper = compact.toUpperCase();

    if (_containsHan(compact)) {
      return _findChineseMatches(cat, compact).take(limit).toList();
    }

    if (RegExp(r'^[A-Z0-9]+$').hasMatch(upper)) {
      final byIcao = <String, AirportEntry>{};
      for (final a in cat._all) {
        if (a.icao.startsWith(upper)) byIcao[a.icao] = a;
      }
      if (upper.length <= 3) {
        for (final e in cat._byIata.entries) {
          if (e.key.startsWith(upper)) byIcao[e.value.icao] = e.value;
        }
      }
      return _sortMatches(byIcao.values.toList()).take(limit).toList();
    }

    return _findNameMatches(cat, text).take(limit).toList();
  }

  static bool _shouldSuggest(String text) {
    final compact = text.replaceAll(' ', '');
    if (compact.isEmpty) return false;
    if (_containsHan(compact)) return true;
    final upper = compact.toUpperCase();
    if (RegExp(r'^[A-Z0-9]+$').hasMatch(upper)) return true;
    return compact.length >= 2;
  }

  static Future<AirportSearchResult> resolveIcao(String icao, AppStrings l, {String? note}) async {
    final code = icao.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{4}$').hasMatch(code)) {
      return AirportSearchResult.notFound(l.invalidIcao);
    }
    final cat = await AirportCatalog.load();
    final entry = cat.byIcao(code);
    return AirportSearchResult.resolved(
      icao: code,
      entry: entry,
      note: note ?? (entry != null ? l.selectedNote(_note(entry, code, l)) : null),
    );
  }

  static List<AirportEntry> _findNameMatches(AirportCatalog cat, String text) {
    final compact = text.replaceAll(' ', '');
    if (_containsHan(compact)) {
      return _findChineseMatches(cat, compact);
    }

    final latin = text.toLowerCase();
    final byIcao = <String, AirportEntry>{};

    for (final a in cat._all) {
      final n = a.name.toLowerCase();
      final c = a.city.toLowerCase();
      if (n.contains(latin) || c.contains(latin)) {
        byIcao[a.icao] = a;
      }
    }

    _expandMetroMatches(cat, byIcao, latin, englishQuery: true);
    return _sortMatches(byIcao.values.toList());
  }

  static List<AirportEntry> _findChineseMatches(AirportCatalog cat, String query) {
    final byIcao = <String, AirportEntry>{};

    for (final a in cat._all) {
      if (_matchesChineseEntry(a, query)) {
        byIcao[a.icao] = a;
      }
    }

    _expandMetroMatches(cat, byIcao, query, englishQuery: false);
    return _sortMatches(byIcao.values.toList());
  }

  /// If the query is a city/metro name, include all commercial airports in that city.
  static void _expandMetroMatches(
    AirportCatalog cat,
    Map<String, AirportEntry> byIcao,
    String query, {
    required bool englishQuery,
  }) {
    final metros = <String>{};
    for (final a in byIcao.values) {
      if (a.iata.isEmpty || a.metro.isEmpty) continue;
      if (englishQuery) {
        if (a.metro == query || a.city.toLowerCase().contains(query)) {
          metros.add('${a.country}|${a.metro}');
        }
      } else {
        final cz = a.cityZh.replaceAll(' ', '');
        if (cz.isNotEmpty && _zhMatches(query, cz)) {
          metros.add('${a.country}|${a.metro}');
        }
      }
    }

    for (final a in cat._all) {
      if (a.iata.isEmpty || a.metro.isEmpty) continue;
      final key = '${a.country}|${a.metro}';
      if (metros.contains(key)) {
        byIcao[a.icao] = a;
      }
    }
  }

  static bool _matchesChineseEntry(AirportEntry a, String query) {
    for (final alias in a.zh) {
      if (_zhMatches(query, alias)) return true;
    }
    if (a.cityZh.isNotEmpty && _zhMatches(query, a.cityZh)) return true;
    if (a.nameZh.isNotEmpty && _zhMatches(query, a.nameZh)) return true;
    for (final country in a.countryZh) {
      if (_zhMatches(query, country)) return true;
      if (a.cityZh.isNotEmpty && _zhMatches(query, '$country$a.cityZh')) return true;
    }
    return false;
  }

  static bool _containsHan(String s) => RegExp(r'[\u4e00-\u9fff]').hasMatch(s);

  static List<AirportEntry> _sortMatches(List<AirportEntry> list) {
    list.sort((a, b) {
      final iata = (b.iata.isNotEmpty ? 1 : 0) - (a.iata.isNotEmpty ? 1 : 0);
      if (iata != 0) return iata;
      final zh = (b.zh.isNotEmpty ? 1 : 0) - (a.zh.isNotEmpty ? 1 : 0);
      if (zh != 0) return zh;
      return a.icao.compareTo(b.icao);
    });
    return list;
  }

  static bool _zhMatches(String query, String alias) {
    final q = query.replaceAll(' ', '');
    final a = alias.replaceAll(' ', '');
    if (q.isEmpty || a.isEmpty) return false;
    if (q == a) return true;
    if (a.contains(q)) return true;
    if (q.length >= 2 && q.contains(a) && a.length >= 2) return true;
    return false;
  }

  static String _note(AirportEntry a, String query, AppStrings l) =>
      displayLabel(a, query: query, preferEnglish: l.isEn);

  static String displayLabel(AirportEntry a, {String? query, bool preferEnglish = false}) {
    if (preferEnglish || (query != null && !_containsHan(query.replaceAll(' ', '')))) {
      final label = a.name.isNotEmpty ? a.name : (a.nameZh.isNotEmpty ? a.nameZh : a.icao);
      final iata = a.iata.isNotEmpty ? ' / ${a.iata}' : '';
      return '$label · ${a.icao}$iata';
    }
    final zh = _pickZhAlias(a, query);
    final label = zh ?? (a.nameZh.isNotEmpty ? a.nameZh : a.name);
    final iata = a.iata.isNotEmpty ? ' / ${a.iata}' : '';
    return '$label · ${a.icao}$iata';
  }

  static String? _pickZhAlias(AirportEntry a, String? query) {
    final pool = <String>[...a.zh, if (a.nameZh.isNotEmpty) a.nameZh, if (a.cityZh.isNotEmpty) a.cityZh];
    if (pool.isEmpty) return null;
    if (query != null) {
      final q = query.replaceAll(' ', '');
      final matched = pool.where((z) {
        final alias = z.replaceAll(' ', '');
        return alias.contains(q) || q.contains(alias);
      }).toList();
      if (matched.isNotEmpty) {
        matched.sort((x, y) => y.length.compareTo(x.length));
        return matched.first;
      }
    }
    final long = pool.where((z) => z.length >= 2).toList();
    return long.isNotEmpty ? long.first : pool.first;
  }

  static String displaySubtitle(AirportEntry a) {
    final parts = <String>[];
    if (a.nameZh.isNotEmpty) {
      parts.add(a.nameZh);
    } else {
      parts.add(a.name);
    }
    if (a.cityZh.isNotEmpty) {
      parts.add(a.cityZh);
    } else if (a.city.isNotEmpty) {
      parts.add(a.city);
    }
    if (a.country.isNotEmpty) parts.add(a.country);
    return parts.join(' · ');
  }

  static List<String> hintExamples(AppStrings l) => l.airportHintExamples();
}
