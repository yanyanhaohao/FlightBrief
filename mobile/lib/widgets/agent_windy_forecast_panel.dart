import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/open_meteo_models.dart';
import '../services/open_meteo_client.dart';

/// Windy-style forecast: daily overview strip + fixed-label hourly grid.
class WindyForecastPanel extends StatefulWidget {
  const WindyForecastPanel({
    super.key,
    required this.daily,
    required this.hourly,
    required this.english,
    this.expanded = false,
    this.onFullscreen,
  });

  final DailyForecastSnapshot daily;
  final HourlyForecastSnapshot hourly;
  final bool english;
  final bool expanded;
  final VoidCallback? onFullscreen;

  static const leftLabelWidth = 54.0;
  static const dayCardWidth = 58.0;
  static const dayStripHeight = 88.0;
  static const precipBarHeight = 10.0;

  static const rowDateH = 18.0;
  static const rowHourH = 22.0;
  static const rowIconH = 28.0;
  static const rowTempH = 38.0;
  static const rowRainH = 24.0;
  static const rowHumidityH = 28.0;
  static const rowWindH = 24.0;
  static const rowGustH = 28.0;
  static const rowDirH = 26.0;
  static const rowCloudH = 38.0;
  static const rowLowCloudH = 24.0;

  static double hourColWidth(bool expanded) => expanded ? 44.0 : 38.0;

  static double gridHeight() =>
      rowDateH +
      rowHourH +
      rowIconH +
      rowTempH +
      rowRainH +
      rowHumidityH +
      rowWindH +
      rowGustH +
      rowDirH +
      rowCloudH +
      rowLowCloudH;

  static double cloudRowTop() =>
      rowDateH + rowHourH + rowIconH + rowTempH + rowRainH + rowHumidityH + rowWindH + rowGustH + rowDirH;

  static double panelHeight(bool expanded) =>
      44 + dayStripHeight + precipBarHeight + 6 + gridHeight() + (expanded ? 8 : 28);

  @override
  State<WindyForecastPanel> createState() => _WindyForecastPanelState();
}

class _WindyForecastPanelState extends State<WindyForecastPanel> {
  final _hourScroll = ScrollController();
  final _dayScroll = ScrollController();

  late int _selectedDay;
  int? _selectedHour;
  bool _suppressHourScrollSync = false;

  List<HourlyForecastPoint> get _points => widget.hourly.points;

  double get _colW => WindyForecastLayout.hourColWidth(widget.expanded);

  @override
  void initState() {
    super.initState();
    _selectedDay = 0;
    _selectedHour = _points.isEmpty ? null : 0;
    _hourScroll.addListener(_onHourScroll);
  }

  @override
  void dispose() {
    _hourScroll.removeListener(_onHourScroll);
    _hourScroll.dispose();
    _dayScroll.dispose();
    super.dispose();
  }

  void _selectDay(int index) {
    if (index < 0 || index >= widget.daily.days.length) return;
    setState(() => _selectedDay = index);
    final day = widget.daily.days[index].date;
    final hourIdx = _points.indexWhere(
      (p) => p.time.year == day.year && p.time.month == day.month && p.time.day == day.day,
    );
    if (hourIdx >= 0) {
      _scrollToHour(hourIdx);
      setState(() => _selectedHour = hourIdx);
    }
    _scrollDayStripTo(index);
  }

