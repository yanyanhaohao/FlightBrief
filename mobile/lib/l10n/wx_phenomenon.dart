/// ICAO METAR/TAF weather phenomenon tokens → natural language.
String explainWxPhenomenon(String token, {required bool isEn}) {
  if (token.isEmpty) return token;
  final parts = _WxParts.parse(token.trim().toUpperCase());
  if (parts.phenomena.isEmpty) return token;

  final core = _corePhrase(parts, isEn);
  if (core.isEmpty || core == parts.raw) return token;
  return _applyModifiers(core, parts, isEn);
}

class _WxParts {
  const _WxParts({
    required this.raw,
    this.intensity,
    this.vicinity = false,
    this.descriptor,
    this.phenomena = const [],
  });

  final String raw;
  final String? intensity;
  final bool vicinity;
  final String? descriptor;
  final List<String> phenomena;

  static const _descriptors = ['RE', 'MI', 'BC', 'PR', 'DR', 'BL', 'SH', 'FZ'];
  static const _phenomena = [
    'TS', 'RA', 'SN', 'DZ', 'FG', 'BR', 'HZ', 'FU', 'VA', 'DU', 'SA', 'SG', 'IC', 'PL', 'GR', 'GS', 'UP',
    'PY', 'PO', 'SQ', 'FC', 'SS', 'DS', 'NSW',
  ];

  factory _WxParts.parse(String t) {
    var rest = t;
    String? intensity;
    if (rest.startsWith('+') || rest.startsWith('-')) {
      intensity = rest[0];
      rest = rest.substring(1);
    }

    var vicinity = false;
    if (rest.startsWith('VC')) {
      vicinity = true;
      rest = rest.substring(2);
    }

    String? descriptor;
    for (final d in _descriptors) {
      if (rest.startsWith(d)) {
        descriptor = d;
        rest = rest.substring(d.length);
        break;
      }
    }

    final phenomena = _splitPhenomena(rest);
    return _WxParts(
      raw: t,
      intensity: intensity,
      vicinity: vicinity,
      descriptor: descriptor,
      phenomena: phenomena,
    );
  }

  static List<String> _splitPhenomena(String rest) {
    if (rest.isEmpty) return [];
    final out = <String>[];
    var r = rest;
    while (r.isNotEmpty) {
      var matched = false;
      for (final code in _phenomena) {
        if (r.startsWith(code)) {
          out.add(code);
          r = r.substring(code.length);
          matched = true;
          break;
        }
      }
      if (!matched) {
        out.add(r);
        break;
      }
    }
    return out;
  }

  String get bodyKey => '${descriptor ?? ''}${phenomena.join('')}';
}

String _corePhrase(_WxParts p, bool isEn) {
  if (p.phenomena.length == 1 && p.phenomena.first == 'NSW') {
    return isEn ? 'No significant weather' : '无重要天气';
  }

  final combo = _comboPhrase(p.bodyKey, isEn);
  if (combo != null) return combo;

  final desc = p.descriptor != null ? _descriptorWord(p.descriptor!, isEn) : '';
  final phen = p.phenomena.map((c) => _phenomenonWord(c, isEn)).where((s) => s.isNotEmpty).toList();
  if (phen.isEmpty) return p.raw;

  if (desc.isEmpty) {
    return phen.length == 1 ? phen.first : _joinList(phen, isEn);
  }

  if (p.descriptor == 'SH') {
    final shower = isEn ? 'showers' : '阵性';
    if (phen.length == 1) {
      return isEn ? '${phen.first} showers' : '$shower${phen.first}';
    }
  }

  if (isEn) {
    return '$desc ${_joinList(phen, isEn)}';
  }
  return '${desc}${_joinList(phen, isEn)}';
}

String? _comboPhrase(String key, bool isEn) {
  final map = isEn ? _comboEn : _comboZh;
  return map[key];
}

String _applyModifiers(String core, _WxParts p, bool isEn) {
  var text = core;
  if (p.intensity == '+') {
    text = isEn ? 'Heavy $text' : '强$text';
  } else if (p.intensity == '-') {
    text = isEn ? 'Light $text' : '小$text';
  }
  if (p.vicinity) {
    text = isEn ? '$text in vicinity' : '附近$text';
  }
  return text;
}

String _joinList(List<String> items, bool isEn) {
  if (items.isEmpty) return '';
  if (items.length == 1) return items.first;
  return isEn ? items.join(' and ') : items.join('、');
}

String _phenomenonWord(String code, bool isEn) {
  final map = isEn ? _phenEn : _phenZh;
  return map[code] ?? code;
}

String _descriptorWord(String code, bool isEn) {
  final map = isEn ? _descEn : _descZh;
  return map[code] ?? code;
}

