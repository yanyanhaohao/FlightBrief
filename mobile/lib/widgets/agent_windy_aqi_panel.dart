import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/open_meteo_models.dart';
import '../services/open_meteo_client.dart';
import '../utils/aqi_display.dart';
import 'agent_windy_forecast_panel.dart';

/// Windy-style air quality: daily AQI strip + fixed-label hourly grid.
class WindyAqiForecastPanel extends StatefulWidget {
  const WindyAqiForecastPanel({
    super.key,
    required this.forecast,
    required this.english,
    this.expanded = false,
    this.onFullscreen,
  });

  final AirQualityForecastSnapshot forecast;
  final bool english;
  final bool expanded;
  final VoidCallback? onFullscreen;

  static const leftLabelWidth = 54.0;
  static const dayCardWidth = 58.0;
  static const dayStripHeight = 92.0;

  static const rowDateH = 18.0;
  static const rowHourH = 22.0;
  static const rowAqiH = 38.0;
  static const rowPm25H = 24.0;
  static const rowPm10H = 24.0;
  static const rowO3H = 24.0;

  static double hourColWidth(bool expanded) => expanded ? 44.0 : 38.0;

  static double gridHeight() => rowDateH + rowHourH + rowAqiH + rowPm25H + rowPm10H + rowO3H;

  static double panelHeight(bool expanded) => 44 + dayStripHeight + 6 + gridHeight() + (expanded ? 8 : 28);

  @override
  State<WindyAqiForecastPanel> createState() => _WindyAqiForecastPanelState();
}

class _WindyAqiForecastPanelState extends State<WindyAqiForecastPanel> {
  final _hourScroll = ScrollController();
  final _dayScroll = ScrollController();

  late int _selectedDay;
  int? _selectedHour;
  bool _suppressHourScrollSync = false;

  List<HourlyAirQualityPoint> get _points => widget.forecast.points;

  double get _colW => WindyAqiForecastLayout.hourColWidth(widget.expanded);