  void _scrollDayStripTo(int dayIndex) {
    if (!_dayScroll.hasClients) return;
    final target = (dayIndex * WindyForecastLayout.dayCardWidth - 40)
        .clamp(0.0, _dayScroll.position.maxScrollExtent);
    _dayScroll.animateTo(target, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
  }

  void _onHourScroll() {
    if (_suppressHourScrollSync || !_hourScroll.hasClients || _points.isEmpty) return;

    final offset = _hourScroll.offset;
    final viewport = _hourScroll.position.viewportDimension;
    final centerIndex =
        ((offset + viewport * 0.35) / _colW).floor().clamp(0, _points.length - 1);
    final p = _points[centerIndex];
    final dayIdx = _dayIndexForPoint(p);
    if (dayIdx != null && dayIdx != _selectedDay) {
      setState(() => _selectedDay = dayIdx);
      _scrollDayStripTo(dayIdx);
    }
  }

  int? _dayIndexForPoint(HourlyForecastPoint p) {
    final idx = widget.daily.days.indexWhere(
      (d) => d.date.year == p.time.year && d.date.month == p.time.month && d.date.day == p.time.day,
    );
    return idx >= 0 ? idx : null;
  }

  void _selectHour(int index) {
    setState(() => _selectedHour = index);
    final dayIdx = _dayIndexForPoint(_points[index]);
    if (dayIdx != null && dayIdx != _selectedDay) {
      setState(() => _selectedDay = dayIdx);
      _scrollDayStripTo(dayIdx);
    }
  }

  void _scrollToHour(int index) {
    if (!_hourScroll.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToHour(index));
      return;
    }
    final target = (index * _colW - 80).clamp(0.0, _hourScroll.position.maxScrollExtent);
    _suppressHourScrollSync = true;
    _hourScroll
        .animateTo(target, duration: const Duration(milliseconds: 280), curve: Curves.easeOut)
        .whenComplete(() => _suppressHourScrollSync = false);
  }

