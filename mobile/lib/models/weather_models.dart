class DecodedMetar {
  DecodedMetar({
    required this.icao,
    required this.obsTime,
    required this.wind,
    required this.visibility,
    required this.weather,
    required this.clouds,
    required this.temperature,
    required this.dewpoint,
    required this.altimeter,
    required this.flightRules,
    required this.raw,
  });

  final String icao;
  final String obsTime;
  final String wind;
  final String visibility;
  final String weather;
  final String clouds;
  final String temperature;
  final String dewpoint;
  final String altimeter;
  final String flightRules;
  final String raw;
}

class DecodedTaf {
  DecodedTaf({
    required this.icao,
    required this.issueTime,
    required this.validFrom,
    required this.validTo,
    required this.wind,
    required this.visibility,
    required this.weather,
    required this.clouds,
    required this.raw,
    this.changeGroups = const [],
  });

  final String icao;
  final String issueTime;
  final String validFrom;
  final String validTo;
  final String wind;
  final String visibility;
  final String weather;
  final String clouds;
  final String raw;
  final List<String> changeGroups;
}

class WeatherBundle {
  WeatherBundle({this.metar, this.taf});

  final DecodedMetar? metar;
  final DecodedTaf? taf;
}
