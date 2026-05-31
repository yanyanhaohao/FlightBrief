/// Progress callback for long-running AWC route fetches.
/// [fraction] is 0.0–1.0 for this fetch; [message] is user-facing status text.
typedef RouteFetchProgress = void Function(double fraction, String message);
