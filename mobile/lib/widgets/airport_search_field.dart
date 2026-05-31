import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/airport_resolver.dart';
import 'airport_autocomplete_field.dart';

/// Route waypoint search: typeahead + add button.
class AirportSearchField extends StatelessWidget {
  const AirportSearchField({
    super.key,
    required this.controller,
    required this.onSelected,
    this.enabled = true,
    this.busy = false,
  });

  final TextEditingController controller;
  final ValueChanged<AirportEntry> onSelected;
  final bool enabled;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AirportAutocompleteField(
      controller: controller,
      enabled: enabled,
      busy: busy,
      decoration: InputDecoration(
        hintText: l.airportSearchHint,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onSelected: (entry) {
        controller.clear();
        onSelected(entry);
      },
      trailing: IconButton.filled(
        onPressed: enabled && !busy
            ? () async {
                final outcome = await AirportResolver.search(controller.text, l);
                if (outcome.isResolved && outcome.entry != null) {
                  controller.clear();
                  onSelected(outcome.entry!);
                }
              }
            : null,
        tooltip: l.addRouteWaypoint,
        icon: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.add),
      ),
    );
  }
}
