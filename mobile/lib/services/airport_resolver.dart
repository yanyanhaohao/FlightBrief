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
    this.lat,
    this.lon,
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
  final double? lat;
  final double? lon;

  bool get hasCoords => lat != null && lon != null;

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
        lat: (j['lat'] as num?)?.toDouble(),
        lon: (j['lon'] as num?)?.toDouble(),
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

    final matches = _finalizeMatches(_findNameMatches(cat, text), text);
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
      return _finalizeMatches(_findChineseMatches(cat, compact), compact).take(limit).toList();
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

    return _finalizeMatches(_findNameMatches(cat, text), text).take(limit).toList();
  }

  /// City-name queries like「高雄」can match many local airfields; keep AWC-likely commercial airports.
  static List<AirportEntry> _finalizeMatches(List<AirportEntry> matches, String query) {
    return _sortMatches(_refineMatches(matches, query));
  }

  static List<AirportEntry> _refineMatches(List<AirportEntry> matches, String query) {
    if (matches.length <= 1) return matches;

    final specific = matches.where((a) => _matchesSpecificChineseQuery(a, query)).toList();
    if (specific.length == 1) return specific;
    if (specific.length > 1 && specific.length < matches.length) {
      return _preferPrimaryAirports(specific, query);
    }

    if (_isCityLevelChineseQuery(query, matches)) {
      final primary = _preferPrimaryAirports(matches, query);
      if (primary.isNotEmpty) return primary;
    }

    return matches;
  }

  /// True when the query matches an airport-specific alias, not only the shared city name.
  static bool _matchesSpecificChineseQuery(AirportEntry a, String query) {
    final q = query.replaceAll(' ', '');
    if (q.isEmpty) return false;

    bool specificAlias(String alias) {
      final t = alias.replaceAll(' ', '');
      if (t.isEmpty || !_zhMatches(q, t)) return false;
      final city = a.cityZh.replaceAll(' ', '');
      if (t == city) return false;
      if (city.isNotEmpty && t == '$city${a.nameZh}'.replaceAll(' ', '')) return true;
      return t.length > city.length;
    }

    if (a.nameZh.isNotEmpty && specificAlias(a.nameZh)) return true;
    return a.zh.any(specificAlias);
  }

  static bool _isCityLevelChineseQuery(String query, List<AirportEntry> matches) {
    final q = query.replaceAll(' ', '');
    if (q.isEmpty || matches.length < 2) return false;

    final citiesZh = matches.map((a) => a.cityZh.replaceAll(' ', '')).where((c) => c.isNotEmpty).toSet();
    if (citiesZh.length == 1) {
      final city = citiesZh.first;
      if (q == city || (q.length >= 2 && city.contains(q))) return true;
    }

    final sharedCityHits = matches.where((a) {
      final city = a.cityZh.replaceAll(' ', '');
      return city.isNotEmpty && _zhMatches(q, city);
    }).length;
    if (sharedCityHits == matches.length) return true;

    return _isCityLevelEnglishQuery(q.toLowerCase(), matches);
  }

  static bool _isCityLevelEnglishQuery(String query, List<AirportEntry> matches) {
    if (query.isEmpty || matches.length < 2) return false;
    final cities = matches.map((a) => a.city.toLowerCase()).where((c) => c.isNotEmpty).toSet();
    if (cities.isEmpty) return false;

    bool cityMatch(String city) {
      final c = city.toLowerCase();
      final base = c.split('(').first.trim();
      return query == c ||
          query == base ||
          (query.length >= 3 && (c.contains(query) || base.contains(query)));
    }

    if (cities.length == 1 && cityMatch(cities.first)) return true;

    final shared = matches.where((a) => cityMatch(a.city)).length;
    return shared == matches.length;
  }

  static List<AirportEntry> _preferPrimaryAirports(List<AirportEntry> matches, String query) {
    final primary = matches.where(_isPrimaryCommercialAirport).toList();
    if (primary.isNotEmpty) return primary;
    return matches;
  }

  static bool _isPrimaryCommercialAirport(AirportEntry a) {
    if (_isSecondaryAirfield(a)) return false;
    final name = a.name.toLowerCase();
    final nameZh = a.nameZh;
    if (nameZh.contains('国际') || name.contains('international')) return true;
    if (a.iata.length == 3 && (nameZh.contains('机场') || name.contains('airport'))) {
      return !name.contains('air base') && !name.contains('air force');
    }
    return false;
  }

  static bool _isSecondaryAirfield(AirportEntry a) {
    final blob = '${a.name} ${a.nameZh} ${a.city} ${a.cityZh}'.toLowerCase();
    final nameLower = a.name.toLowerCase();
    // OurAirports often labels Taiwan civil fields as "… International Airport / … Air Base".
    if (a.iata.length == 3 && nameLower.contains('international airport') && nameLower.contains('air base')) {
      return false;
    }
    if (blob.contains('air force') || blob.contains('afb') || blob.contains('air base') || blob.contains('空军')) {
      return true;
    }
    if (blob.contains('dongsha') ||
        blob.contains('pratas') ||
        blob.contains('taiping island') ||
        blob.contains('东沙') ||
        blob.contains('太平岛')) {
      return true;
    }
    return false;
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

  /// AWC has no METAR/TAF: plain message, or same-city main airport when [entry] is non-primary.
  static Future<String> awcNoDataMessage(String icao, AppStrings l, {AirportEntry? entry}) async {
    final code = icao.toUpperCase();
    entry ??= (await AirportCatalog.load()).byIcao(code);
    if (entry == null || !_isSecondaryAirfield(entry)) return l.awcNoDataPlain(code);

    final alternates = await cityPrimaryAlternates(entry);
    if (alternates.isEmpty) return l.awcNoDataPlain(code);

    final city = awcCityLabel(entry, l);
    final examples = alternates.take(2).map(awcAlternateCodes).join(' / ');
    return l.awcNoDataWithAlternate(code, city, examples);
  }

  /// Other primary commercial airports in the same city/metro (excluding [entry]).
  static Future<List<AirportEntry>> cityPrimaryAlternates(AirportEntry entry) async {
    if (entry.metro.isEmpty) return [];
    final cat = await AirportCatalog.load();
    final key = '${entry.country}|${entry.metro}';
    final peers = cat._all
        .where(
          (a) =>
              a.icao != entry.icao &&
              '${a.country}|${a.metro}' == key &&
              _isPrimaryCommercialAirport(a) &&
              !_isSecondaryAirfield(a),
        )
        .toList();
    return _sortPrimaryAlternates(peers);
  }

  static String awcCityLabel(AirportEntry entry, AppStrings l) {
    if (l.isEn) {
      final city = entry.city.split('(').first.trim();
      if (city.isNotEmpty) return city;
      return entry.name.split('/').first.trim();
    }
    if (entry.cityZh.isNotEmpty) return entry.cityZh;
    final city = entry.city.split('(').first.trim();
    return city.isNotEmpty ? city : entry.name;
  }

  static String awcAlternateCodes(AirportEntry a) {
    if (a.iata.isNotEmpty) return '${a.iata} / ${a.icao}';
    return a.icao;
  }

  static List<AirportEntry> _sortPrimaryAlternates(List<AirportEntry> list) {
    list.sort((a, b) {
      final ai = _prefersAsAwcAlternate(a);
      final bi = _prefersAsAwcAlternate(b);
      if (ai != bi) return ai - bi;
      return a.icao.compareTo(b.icao);
    });
    return list;
  }

  static int _prefersAsAwcAlternate(AirportEntry a) {
    var score = 0;
    if (a.name.toLowerCase().contains('international') || a.nameZh.contains('国际')) score -= 2;
    if (a.iata.isNotEmpty) score -= 1;
    return score;
  }

  static List<String> hintExamples(AppStrings l) => l.airportHintExamples();
}