  bool _isDayStart(int index) {
    if (index == 0) return true;
    final a = _points[index].time;
    final b = _points[index - 1].time;
    return a.year != b.year || a.month != b.month || a.day != b.day;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = L10n.of(context);
    final points = _points;

    if (points.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(child: Text(widget.english ? 'No hourly data' : '暂无逐时数据')),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.hourly.location.label,
                style: theme.textTheme.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!widget.expanded && widget.onFullscreen != null)
              TextButton.icon(
                onPressed: widget.onFullscreen,
                icon: const Icon(Icons.fullscreen, size: 18),
                label: Text(l.agentChartFullscreen),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        _DailyOverview(
          daily: widget.daily,
          english: widget.english,
          selectedDay: _selectedDay,
          dayScroll: _dayScroll,
          onDaySelected: _selectDay,
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: WindyForecastLayout.gridHeight(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LeftLabels(english: widget.english, theme: theme),
              Expanded(
                child: Scrollbar(
                  thumbVisibility: points.length * _colW > 200,
                  controller: _hourScroll,
                  child: SingleChildScrollView(
                    controller: _hourScroll,
                    scrollDirection: Axis.horizontal,
                    child: _HourlyGridBody(
                      points: points,
                      colWidth: _colW,
                      english: widget.english,
                      selectedHour: _selectedHour,
                      isDayStart: _isDayStart,
                      onHourSelected: _selectHour,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!widget.expanded) ...[
          const SizedBox(height: 6),
          Text(
            l.agentWindyTapHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Alias for static layout constants used outside this file.
typedef WindyForecastLayout = WindyForecastPanel;

class _DailyOverview extends StatelessWidget {
  const _DailyOverview({
    required this.daily,
    required this.english,
    required this.selectedDay,
    required this.dayScroll,
    required this.onDaySelected,
  });

  final DailyForecastSnapshot daily;
  final bool english;
  final int selectedDay;
  final ScrollController dayScroll;
  final ValueChanged<int> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final days = daily.days;
    final width = days.length * WindyForecastLayout.dayCardWidth;

    return Scrollbar(
      thumbVisibility: width > MediaQuery.sizeOf(context).width - 32,
      controller: dayScroll,
      child: SingleChildScrollView(
        controller: dayScroll,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              SizedBox(
                height: WindyForecastLayout.dayStripHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CustomPaint(
                      size: Size(width, WindyForecastLayout.dayStripHeight),
                      painter: _DailyTempAreaPainter(days: days),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < days.length; i++)
                          _DayCard(
                            day: days[i],
                            english: english,
                            selected: i == selectedDay,
                            onTap: () => onDaySelected(i),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              _PrecipBar(days: days),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.day,
    required this.english,
    required this.selected,
    required this.onTap,
  });

  final DailyForecastDay day;
  final bool english;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: WindyForecastLayout.dayCardWidth,
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          border: selected
              ? Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.7), width: 1.5)
              : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              WindyForecastFormat.weekdayShort(day.date, english),
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 11),
            ),
            const SizedBox(height: 2),
            Text(OpenMeteoClient.weatherEmoji(day.weatherCode), style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 2),
            Text(
              '${day.tempMinC.round()}°',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              '${day.tempMaxC.round()}°',
              style: theme.textTheme.labelMedium?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrecipBar extends StatelessWidget {
  const _PrecipBar({required this.days});

  final List<DailyForecastDay> days;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: WindyForecastLayout.precipBarHeight,
      child: Row(
        children: [
          for (var i = 0; i < days.length; i++)
            SizedBox(
              width: WindyForecastLayout.dayCardWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: LayoutBuilder(
                  builder: (context, c) {
                    // 按日序依次增高（第 1 天最矮，最后一天最高）
                    final step = (i + 1) / days.length;
                    final h = WindyForecastLayout.precipBarHeight * step;
                    return Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: c.maxWidth,
                        height: h,
                        decoration: BoxDecoration(
                          color: Colors.cyan.shade400.withValues(alpha: 0.35 + step * 0.4),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LeftLabels extends StatelessWidget {
  const _LeftLabels({required this.english, required this.theme});

  final bool english;
  final ThemeData theme;

  Widget _label(String text, double height, {IconData? icon}) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 2),
          ],
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 9,
                height: 1.1,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return SizedBox(
      width: WindyForecastLayout.leftLabelWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('', WindyForecastLayout.rowDateH),
          _label(l.agentWindyRowHour, WindyForecastLayout.rowHourH, icon: Icons.schedule_outlined),
          _label('', WindyForecastLayout.rowIconH),
          _label(l.agentWindyRowTemp, WindyForecastLayout.rowTempH),
          _label(l.agentWindyRowRain, WindyForecastLayout.rowRainH),
          _label(l.agentWindyRowHumidity, WindyForecastLayout.rowHumidityH),
          _label(l.agentWindyRowWind, WindyForecastLayout.rowWindH),
          _label(l.agentWindyRowGust, WindyForecastLayout.rowGustH),
          _label(l.agentWindyRowDir, WindyForecastLayout.rowDirH, icon: Icons.air),
          _label(l.agentWindyRowCloud, WindyForecastLayout.rowCloudH),
          _label(l.agentWindyRowLowCloud, WindyForecastLayout.rowLowCloudH),
        ],
      ),
    );
  }
}

class _HourlyGridBody extends StatelessWidget {
  const _HourlyGridBody({
    required this.points,
    required this.colWidth,
    required this.english,
    required this.selectedHour,
    required this.isDayStart,
    required this.onHourSelected,
  });

  final List<HourlyForecastPoint> points;
  final double colWidth;
  final bool english;
  final int? selectedHour;
  final bool Function(int index) isDayStart;
  final ValueChanged<int> onHourSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gridW = points.length * colWidth;
    final tempTop = WindyForecastLayout.rowDateH + WindyForecastLayout.rowHourH + WindyForecastLayout.rowIconH;
    final cloudTop = WindyForecastLayout.cloudRowTop();
    final cloudValues = points.map((p) => (p.cloudCoverOkta ?? 0).toDouble()).toList();

    return SizedBox(
      width: gridW,
      height: WindyForecastLayout.gridHeight(),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: 0,
            top: tempTop,
            width: gridW,
            height: WindyForecastLayout.rowTempH,
            child: CustomPaint(
              painter: _HourlyTempBandPainter(
                temps: points.map((p) => p.temperatureC).toList(),
                colWidth: colWidth,
                height: WindyForecastLayout.rowTempH,
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: cloudTop,
            width: gridW,
            height: WindyForecastLayout.rowCloudH,
            child: CustomPaint(
              painter: _HourlyCloudBandPainter(
                values: cloudValues,
                colWidth: colWidth,
                height: WindyForecastLayout.rowCloudH,
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < points.length; i++)
                _HourColumn(
                  point: points[i],
                  index: i,
                  colWidth: colWidth,
                  english: english,
                  selected: selectedHour == i,
                  showDate: isDayStart(i),
                  onTap: () => onHourSelected(i),
                  theme: theme,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HourColumn extends StatelessWidget {
  const _HourColumn({
    required this.point,
    required this.index,
    required this.colWidth,
    required this.english,
    required this.selected,
    required this.showDate,
    required this.onTap,
    required this.theme,
  });

  final HourlyForecastPoint point;
  final int index;
  final double colWidth;
  final bool english;
  final bool selected;
  final bool showDate;
  final VoidCallback onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final selColor = theme.colorScheme.primary.withValues(alpha: 0.85);
    final rain = point.precipitationMm;
    final humidity = point.humidityPct.clamp(0, 100);
    final gustMs = point.windGustMs;
    final humidityColor = _WindyCellColors.humidity(humidity);
    final gustColor = _WindyCellColors.gust(gustMs);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: colWidth,
        decoration: BoxDecoration(
          border: selected ? Border.all(color: selColor, width: 1.5) : null,
        ),
        child: Column(
          children: [
            SizedBox(
              height: WindyForecastLayout.rowDateH,
              child: showDate
                  ? Text(
                      WindyForecastFormat.dayHeader(point.time, english),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : null,
            ),
            SizedBox(
              height: WindyForecastLayout.rowHourH,
              child: Center(
                child: Text(
                  '${point.time.hour}',
                  style: theme.textTheme.labelMedium?.copyWith(fontSize: 12),
                ),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowIconH,
              child: Center(
                child: Text(
                  OpenMeteoClient.weatherEmoji(point.weatherCode),
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowTempH,
              child: Center(
                child: Text(
                  '${point.temperatureC.round()}°',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowRainH,
              child: Center(
                child: Text(
                  rain >= 0.05 ? rain.toStringAsFixed(1) : '–',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: rain >= 0.05 ? Colors.blue.shade700 : theme.colorScheme.outline,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowHumidityH,
              child: Container(
                width: double.infinity,
                color: humidityColor,
                alignment: Alignment.center,
                child: Text(
                  '$humidity%',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: humidity >= 70 ? Colors.white : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowWindH,
              child: Center(
                child: Text(
                  point.windSpeedMs.toStringAsFixed(0),
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                ),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowGustH,
              child: Container(
                width: double.infinity,
                color: gustColor,
                alignment: Alignment.center,
                child: Text(
                  gustMs.toStringAsFixed(0),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: gustMs >= 10 ? Colors.brown.shade900 : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowDirH,
              child: Center(
                child: _WindArrow(degrees: point.windDirectionDeg),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowCloudH,
              child: Center(
                child: Text(
                  point.cloudCoverOkta?.toString() ?? '–',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: point.cloudCoverOkta != null
                        ? Colors.blueGrey.shade700
                        : theme.colorScheme.outline,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: WindyForecastLayout.rowLowCloudH,
              child: Center(
                child: Text(
                  point.cloudCoverLowOkta?.toString() ?? '–',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WindyCellColors {
  static Color humidity(int pct) {
    final t = (pct / 100).clamp(0.0, 1.0);
    return Color.lerp(const Color(0xFFE8F5E9), const Color(0xFF2E7D32), t)!;
  }

  static Color gust(double gustMs) {
    final t = (gustMs / 18).clamp(0.0, 1.0);
    return Color.lerp(const Color(0xFFFFF9C4), const Color(0xFFF9A825), t)!;
  }
}

class _WindArrow extends StatelessWidget {
  const _WindArrow({this.degrees});

  final int? degrees;

  @override
  Widget build(BuildContext context) {
    if (degrees == null) {
      return Icon(Icons.remove, size: 12, color: Theme.of(context).colorScheme.outline);
    }
    // Meteorological direction (from) → arrow points where wind blows.
    final rad = (degrees! + 180) * math.pi / 180;
    return Transform.rotate(
      angle: rad,
      child: Icon(Icons.navigation, size: 14, color: Colors.blue.shade600),
    );
  }
}

class _DailyTempAreaPainter extends CustomPainter {
  _DailyTempAreaPainter({required this.days});

  final List<DailyForecastDay> days;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;

    final maxTemps = days.map((d) => d.tempMaxC).toList();
    final minT = maxTemps.reduce(math.min);
    final maxT = maxTemps.reduce(math.max);
    final span = (maxT - minT).abs().clamp(1.0, 999.0);
    final cardW = WindyForecastLayout.dayCardWidth;
    final baseline = size.height - 8;

    final path = Path()..moveTo(0, baseline);
    for (var i = 0; i < days.length; i++) {
      final x = i * cardW + cardW / 2;
      final norm = (maxTemps[i] - minT) / span;
      final y = baseline - norm * (size.height * 0.55);
      path.lineTo(x, y);
    }
    path.lineTo(size.width, baseline);
    path.close();

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF455A64).withValues(alpha: 0.35),
          const Color(0xFF455A64).withValues(alpha: 0.08),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _DailyTempAreaPainter oldDelegate) => oldDelegate.days != days;
}

class _HourlyTempBandPainter extends CustomPainter {
  _HourlyTempBandPainter({
    required this.temps,
    required this.colWidth,
    required this.height,
  });

  final List<double> temps;
  final double colWidth;
  final double height;

  @override
  void paint(Canvas canvas, Size size) {
    if (temps.isEmpty) return;

    final minT = temps.reduce(math.min);
    final maxT = temps.reduce(math.max);
    final span = (maxT - minT).abs().clamp(1.0, 999.0);

    double yFor(int i) {
      final norm = (temps[i] - minT) / span;
      return height - norm * (height - 4) - 2;
    }

    final path = Path()..moveTo(0, height);
    for (var i = 0; i < temps.length; i++) {
      final x = i * colWidth + colWidth / 2;
      path.lineTo(x, yFor(i));
    }
    path.lineTo(size.width, height);
    path.close();

    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFF48FB1),
          Color(0xFFFCE4EC),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, height));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HourlyTempBandPainter oldDelegate) =>
      oldDelegate.temps != temps || oldDelegate.colWidth != colWidth;
}

class _HourlyCloudBandPainter extends CustomPainter {
  _HourlyCloudBandPainter({
    required this.values,
    required this.colWidth,
    required this.height,
  });

  final List<double> values;
  final double colWidth;
  final double height;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final span = (maxV - minV).abs().clamp(1.0, 100.0);

    double yFor(int i) {
      final norm = (values[i] - minV) / span;
      return height - norm * (height - 4) - 2;
    }

    final path = Path()..moveTo(0, height);
    for (var i = 0; i < values.length; i++) {
      final x = i * colWidth + colWidth / 2;
      path.lineTo(x, yFor(i));
    }
    path.lineTo(size.width, height);
    path.close();

    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF90A4AE),
          Color(0xFFECEFF1),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, height));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HourlyCloudBandPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colWidth != colWidth;
}

class WindyForecastFormat {
  static String weekdayShort(DateTime date, bool english) {
    if (english) {
      const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return names[date.weekday - 1];
    }
    const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return names[date.weekday - 1];
  }

  static String dayHeader(DateTime date, bool english) {
    if (english) {
      return '${weekdayShort(date, english)} ${date.day}';
    }
    return '${weekdayShort(date, english)} ${date.day}';
  }
}