  @override
  void initState() {
    super.initState();
    final dayCount = widget.forecast.days.length;
    _selectedDay = dayCount == 0 ? 0 : widget.forecast.focusDayIndex.clamp(0, dayCount - 1);
    final day = dayCount == 0 ? null : widget.forecast.days[_selectedDay];
    if (day != null) {
      final hourIdx = _points.indexWhere(
        (p) => p.time.year == day.date.year && p.time.month == day.date.month && p.time.day == day.date.day,
      );
      _selectedHour = hourIdx >= 0 ? hourIdx : (_points.isEmpty ? null : 0);
    } else {
      _selectedHour = _points.isEmpty ? null : 0;
    }
    _hourScroll.addListener(_onHourScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_selectedHour != null) _scrollToHour(_selectedHour!);
      _scrollDayStripTo(_selectedDay);
    });
  }

  @override
  void dispose() {
    _hourScroll.removeListener(_onHourScroll);
    _hourScroll.dispose();
    _dayScroll.dispose();
    super.dispose();
  }

  void _selectDay(int index) {
    if (index < 0 || index >= widget.forecast.days.length) return;
    setState(() => _selectedDay = index);
    final day = widget.forecast.days[index].date;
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
    final target = (dayIndex * WindyAqiForecastLayout.dayCardWidth - 40)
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

  int? _dayIndexForPoint(HourlyAirQualityPoint p) {
    final idx = widget.forecast.days.indexWhere(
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
        child: Center(child: Text(widget.english ? 'No hourly AQI data' : '暂无逐时空气质量数据')),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.forecast.location.label,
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
        _AqiDailyOverview(
          days: widget.forecast.days,
          english: widget.english,
          selectedDay: _selectedDay,
          dayScroll: _dayScroll,
          onDaySelected: _selectDay,
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: WindyAqiForecastLayout.gridHeight(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AqiLeftLabels(english: widget.english, theme: theme),
              Expanded(
                child: Scrollbar(
                  thumbVisibility: points.length * _colW > 200,
                  controller: _hourScroll,
                  child: SingleChildScrollView(
                    controller: _hourScroll,
                    scrollDirection: Axis.horizontal,
                    child: _AqiHourlyGridBody(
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

typedef WindyAqiForecastLayout = WindyAqiForecastPanel;

class _AqiDailyOverview extends StatelessWidget {
  const _AqiDailyOverview({
    required this.days,
    required this.english,
    required this.selectedDay,
    required this.dayScroll,
    required this.onDaySelected,
  });

  final List<DailyAirQualityDay> days;
  final bool english;
  final int selectedDay;
  final ScrollController dayScroll;
  final ValueChanged<int> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final width = days.length * WindyAqiForecastLayout.dayCardWidth;

    return Scrollbar(
      thumbVisibility: width > MediaQuery.sizeOf(context).width - 32,
      controller: dayScroll,
      child: SingleChildScrollView(
        controller: dayScroll,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: width,
          child: SizedBox(
            height: WindyAqiForecastLayout.dayStripHeight,
            child: Row(
              children: [
                for (var i = 0; i < days.length; i++)
                  _AqiDayCard(
                    day: days[i],
                    english: english,
                    selected: i == selectedDay,
                    onTap: () => onDaySelected(i),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AqiDayCard extends StatelessWidget {
  const _AqiDayCard({
    required this.day,
    required this.english,
    required this.selected,
    required this.onTap,
  });

  final DailyAirQualityDay day;
  final bool english;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final aqi = day.displayAqi;
    final color = aqiColor(aqi);
    final level = aqi != null ? OpenMeteoClient.usAqiLabel(aqi, english: english) : null;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: WindyAqiForecastLayout.dayCardWidth,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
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
            const SizedBox(height: 4),
            if (aqi != null)
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color, width: 1.5),
                ),
                child: Text(
                  '$aqi',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              )
            else
              Text('–', style: theme.textTheme.labelMedium),
            if (level != null) ...[
              const SizedBox(height: 3),
              Text(
                level,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 9,
                  color: color,
                  height: 1.1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AqiLeftLabels extends StatelessWidget {
  const _AqiLeftLabels({required this.english, required this.theme});

  final bool english;
  final ThemeData theme;

  Widget _label(String text, double height) {
    return SizedBox(
      height: height,
      child: Align(
        alignment: Alignment.centerLeft,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return SizedBox(
      width: WindyAqiForecastLayout.leftLabelWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('', WindyAqiForecastLayout.rowDateH),
          _label(l.agentWindyRowHour, WindyAqiForecastLayout.rowHourH),
          _label(l.agentWindyRowAqi, WindyAqiForecastLayout.rowAqiH),
          _label(l.agentWindyRowPm25, WindyAqiForecastLayout.rowPm25H),
          _label(l.agentWindyRowPm10, WindyAqiForecastLayout.rowPm10H),
          _label(l.agentWindyRowO3, WindyAqiForecastLayout.rowO3H),
        ],
      ),
    );
  }
}

class _AqiHourlyGridBody extends StatelessWidget {
  const _AqiHourlyGridBody({
    required this.points,
    required this.colWidth,
    required this.english,
    required this.selectedHour,
    required this.isDayStart,
    required this.onHourSelected,
  });

  final List<HourlyAirQualityPoint> points;
  final double colWidth;
  final bool english;
  final int? selectedHour;
  final bool Function(int index) isDayStart;
  final ValueChanged<int> onHourSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gridW = points.length * colWidth;
    final aqiTop = WindyAqiForecastLayout.rowDateH + WindyAqiForecastLayout.rowHourH;
    final aqiValues = points.map((p) => (p.usAqi ?? 0).toDouble()).toList();

    return SizedBox(
      width: gridW,
      height: WindyAqiForecastLayout.gridHeight(),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: 0,
            top: aqiTop,
            width: gridW,
            height: WindyAqiForecastLayout.rowAqiH,
            child: CustomPaint(
              painter: _HourlyAqiBandPainter(
                values: aqiValues,
                colWidth: colWidth,
                height: WindyAqiForecastLayout.rowAqiH,
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < points.length; i++)
                _AqiHourColumn(
                  point: points[i],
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

class _AqiHourColumn extends StatelessWidget {
  const _AqiHourColumn({
    required this.point,
    required this.colWidth,
    required this.english,
    required this.selected,
    required this.showDate,
    required this.onTap,
    required this.theme,
  });

  final HourlyAirQualityPoint point;
  final double colWidth;
  final bool english;
  final bool selected;
  final bool showDate;
  final VoidCallback onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final selColor = theme.colorScheme.primary.withValues(alpha: 0.85);
    final aqi = point.usAqi;
    final aqiColorVal = aqiColor(aqi);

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
              height: WindyAqiForecastLayout.rowDateH,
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
              height: WindyAqiForecastLayout.rowHourH,
              child: Center(
                child: Text(
                  '${point.time.hour}',
                  style: theme.textTheme.labelMedium?.copyWith(fontSize: 12),
                ),
              ),
            ),
            SizedBox(
              height: WindyAqiForecastLayout.rowAqiH,
              child: Center(
                child: Text(
                  aqi?.toString() ?? '–',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: aqi != null ? aqiColorVal : theme.colorScheme.outline,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: WindyAqiForecastLayout.rowPm25H,
              child: Center(
                child: Text(
                  point.pm25 != null ? point.pm25!.toStringAsFixed(1) : '–',
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                ),
              ),
            ),
            SizedBox(
              height: WindyAqiForecastLayout.rowPm10H,
              child: Center(
                child: Text(
                  point.pm10 != null ? point.pm10!.toStringAsFixed(1) : '–',
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                ),
              ),
            ),
            SizedBox(
              height: WindyAqiForecastLayout.rowO3H,
              child: Center(
                child: Text(
                  point.ozone != null ? point.ozone!.toStringAsFixed(1) : '–',
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HourlyAqiBandPainter extends CustomPainter {
  _HourlyAqiBandPainter({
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
    final span = (maxV - minV).abs().clamp(1.0, 999.0);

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
          Color(0xFFF48FB1),
          Color(0xFFFCE4EC),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, height));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HourlyAqiBandPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colWidth != colWidth;
}