const _comboZh = {
  'RA': '雨',
  'DZ': '毛毛雨',
  'SN': '雪',
  'SG': '雪粒',
  'IC': '冰晶',
  'PL': '冰丸',
  'GR': '冰雹',
  'GS': '小雹',
  'UP': '不明降水',
  'BR': '轻雾',
  'FG': '雾',
  'FU': '烟',
  'VA': '火山灰',
  'DU': '浮尘',
  'SA': '沙',
  'HZ': '霾',
  'PY': '喷雾',
  'PO': '尘卷',
  'SQ': '飑',
  'FC': '漏斗云',
  'SS': '沙暴',
  'DS': '尘暴',
  'TS': '雷暴',
  'NSW': '无重要天气',
  'SHRA': '阵雨',
  'SHSN': '阵雪',
  'SHGR': '阵性冰雹',
  'SHGS': '小雹阵',
  'SHDZ': '阵性毛毛雨',
  'TSRA': '雷暴伴雨',
  'TSSN': '雷暴伴雪',
  'TSGR': '雷暴伴冰雹',
  'TSGS': '雷暴伴小雹',
  'TSDZ': '雷暴伴毛毛雨',
  'RASN': '雨夹雪',
  'SNRA': '雨夹雪',
  'FZRA': '冻雨',
  'FZDZ': '冻毛毛雨',
  'FZFG': '冻雾',
  'BLSN': '吹雪',
  'BLDU': '吹尘',
  'BLSA': '吹沙',
  'DRSN': '低吹雪',
  'DRDU': '低吹尘',
  'DRSA': '低吹沙',
  'MIFG': '浅雾',
  'BCFG': '碎雾',
  'PRFG': '部分雾',
  'REFZRA': '近时冻雨',
  'RERA': '近时雨',
};

const _comboEn = {
  'RA': 'Rain',
  'DZ': 'Drizzle',
  'SN': 'Snow',
  'SG': 'Snow grains',
  'IC': 'Ice crystals',
  'PL': 'Ice pellets',
  'GR': 'Hail',
  'GS': 'Small hail',
  'UP': 'Unknown precipitation',
  'BR': 'Mist',
  'FG': 'Fog',
  'FU': 'Smoke',
  'VA': 'Volcanic ash',
  'DU': 'Dust',
  'SA': 'Sand',
  'HZ': 'Haze',
  'PY': 'Spray',
  'PO': 'Dust whirls',
  'SQ': 'Squalls',
  'FC': 'Funnel cloud',
  'SS': 'Sandstorm',
  'DS': 'Duststorm',
  'TS': 'Thunderstorm',
  'NSW': 'No significant weather',
  'SHRA': 'Rain showers',
  'SHSN': 'Snow showers',
  'SHGR': 'Hail showers',
  'SHGS': 'Small hail showers',
  'SHDZ': 'Drizzle showers',
  'TSRA': 'Thunderstorm with rain',
  'TSSN': 'Thunderstorm with snow',
  'TSGR': 'Thunderstorm with hail',
  'TSGS': 'Thunderstorm with small hail',
  'TSDZ': 'Thunderstorm with drizzle',
  'RASN': 'Rain and snow',
  'SNRA': 'Rain and snow',
  'FZRA': 'Freezing rain',
  'FZDZ': 'Freezing drizzle',
  'FZFG': 'Freezing fog',
  'BLSN': 'Blowing snow',
  'BLDU': 'Blowing dust',
  'BLSA': 'Blowing sand',
  'DRSN': 'Low drifting snow',
  'DRDU': 'Low drifting dust',
  'DRSA': 'Low drifting sand',
  'MIFG': 'Shallow fog',
  'BCFG': 'Patches of fog',
  'PRFG': 'Partial fog',
  'REFZRA': 'Recent freezing rain',
  'RERA': 'Recent rain',
};

const _phenZh = {
  'TS': '雷暴',
  'RA': '雨',
  'SN': '雪',
  'DZ': '毛毛雨',
  'FG': '雾',
  'BR': '轻雾',
  'HZ': '霾',
  'FU': '烟',
  'VA': '火山灰',
  'DU': '尘',
  'SA': '沙',
  'SG': '雪粒',
  'IC': '冰晶',
  'PL': '冰丸',
  'GR': '冰雹',
  'GS': '小雹',
  'UP': '不明降水',
  'PY': '喷雾',
  'PO': '尘卷',
  'SQ': '飑',
  'FC': '漏斗云',
  'SS': '沙暴',
  'DS': '尘暴',
  'NSW': '无重要天气',
};

const _phenEn = {
  'TS': 'Thunderstorm',
  'RA': 'Rain',
  'SN': 'Snow',
  'DZ': 'Drizzle',
  'FG': 'Fog',
  'BR': 'Mist',
  'HZ': 'Haze',
  'FU': 'Smoke',
  'VA': 'Volcanic ash',
  'DU': 'Dust',
  'SA': 'Sand',
  'SG': 'Snow grains',
  'IC': 'Ice crystals',
  'PL': 'Ice pellets',
  'GR': 'Hail',
  'GS': 'Small hail',
  'UP': 'Unknown precipitation',
  'PY': 'Spray',
  'PO': 'Dust whirls',
  'SQ': 'Squalls',
  'FC': 'Funnel cloud',
  'SS': 'Sandstorm',
  'DS': 'Duststorm',
  'NSW': 'No significant weather',
};

const _descZh = {
  'RE': '近时',
  'MI': '浅',
  'BC': '碎片',
  'PR': '部分',
  'DR': '低吹',
  'BL': '吹',
  'SH': '阵性',
  'FZ': '冻',
};

const _descEn = {
  'RE': 'Recent',
  'MI': 'Shallow',
  'BC': 'Patches of',
  'PR': 'Partial',
  'DR': 'Low drifting',
  'BL': 'Blowing',
  'SH': 'Showers of',
  'FZ': 'Freezing',
};
