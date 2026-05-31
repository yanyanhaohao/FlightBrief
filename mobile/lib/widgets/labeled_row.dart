import '../l10n/app_strings.dart';
import 'package:flutter/material.dart';

class LabeledRow extends StatelessWidget {
  const LabeledRow({
    super.key,
    required this.label,
    required this.value,
    this.onHelp,
  });

  final String label;
  final String value;
  final VoidCallback? onHelp;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 88, child: Text(label, style: const TextStyle(color: Colors.black54))),
          Expanded(child: Text(value)),
          if (onHelp != null)
            IconButton(
              onPressed: onHelp,
              icon: Icon(Icons.help_outline, size: 18, color: Colors.grey.shade400),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              tooltip: L10n.of(context).flightCategoryHelp,
            ),
        ],
      ),
    );
  }
}
