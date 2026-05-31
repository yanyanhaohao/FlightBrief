class FavoriteAirport {
  const FavoriteAirport({required this.icao, this.label = ''});

  final String icao;
  final String label;

  factory FavoriteAirport.fromJson(Map<String, dynamic> j) => FavoriteAirport(
        icao: (j['icao'] as String).toUpperCase(),
        label: j['label'] as String? ?? '',
      );
}
