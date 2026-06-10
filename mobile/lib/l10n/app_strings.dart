import 'package:flutter/material.dart';

import 'wx_phenomenon.dart';

/// UI strings for zh / en.
class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;

  bool get isEn => languageCode == 'en';

  String get appName => isEn ? 'AvBrief' : '航报通';
  String get languageSwitchToEn => 'EN';
  String get languageSwitchToZh => '中文';

  String get favorites => isEn ? 'Favorites' : '关注机场';
  String get logout => isEn ? 'Log out' : '退出';
  String get manage => isEn ? 'Manage' : '管理';
  String get sectionAirportWx => isEn ? 'Airport (METAR/TAF)' : '空港航站（METAR/TAF）';
  String get myFavorites => isEn ? 'My favorites' : '我的关注';
  String get icaoOrNameLabel => isEn ? 'ICAO or airport name' : 'ICAO 或机场名称';
  String get icaoOrNameHint => isEn ? 'Heathrow, JFK, CTU, Chengdu…' : '双流、成都、CTU、Chengdu …';
  String get queryAirportWx => isEn ? 'Query airport wx' : '查询机场报';
  String get sectionRouteWx => isEn ? 'Route (SIGMET / PIREP)' : '航路航线（SIGMET / PIREP）';
  String get myRoutes => isEn ? 'My routes' : '我的航路';
  String routeHelp(int maxPoints) => isEn
      ? 'Add 2–$maxPoints airports as waypoints. Results show SIGMET decode and PIREP/AIREP symbols on the map.'
      : '添加 2–$maxPoints 个机场作为航路点，查询后查看地图、SIGMET 解读与 PIREP/AIREP 符号。';
  String get noRouteWaypoints => isEn ? 'No waypoints yet' : '尚未添加航路点';
  String routeBuffer(int nm) => isEn ? 'Route buffer: $nm NM' : '航路缓冲区：$nm NM';
  String get queryRouteWx => isEn ? 'Query route wx' : '查询航路天气';

  String get agentTitle => isEn ? 'Weather assistant' : '智能助手';
  String get agentOpen => isEn ? 'Weather assistant' : '智能助手';
  String get agentIntroTitle => isEn ? 'Weather assistant' : '智能天气助手';
  String get agentIntroBody => isEn
      ? 'For full AI summaries, add your DeepSeek API Key in assistant settings.\n'
          'No key yet? Contact the author for a trial key.\n\n'
          'You can still use basic weather and air-quality queries without a key — forecast cards will work.'
      : '若需完整智能解读服务，请在助手设置中填写 DeepSeek API Key。\n'
          '若暂无 Key，可联系作者获取试用 Key。\n\n'
          '不填写也可使用基础天气与空气质量查询，数据卡片正常展示。';
  String get agentIntroDontShowAgain => isEn ? "Don't show again" : '不再提示';
  String get agentIntroClose => isEn ? 'Got it' : '知道了';
  String get agentSettings => isEn ? 'Assistant settings' : '助手设置';
  String get agentConfigure => isEn ? 'Configure' : '去配置';
  String get agentNoKeyBanner => isEn
      ? 'LLM not configured — local parsing still works. Weather uses Open-Meteo ECMWF API.'
      : '本安装包未内置 LLM Key — 仍可用本地规则查询。天气数据来自 Open-Meteo ECMWF API。';
  String get agentEmptyTitle => isEn ? 'Ask about city weather' : '问我任意城市天气';
  String get agentEmptySubtitle => isEn
      ? 'Weather from Open-Meteo ECMWF API (IFS 0.25° model forecast, not surface observations).'
      : '天气数据来自 Open-Meteo ECMWF API（IFS 0.25° 模式预报，非地面观测）。';
  String get agentAirQualitySourceNote => isEn
      ? 'Air quality from Open-Meteo Air Quality API (CAMS model).'
      : '空气质量来自 Open-Meteo Air Quality API（CAMS 模式）。';
  String get agentModelForecastDisclaimer => isEn
      ? 'Model output only — not official observations.'
      : '均为模式预报结果，非官方实况观测。';
  String get agentInputHint => isEn ? 'Beijing weather or air quality?' : '北京天气或空气质量怎么样？';
  String get agentRecentQuestions => isEn ? 'Recent questions' : '最近提问';
  String get agentWorking => isEn ? 'Working…' : '处理中…';
  String get agentNoAnswer => isEn ? 'No answer generated.' : '未生成回答。';
  String get agentApiKeyConfigured => isEn ? 'Configured (tap to change)' : '已配置（点击修改）';
  String get agentApiKeyNotSet => isEn ? 'Not set (tap to add)' : '未配置（点击添加）';
  String get agentApiKeyEditHint => isEn ? 'Enter new key; leave blank to keep current' : '输入新 Key；留空则保持不变';
  String get cancel => isEn ? 'Cancel' : '取消';
  String get confirm => isEn ? 'OK' : '确定';
  String get agentSettingsHelp => isEn
      ? 'Optional override. Release APKs built with build_release_apk.ps1 already include LLM settings — installers need not change anything.'
      : '可选覆盖项。用 build_release_apk.ps1 打的正式包已内置 LLM 配置，安装者无需修改。';
  String get agentApiKeyLabel => isEn ? 'API Key' : 'API Key';
  String get agentBaseUrlLabel => isEn ? 'Base URL' : '接口地址';
  String get agentModelLabel => isEn ? 'Model' : '模型';
  String get agentSaveSettings => isEn ? 'Save' : '保存';
  String get agentSettingsSaved => isEn ? 'Settings saved' : '设置已保存';
  String get agentCardModelNote => isEn
      ? 'Model forecast via Open-Meteo ECMWF API — not surface observations.'
      : '模式预报 · Open-Meteo ECMWF API · 非地面观测';
  String get agentCardAqiTitle => isEn ? 'Air Quality' : '空气质量';
  String get agentCardForecastTitle => isEn ? 'Daily forecast' : '逐日预报';
  String get agentCardForecastSwipeHint => isEn ? 'Swipe left for trends' : '左滑查看趋势';
  String get agentCardForecastTrendTitle => isEn ? 'Hourly trends' : '逐时趋势';
  String get agentCardMetricTemp => isEn ? 'Temp' : '温度';
  String get agentCardMetricHumidity => isEn ? 'Humidity' : '湿度';
  String get agentCardMetricWind => isEn ? 'Wind' : '风速';
  String get agentCardMetricPrecipProb => isEn ? 'Rain %' : '降水概率';
  String get agentChartScrollHint => isEn ? 'Swipe chart horizontally' : '图表左右滑动';
  String get agentChartFullscreen => isEn ? 'Full screen' : '全屏';
  String get agentChartFullscreenHint =>
      isEn ? 'Swipe hourly columns horizontally' : '逐时表格可左右滑动';
  String get agentChartTapDotHint => isEn ? 'Tap a day above to jump' : '点击上方日期跳转';
  String get agentWindyTapHint => isEn ? 'Tap an hour column · swipe for more' : '点击小时列 · 左右滑动查看更多';
  String get agentWindyRowHour => isEn ? 'Hour' : '小时';
  String get agentWindyRowTemp => isEn ? 'Temp °C' : '温度 °C';
  String get agentWindyRowRain => isEn ? 'Rain mm' : '雨 mm';
  String get agentWindyRowHumidity => isEn ? 'RH %' : '湿度 %';
  String get agentWindyRowWind => isEn ? 'Wind m/s' : '风 m/s';
  String get agentWindyRowGust => isEn ? 'Gust m/s' : '阵风 m/s';
  String get agentWindyRowDir => isEn ? 'Dir' : '风向';
  String get agentWindyRowCloud => isEn ? 'Cloud' : '总云量';
  String get agentWindyRowLowCloud => isEn ? 'Low cloud' : '低云';
  String get agentWindyRowAqi => isEn ? 'AQI' : 'AQI';
  String get agentWindyRowPm25 => isEn ? 'PM2.5' : 'PM2.5';
  String get agentWindyRowPm10 => isEn ? 'PM10' : 'PM10';
  String get agentWindyRowO3 => isEn ? 'O₃' : 'O₃';
  String agentCardFeelsLike(String temp) => isEn ? 'Feels like ${temp}°C' : '体感 ${temp}°C';
  String agentCardHumidity(String value) => isEn ? 'Humidity $value' : '湿度 $value';
  String agentCardWind(String speed, String dir) {
    if (dir.isEmpty) return isEn ? 'Wind $speed km/h' : '风速 $speed km/h';
    return isEn ? 'Wind $speed km/h $dir' : '风速 $speed km/h $dir风';
  }
  String agentCardPrecip(String mm) => isEn ? 'Precip $mm mm' : '降水 $mm mm';

  String get saveRoute => isEn ? 'Save route' : '保存航路';
  String get unsaveRoute => isEn ? 'Remove saved route' : '取消保存航路';
  String get routeSaved => isEn ? 'Route saved' : '已保存航路';
  String get routeUnsaved => isEn ? 'Saved route removed' : '已取消保存航路';
  String get routeDataNote => isEn
      ? 'SIGMET / PIREP from AWC; network required. PIREPs are dense over US/N Atlantic, sparse in Asia. Routes stored on device only.'
      : 'SIGMET / PIREP 数据来自 AWC；需联网。PIREP 在北美/北大西洋较密，亚洲可能较少。保存的航路仅存在本机。';

  String get routePointSearchHint =>
      isEn ? 'ICAO / airport name / @N001 custom point' : 'ICAO / 机场名 / @N001 自定义导航点';
  String get importRouteConfigTitle => isEn ? 'Import route config' : '导入航路配置';
  String get importTabWaypoints => isEn ? 'Waypoints (@…)' : '导航点 (@…)';
  String get importTabRoutes => isEn ? 'Route plans' : '航线计划';
  String get importWaypointsHelp => isEn
      ? 'Custom nav points for routes only. ID: @ + 1–8 chars (A–Z, 0–9, _). Lines: ID, NAME, LAT, LON.'
      : '仅用于航路航线的自定义导航点。ID：@ + 1–8 位（A–Z、0–9、_）。每行：ID, 名称, 纬度, 经度。';
  String get importRoutesHelp => isEn
      ? 'Route ID 1–6 chars; name ≤ 6 chars. Points: ICAO or @ waypoint. Same ID overwrites on import.'
      : '航线 ID 1–6 位；名称 ≤ 6 字。航路点：ICAO 或 @ 导航点。相同 ID 导入时覆盖。';
  String get importLoadExample => isEn ? 'Load example' : '载入示例';
  String get importPasteHint => isEn ? 'Paste config text here…' : '在此粘贴配置文本…';
  String get importValidate => isEn ? 'Validate' : '校验';
  String get importConfirm => isEn ? 'Import' : '导入';
  String importPreviewWaypoints(int n) => isEn ? 'OK — $n waypoint(s) ready to import' : '校验通过 — 可导入 $n 个导航点';
  String importPreviewRoutes(int n) => isEn ? 'OK — $n route(s) ready to import' : '校验通过 — 可导入 $n 条航线';
  String importWaypointsDone(int n) => isEn ? 'Imported $n waypoint(s)' : '已导入 $n 个导航点';
  String importRoutesDone(int n) => isEn ? 'Imported $n route(s)' : '已导入 $n 条航线';
  String get configRoutes => isEn ? 'Config routes' : '配置航线';
  String get importConfig => isEn ? 'Import config' : '导入配置';
  String get pointAlreadyOnRoute => isEn ? 'Point already on route' : '该点已在航路中';
  String routeTemplateResolveFailed(String refs) =>
      isEn ? 'Cannot resolve route points: $refs' : '无法解析航路点：$refs';

  String maxRoutePointsN(int n) => isEn ? 'At most $n waypoints' : '最多 $n 个航路点';
  String get airportAlreadyOnRoute => isEn ? 'Airport already on route' : '该机场已在航路中';
  String coordsFetchFailed(String icao) => isEn
      ? 'Cannot get coordinates for $icao'
      : '无法获取 $icao 坐标';
  String get needTwoWaypointsToSave => isEn ? 'Need at least 2 waypoints to save' : '至少 2 个航路点才能保存';
  String get needTwoWaypointsToQuery => isEn ? 'Add at least 2 waypoints' : '请至少添加 2 个航路点';

  String selectedNote(String label) => isEn ? 'Selected: $label' : '已选择：$label';
  String identifiedNote(String label) => isEn ? 'Identified: $label' : '已识别：$label';
  String identifiedByIata(String iata, String label) =>
      isEn ? 'Matched IATA $iata: $label' : '已按 IATA $iata 识别：$label';

  List<String> airportHintExamples() => isEn
      ? [
          'Global ICAO: OERK, KJFK, EGLL',
          'IATA: RUH, JFK, CTU',
          'Chinese: 成都, 上海, 利雅得',
          'English: Chengdu, Heathrow',
        ]
      : [
          '全球 ICAO：OERK、KJFK、EGLL',
          'IATA：RUH、JFK、CTU',
          '中文：成都、上海、利雅得、双流',
          '英文：Chengdu、Heathrow',
        ];

  String get airportSearchHint => isEn ? 'ICAO / name / Chinese' : 'ICAO / 名称 / 中文';
  String get addRouteWaypoint => isEn ? 'Add waypoint' : '添加航路点';

  String get searchInputEmpty =>
      isEn ? 'Enter ICAO, IATA, or airport name (Chinese/English)' : '请输入 ICAO、IATA 或机场名称（中/英文）';
  String iataNotFound(String code) => isEn ? 'IATA code $code not found' : '未找到 IATA 代码 $code';
  String ambiguousAirports(String query, int count) =>
      isEn ? '"$query" matches $count airports — choose one:' : '「$query」匹配 $count 个机场，请选择：';
  String airportNotFound(String query) => isEn
      ? 'No match for "$query". Try ICAO (OERK), IATA (RUH), city/airport name in Chinese or English.'
      : '未识别「$query」。可试 ICAO（如 OERK）、IATA（RUH）、中文城市/机场名（如 成都、双流）或英文名称';
  String get invalidIcao => isEn ? 'Invalid ICAO code' : '无效的 ICAO';

  String airportWxTitle(String icao) => isEn ? 'Airport · $icao' : '机场报 · $icao';
  String get addFavorite => isEn ? 'Add to favorites' : '加入关注';
  String get removeFavorite => isEn ? 'Remove favorite' : '取消关注';
  String get favoriteAdded => isEn ? 'Added to favorites' : '已加入关注';
  String get favoriteRemoved => isEn ? 'Removed from favorites' : '已取消关注';
  String get awcLocalDecodeNote => isEn
      ? 'Live data from AviationWeather.gov, decoded on device. If the obs time or raw text differs between queries, a newer report was issued.'
      : '实时数据来自 AviationWeather.gov，手机本地解码。若两次查询的观测时间或原文不同，说明已发布新报。';
  String get noMetarTaf => isEn ? 'No METAR / TAF received' : '未获取到 METAR / TAF 数据';
  String get obsTime => isEn ? 'Obs' : '观测';
  String get issueTime => isEn ? 'Issue' : '发报';
  String get wind => isEn ? 'Wind' : '风';
  String get visibility => isEn ? 'Visibility' : '能见度';
  String get weather => isEn ? 'Weather' : '天气';
  String get clouds => isEn ? 'Clouds' : '云';
  String get trend => isEn ? 'Trend' : '趋势';
  String trendExplain(String code) {
    switch (code.toUpperCase()) {
      case 'NOSIG':
        return isEn
            ? 'NOSIG — No significant change expected in the next 2 hours'
            : '预计随后 2 小时内无显著变化';
      default:
        return code;
    }
  }

  String get termHelp => isEn ? 'What does this mean?' : '含义说明';

  String get changeGroups => isEn ? 'Forecast changes' : '预报变化';

  String tafPeriod(int fromDay, int fromHour, int toDay, int toHour) => isEn
      ? '${fromDay}th ${fromHour.toString().padLeft(2, '0')}:00–${toDay}th ${toHour.toString().padLeft(2, '0')}:00 UTC'
      : '${fromDay}日${fromHour.toString().padLeft(2, '0')}:00 至 ${toDay}日${toHour.toString().padLeft(2, '0')}:00（UTC）';

  String tafTimeOnDay(int day, int hour) =>
      isEn ? '${day}th ${hour.toString().padLeft(2, '0')}:00 UTC' : '${day}日${hour.toString().padLeft(2, '0')}:00（UTC）';

  String tafFromTime(int day, int hour, {int minute = 0}) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    if (minute != 0) {
      return isEn ? '${day}th $h:$m UTC' : '${day}日$h:$m（UTC）';
    }
    return isEn ? '${day}th $h:00 UTC' : '${day}日$h:00（UTC）';
  }

  String tafMaxTemp(int c, String when) => isEn ? 'Max temperature $c °C at $when' : '最高气温 $c °C，出现于 $when';
  String tafMinTemp(int c, String when) => isEn ? 'Min temperature $c °C at $when' : '最低气温 $c °C，出现于 $when';

  String tafTempoLine(String period, String detail) =>
      isEn ? 'Temporary ($period): $detail' : '短时变化（$period）：$detail';

  String tafBecmgLine(String period, String detail) =>
      isEn ? 'Becoming ($period): $detail' : '临近转变（$period）：$detail';

  String tafProbLine(int prob, String detail) =>
      isEn ? '$prob% probability: $detail' : '发生概率$prob%：$detail';

  String tafProbTempoLine(int prob, String period, String detail) => isEn
      ? '$prob% probability, temporary ($period): $detail'
      : '发生概率$prob%，短时变化（$period）：$detail';

  String tafFmLine(String when, String detail) => isEn ? 'From $when: $detail' : '自 $when 起：$detail';

  String get tafCavokPhrase => isEn ? 'Ceiling and visibility OK' : '净空良好（能见≥10 km，无低云及显著天气）';

  String get tafNoDetail => isEn ? 'no further detail in group' : '该时段无更多要素';

  String tafVisMeters(int m) => _visMetersValue(m);

  String _visMetersValue(int m) {
    if (m >= 9999) return isEn ? '10 km or more' : '10 公里或以上';
    return isEn ? '$m m' : '$m 米';
  }

  /// Value-only visibility text for METAR/TAF labeled rows (no repeated「能见度」/ Visibility).
  String visibilityValue(String raw) {
    if (raw.isEmpty || raw == '—') return raw;
    final upper = raw.trim().toUpperCase();
    if (upper == 'CAVOK') return tafCavokPhrase;

    if (RegExp(r'^\d+\+$').hasMatch(raw.trim())) {
      final n = raw.trim().replaceAll('+', '');
      return _visSmGreaterThan(n);
    }

    if (upper.endsWith('SM')) {
      return _visSmToken(raw.trim().toUpperCase());
    }

    if (RegExp(r'^\d{4}$').hasMatch(raw.trim())) {
      return _visMetersValue(int.parse(raw.trim()));
    }

    final sm = double.tryParse(raw.trim());
    if (sm != null && sm > 0 && sm < 50) {
      return _visSmToken('${raw.trim().toUpperCase()}SM');
    }

    return raw;
  }

  /// Same as [visibilityValue]; kept for TAF narration and existing call sites.
  String visibilityExplain(String raw) => visibilityValue(raw);

  String _visSmToken(String token) {
    if (token.startsWith('M') && token.contains('/')) {
      final frac = token.substring(1, token.length - 2);
      final miles = _smPartToMiles(frac);
      if (isEn) {
        return 'Less than $frac statute mile${miles != null && miles > 1 ? 's' : ''}${miles != null ? _kmSuffix(miles, lessThan: true) : ''}';
      }
      return '小于 $frac 英里${miles != null ? _kmSuffix(miles, lessThan: true) : ''}';
    }

    if (token.contains('/') && !token.startsWith('P')) {
      final frac = token.substring(0, token.length - 2);
      final miles = _smPartToMiles(frac);
      if (isEn) {
        return '$frac statute mile${miles != null && miles > 1 ? 's' : ''}${miles != null ? _kmSuffix(miles) : ''}';
      }
      return '$frac 英里${miles != null ? _kmSuffix(miles) : ''}';
    }

    if (token.startsWith('P')) {
      final numPart = token.substring(1, token.length - 2);
      final miles = _smPartToMiles(numPart);
      if (isEn) {
        return 'Greater than $numPart statute mile${miles != null && miles > 1 ? 's' : ''}${miles != null ? _kmSuffix(miles, greaterThan: true) : ''}';
      }
      return '大于 $numPart 英里${miles != null ? _kmSuffix(miles, greaterThan: true) : ''}';
    }

    final numPart = token.substring(0, token.length - 2);
    final miles = _smPartToMiles(numPart);
    if (isEn) {
      return '$numPart statute mile${miles != null && miles > 1 ? 's' : ''}${miles != null ? _kmSuffix(miles) : ''}';
    }
    return '$numPart 英里${miles != null ? _kmSuffix(miles) : ''}';
  }

  String _visSmGreaterThan(String numPart) {
    final miles = _smPartToMiles(numPart);
    if (isEn) {
      return 'Greater than $numPart statute mile${miles != null && miles > 1 ? 's' : ''}${miles != null ? _kmSuffix(miles, greaterThan: true) : ''}';
    }
    return '大于 $numPart 英里${miles != null ? _kmSuffix(miles, greaterThan: true) : ''}';
  }

  double? _smPartToMiles(String part) {
    if (part.contains('/')) {
      final bits = part.split('/');
      if (bits.length == 2) {
        final n = int.tryParse(bits[0]);
        final d = int.tryParse(bits[1]);
        if (n != null && d != null && d != 0) return n / d;
      }
      return null;
    }
    return double.tryParse(part);
  }

  String _kmSuffix(double miles, {bool greaterThan = false, bool lessThan = false}) {
    final km = miles * 1.609344;
    final kmStr = km >= 10 ? km.toStringAsFixed(0) : km.toStringAsFixed(1);
    if (isEn) {
      if (greaterThan) return ' (~$kmStr km or more)';
      if (lessThan) return ' (~$kmStr km or less)';
      return ' (~$kmStr km)';
    }
    if (greaterThan) return '（约 $kmStr 公里以上）';
    if (lessThan) return '（约 $kmStr 公里以下）';
    return '（约 $kmStr 公里）';
  }

  String tafVisSm(String sm) => visibilityExplain(sm);

  String windDirectionLabel(String dir) {
    if (dir.toUpperCase() == 'VRB') {
      return isEn ? 'Variable direction' : '风向不定';
    }
    return '$dir°';
  }

  String tafWindPhrase(
    String dir,
    int speed,
    bool mps, {
    int? gust,
    String? varFrom,
    String? varTo,
  }) {
    final unit = mps ? 'm/s' : 'kt';
    final gustPart = gust != null ? (isEn ? ' gust $gust $unit' : '，阵风$gust $unit') : '';
    final varPart = varFrom != null && varTo != null
        ? (isEn ? ', direction varying $varFrom°–$varTo°' : '，风向在 ${varFrom}°–${varTo}° 之间变化')
        : '';
    if (dir.toUpperCase() == 'VRB') {
      return isEn
          ? 'Variable direction, $speed $unit$gustPart$varPart'
          : '风向不定，$speed $unit$gustPart$varPart';
    }
    return isEn
        ? 'Wind $dir°, $speed $unit$gustPart$varPart'
        : '风向 $dir°，风速 $speed $unit$gustPart$varPart';
  }

  String tafCloudLayer(String cover, String? height, String? type) {
    final coverWord = _cloudCoverWord(cover);
    if (height == null || height.isEmpty) return coverWord;
    final ft = int.parse(height) * 100;
    final extra = type != null ? ' ${_cloudTypeWord(type)}' : '';
    return isEn ? '$coverWord, base $ft ft$extra' : '$coverWord，云底 $ft 英尺$extra';
  }

  /// Human-readable clouds line for METAR/TAF result cards.
  String cloudsExplain(String raw) {
    if (raw.isEmpty || raw == '—') return raw;
    if (raw.trim().toUpperCase() == 'CAVOK') return tafCavokPhrase;

    final layers = RegExp(r'\b(FEW|SCT|BKN|OVC|VV|SKC|CLR|NSC)(\d{3})?(CB|TCU)?\b').allMatches(raw);
    if (layers.isEmpty) return raw;
    return layers.map((m) => tafCloudLayer(m.group(1)!, m.group(2), m.group(3))).join(isEn ? '; ' : '；');
  }

  /// Decoded wx token string (e.g. `BR`, `TSRA`, `-RA`) → readable phrase(s).
  String weatherExplain(String raw) {
    if (raw.isEmpty || raw == '—') return raw;

    final tokens = raw.trim().split(RegExp(r'\s+'));
    final found = <String>[];
    for (final token in tokens) {
      if (token.isEmpty) continue;
      final phrase = wxPhenomenon(token);
      if (phrase.isNotEmpty && !found.contains(phrase)) found.add(phrase);
    }
    if (found.isEmpty) return raw;
    if (found.length == 1 && found.first == tokens.single) return raw;
    return found.join(isEn ? ', ' : '，');
  }

  String _cloudCoverWord(String cover) {
    if (isEn) {
      return switch (cover.toUpperCase()) {
        'FEW' => 'Few clouds',
        'SCT' => 'Scattered clouds',
        'BKN' => 'Broken clouds',
        'OVC' => 'Overcast',
        'VV' => 'Vertical visibility layer',
        'SKC' => 'Clear sky',
        'CLR' => 'Clear below 12,000 ft',
        'NSC' => 'No significant clouds (below reporting threshold)',
        _ => cover,
      };
    }
    return switch (cover.toUpperCase()) {
      'FEW' => '少云',
      'SCT' => '散云',
      'BKN' => '多云',
      'OVC' => '阴天',
      'VV' => '垂直能见度层',
      'SKC' => '晴空（无云）',
      'CLR' => '无云（12000 英尺以下无云）',
      'NSC' => '无显著云（云量未达到报告标准）',
      _ => cover,
    };
  }

  String _cloudTypeWord(String type) {
    if (isEn) return type == 'CB' ? 'cumulonimbus' : 'towering cumulus';
    return type == 'CB' ? '积雨云' : '浓积云';
  }

  String wxPhenomenon(String token) => explainWxPhenomenon(token, isEn: isEn);
  String get tempDew => isEn ? 'Temp / dewpoint' : '气温 / 露点';
  String get altimeter => isEn ? 'Altimeter' : '气压';
  String get flightRules => isEn ? 'Flight category' : '飞行规则';
  String get baseWind => isEn ? 'Base wind' : 'BASE 风';
  String get rawReport => isEn ? 'Raw text' : '原始报文';

  String get favoritesTitle => isEn ? 'Favorite airports' : '关注机场';
  String get favoritesLocalNote => isEn ? 'Favorites are stored on this device.' : '关注列表保存在本手机。';
  String get weatherAlerts => isEn ? 'Significant wx alerts' : '重要天气通知';
  String get weatherAlertsDesc => isEn
      ? 'Notify when a favorite METAR is MVFR or worse, or reports TS/FG etc. Checks AWC when app is open (~every 5 min).'
      : '关注机场 METAR 出现 MVFR 及以下或雷暴、大雾等时推送；直连 AWC，无需后台。App 打开或回到前台时检查，前台约每 5 分钟再查一次。';
  String get notificationPermissionHint =>
      isEn ? 'Allow notifications in system settings' : '请在系统设置中允许通知权限';
  String get addFavoriteField => isEn ? 'Add favorite' : '添加关注';
  String get addToFavoritesList => isEn ? 'Add to list' : '添加到关注列表';
  String get noFavorites => isEn ? 'No favorite airports' : '暂无关注机场';
  String favoriteAddedLabel(String label) => isEn ? 'Following $label' : '已关注 $label';

  String get savedRoutesTitle => isEn ? 'Saved routes' : '保存的航路';
  String get savedRoutesNote =>
      isEn ? 'Routes are stored on device and available from the home screen.' : '航路保存在本手机，与关注机场一样可在首页快速选用。';
  String get noSavedRoutes => isEn ? 'No saved routes' : '暂无保存的航路';
  String get delete => isEn ? 'Delete' : '删除';
  String routeSubtitle(String summary, int nm) =>
      isEn ? '$summary · buffer $nm NM' : '$summary · 缓冲区 $nm NM';

  String get refresh => isEn ? 'Refresh' : '重新查询';
  String get routeWxDecode => isEn ? 'Route wx decode' : '航路天气解读';
  String get queryProgressHint => isEn
      ? 'Plane position on map shows progress · Remote routes may take 30–90 s'
      : '飞机沿航路移动表示查询进度 · 远程航路约需 30–90 秒';
  String get queryingRouteWx => isEn ? 'Querying route weather…' : '正在查询航路天气';
  String get stepSigmet => isEn ? 'SIGMET data' : 'SIGMET 数据';
  String get stepPirep => isEn ? 'PIREP / AIREP' : 'PIREP / AIREP';
  String get stepMatch => isEn ? 'Route matching' : '航路匹配';
  String queryProgressDetail(int pct) => isEn
      ? 'The plane on the map shows progress ($pct%). Data from AWC overseas servers — keep network connected.'
      : '上方地图中，小飞机沿航路飞行位置对应当前进度（$pct%）。数据来自 AWC 海外服务器，请保持网络畅通。';
  String get connectingAwc => isEn ? 'Connecting to AWC…' : '正在连接 AWC…';
  String get matchingCorridor => isEn ? 'Matching route corridor…' : '正在匹配航路缓冲区…';
  String get queryComplete => isEn ? 'Complete' : '查询完成';
  String sigmetSegment(int i, int total) => isEn ? 'SIGMET segment $i/$total' : 'SIGMET 分区 $i/$total';
  String get sigmetDone => isEn ? 'SIGMET complete' : 'SIGMET 完成';
  String pirepSegment(int i, int total) => isEn ? 'PIREP/AIREP segment $i/$total' : 'PIREP/AIREP 分区 $i/$total';
  String get pirepDone => isEn ? 'PIREP/AIREP complete' : 'PIREP/AIREP 完成';
  String get noSigmetMatch => isEn ? 'No matching SIGMET' : '暂无匹配的 SIGMET';
  String get awcSourceLine => isEn ? 'AWC isigmet + pirep' : 'AWC isigmet + pirep';
  String get prevReport => isEn ? 'Previous' : '上一条';
  String get nextReport => isEn ? 'Next' : '下一条';
  String get close => isEn ? 'Close' : '关闭';
  String get urgentPirepTitle => isEn ? 'Urgent pilot report' : '紧急飞行员报告';
  String get flightCategoryHelp => isEn ? 'Flight category help' : '飞行类别说明';
  String get pirepTypeLabelField => isEn ? 'Type' : '类型';
  String get position => isEn ? 'Position' : '位置';
  String get aircraft => isEn ? 'Aircraft' : '机型';
  String get station => isEn ? 'Station' : '关联台站';
  String distanceFromRouteNm(int nm) => isEn ? '~$nm NM from route' : '距航路约 $nm NM';

  String awcNoDataPlain(String code) =>
      isEn ? 'No METAR/TAF for $code.' : '暂无 $code 的 METAR/TAF。';

  String awcNoDataWithAlternate(String code, String cityLabel, String examples) => isEn
      ? 'No METAR/TAF for $code. Try the main airport for $cityLabel (e.g. $examples).'
      : '暂无 $code 的 METAR/TAF。可改查$cityLabel主要机场（如 $examples）。';
  String awcRequestFailed(int code) =>
      isEn ? 'AWC request failed ($code)' : 'AWC 请求失败: $code';
  String get sigmetNetworkTimeout => isEn
      ? 'SIGMET request failed: network timeout. Check connection and retry.'
      : 'SIGMET 请求失败：网络超时，请检查网络后重试';
  String get sigmetHttp504 => isEn
      ? 'AWC timed out (504). Retried by route segment — try another network or retry later.'
      : 'AWC 服务器响应超时（504）。已按航路分区重试；请换 WiFi 或稍后再试';
  String sigmetHttpUnavailable(int code) => isEn
      ? 'AWC temporarily unavailable ($code). Retry later.'
      : 'AWC 服务暂时不可用（$code），请稍后再试';
  String sigmetRequestFailed(int code) =>
      isEn ? 'SIGMET request failed ($code)' : 'SIGMET 请求失败（$code）';
  String get pirepNetworkTimeout =>
      isEn ? 'PIREP request failed: network timeout' : 'PIREP 请求失败：网络超时';
  String get pirepHttp504 => isEn ? 'AWC PIREP timed out (504)' : 'AWC PIREP 响应超时（504）';
  String pirepHttpUnavailable(int code) => isEn
      ? 'AWC PIREP temporarily unavailable ($code)'
      : 'AWC PIREP 服务暂时不可用（$code）';
  String pirepRequestFailed(int code) =>
      isEn ? 'PIREP request failed ($code)' : 'PIREP 请求失败（$code）';
  String get networkError => isEn
      ? 'Network error. Check emulator/device internet and retry.'
      : '网络异常，请检查模拟器/手机网络后重试。';
  String get awcNetworkTimeout => isEn
      ? 'AWC request timed out. Check network and retry.'
      : 'AWC 请求超时，请检查网络后重试。';

  String labelColon(String label, String value) => isEn ? '$label: $value' : '$label：$value';

  String friendlyError(Object e) {
    final s = e.toString();
    if (s.startsWith('Bad state: ')) return s.substring('Bad state: '.length);
    if (s.startsWith('FormatException: ')) return s.substring('FormatException: '.length);
    if (s.startsWith('StateError: ')) return s.substring('StateError: '.length);
    if (s.startsWith('Exception: ')) return s.substring('Exception: '.length);
    final lower = s.toLowerCase();
    if (lower.contains('socket') ||
        lower.contains('failed host lookup') ||
        lower.contains('network is unreachable') ||
        lower.contains('connection timed out') ||
        lower.contains('connection refused') ||
        lower.contains('internet_disconnected') ||
        lower.contains('network error')) {
      return networkError;
    }
    if (lower.contains('timeout')) return awcNetworkTimeout;
    return s;
  }

  String routeInfoLine({
    required int sigmetHits,
    required int sigmetActive,
    required int pirepHits,
    required int pirepFetched,
    required int pirepLocs,
    required int pirepHazard,
    required int bufferNm,
    required bool pirepOverlap,
  }) {
    final parts = <String>[];
    if (sigmetHits > 0) {
      parts.add(isEn
          ? 'SIGMET $sigmetHits (active $sigmetActive)'
          : 'SIGMET $sigmetHits 条（有效 $sigmetActive 条）');
    } else {
      parts.add(isEn ? 'SIGMET none (active $sigmetActive)' : 'SIGMET 无匹配（有效 $sigmetActive 条）');
    }
    if (pirepHits > 0) {
      final overlap = pirepOverlap ? (isEn ? ' · $pirepLocs loc (spread)' : ' · $pirepLocs 处（同位置已散开）') : '';
      final hazard = pirepHazard > 0
          ? (isEn ? ' ($pirepHazard with icing/turb)' : '（$pirepHazard 条含积冰/颠簸等）')
          : '';
      parts.add(isEn ? 'PIREP/AIREP $pirepHits$overlap$hazard' : 'PIREP/AIREP $pirepHits 条$overlap$hazard');
    } else {
      parts.add(isEn
          ? 'PIREP/AIREP none (fetched $pirepFetched in 6h)'
          : 'PIREP/AIREP 无匹配（近 6h 共取 $pirepFetched 条）');
    }
    final tail = isEn ? ' · buffer $bufferNm NM · tap map symbols' : ' · 缓冲区 $bufferNm NM · 点地图符号查看';
    return '${parts.join(' · ')}$tail';
  }

  String hazardLabel(String hazard, {String qualifier = ''}) {
    const zh = {
      'TURB': '颠簸', 'ICE': '积冰', 'TS': '雷暴', 'VA': '火山灰', 'TC': '热带气旋',
      'MTW': '山地波', 'CLD': '云', 'IFR': 'IFR 条件', 'CONVECTIVE': '对流', 'WS': '风切变',
    };
    const en = {
      'TURB': 'Turbulence', 'ICE': 'Icing', 'TS': 'Thunderstorm', 'VA': 'Volcanic ash',
      'TC': 'Tropical cyclone', 'MTW': 'Mountain wave', 'CLD': 'Cloud', 'IFR': 'IFR conditions',
      'CONVECTIVE': 'Convective', 'WS': 'Wind shear',
    };
    final map = isEn ? en : zh;
    final base = map[hazard.toUpperCase()] ?? hazard;
    final q = qualifierLabel(qualifier);
    if (q.isEmpty) return base;
    return isEn ? '$base ($q)' : '$base（$q）';
  }

  String qualifierLabel(String q) {
    switch (q.toUpperCase()) {
      case 'SEV': return isEn ? 'severe' : '严重';
      case 'MOD': return isEn ? 'moderate' : '中等';
      case 'EMBD': return isEn ? 'embedded' : '云内嵌';
      case 'ISOL': return isEn ? 'isolated' : '孤立';
      case 'FRQ': return isEn ? 'frequent' : '频繁';
      case 'OBSC': return isEn ? 'obscured' : '遮蔽';
      default: return q;
    }
  }

  String sigmetAltitudeRange(int? baseFt, int? topFt) {
    if (baseFt != null && topFt != null) {
      return 'FL${(baseFt / 100).round()}–FL${(topFt / 100).round()} (${baseFt}–$topFt ft)';
    }
    if (topFt != null) return isEn ? 'To FL${(topFt / 100).round()}' : '至 FL${(topFt / 100).round()}';
    if (baseFt != null) return isEn ? 'From FL${(baseFt / 100).round()}' : '自 FL${(baseFt / 100).round()} 起';
    return isEn ? 'Altitude not stated' : '高度未注明';
  }

  String sigmetValidity(DateTime from, DateTime to, bool active) {
    final status = active
        ? (isEn ? 'active now' : '当前有效')
        : (isEn ? 'expired or not yet valid' : '已过期或未生效');
    return '${_fmt(from)} – ${_fmt(to)} UTC ($status)';
  }

  String sigmetMovement(int? dir, int? spd) {
    if (dir == null && spd == null) return '';
    final d = dir != null ? '$dir°' : '—';
    final s = spd != null ? '$spd kt' : '—';
    return isEn ? 'Movement $d at $s' : '移动方向 $d，速度 $s';
  }

  String get fir => isEn ? 'FIR' : '飞行情报区';
  String get seriesId => isEn ? 'Series' : '编号';
  String get hazardWx => isEn ? 'Hazard' : '危险天气';
  String get affectedAlt => isEn ? 'Affected altitudes' : '影响高度';
  String get validity => isEn ? 'Validity' : '有效期';
  String get awcReceived => isEn ? 'AWC receipt' : 'AWC 接收';
  String kindSummaryWaypointInside() => isEn ? 'Waypoint inside warning area' : '航路点落在警告区内';
  String kindSummaryRouteCrosses() => isEn ? 'Route segment crosses warning' : '航路段穿过警告区';

  String pirepTypeLabel({required bool urgent, required bool airep}) {
    if (urgent) return isEn ? 'Urgent PIREP' : '紧急 PIREP';
    if (airep) return isEn ? 'AIREP (auto)' : 'AIREP（自动报）';
    return isEn ? 'PIREP (pilot)' : 'PIREP（飞行员报）';
  }

  String intensityLabel(String s) {
    switch (s.toUpperCase()) {
      case 'NEG': return isEn ? 'none' : '无';
      case 'TRACE': return isEn ? 'trace' : '微量';
      case 'LGT': return isEn ? 'light' : '轻度';
      case 'MOD': return isEn ? 'moderate' : '中度';
      case 'SEV': return isEn ? 'severe' : '严重';
      default: return s.isEmpty ? '—' : s;
    }
  }

  String pirepFlLevel(int? fltLvl, String fltLvlType) {
    if (fltLvl == null) return isEn ? 'Altitude not stated' : '高度未注明';
    final fl = (fltLvl / 100).round();
    final type = fltLvlType.isNotEmpty ? ' · $fltLvlType' : '';
    return 'FL$fl (${fltLvl}00 ft)$type';
  }

  String pirepIcingLine(bool has, String i1, String type1, int? bas, int? top, String i2) {
    if (!has) return isEn ? 'Icing: none reported' : '积冰：无报告';
    final parts = <String>[];
    if (i1.isNotEmpty) {
      parts.add('${intensityLabel(i1)}${type1.isNotEmpty ? ' · $type1' : ''}');
      if (bas != null || top != null) {
        parts.add(isEn ? 'layer ${bas ?? '?'}-${top ?? '?'} (100 ft)' : '层 ${bas ?? '?'}-${top ?? '?'}（百英尺）');
      }
    }
    if (i2.isNotEmpty && i2.toUpperCase() != i1.toUpperCase()) {
      parts.add(isEn ? '(alt) ${intensityLabel(i2)}' : '（备）${intensityLabel(i2)}');
    }
    return isEn ? 'Icing: ${parts.join(' ')}' : '积冰：${parts.join(' ')}';
  }

  String pirepTurbLine(bool has, String i1, String type1, String freq, int? bas, int? top, String i2) {
    if (!has) return isEn ? 'Turbulence: none reported' : '颠簸：无报告';
    final parts = <String>[];
    if (i1.isNotEmpty) {
      var s = intensityLabel(i1);
      if (type1.isNotEmpty) s += ' · $type1';
      if (freq.isNotEmpty) s += ' · $freq';
      parts.add(s);
      if (bas != null || top != null) {
        parts.add(isEn ? 'layer ${bas ?? '?'}-${top ?? '?'} (100 ft)' : '层 ${bas ?? '?'}-${top ?? '?'}（百英尺）');
      }
    }
    if (i2.isNotEmpty && i2.toUpperCase() != i1.toUpperCase()) {
      parts.add(isEn ? '(alt) ${intensityLabel(i2)}' : '（备）${intensityLabel(i2)}');
    }
    return isEn ? 'Turbulence: ${parts.join(' ')}' : '颠簸：${parts.join(' ')}';
  }

  String pirepSummaryTitle({
    required bool urgent,
    required bool hasIcing,
    required bool hasTurb,
    required bool hasWx,
    required String wxString,
    required bool airep,
  }) {
    if (urgent) return urgentPirepTitle;
    if (hasIcing && hasTurb) return isEn ? 'Icing + turbulence' : '积冰 + 颠簸';
    if (hasIcing) return isEn ? 'Icing' : '积冰';
    if (hasTurb) return isEn ? 'Turbulence' : '颠簸';
    if (hasWx) return wxString;
    return pirepTypeLabel(urgent: urgent, airep: airep);
  }

  String _fmt(DateTime dt) {
    final d = dt.toUtc();
    return '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}

class L10n extends InheritedWidget {
  const L10n({super.key, required this.strings, required super.child});

  final AppStrings strings;

  static AppStrings of(BuildContext context) {
    final w = context.dependOnInheritedWidgetOfExactType<L10n>();
    assert(w != null, 'L10n not found');
    return w!.strings;
  }

  @override
  bool updateShouldNotify(L10n oldWidget) => strings.languageCode != oldWidget.strings.languageCode;
}
