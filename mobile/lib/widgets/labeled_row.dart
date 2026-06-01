import '../l10n/app_strings.dart';
import 'package:flutter/material.dart';

class LabeledRow extends StatelessWidget {
  const LabeledRow({
    super.key,
    required this.label,
    required this.value,
    this.onHelp,
    this.helpTooltip,
  });

  final String label;
  final String value;
  final VoidCallback? onHelp;
  final String? helpTooltip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 88, child: Text(label, style: const TextStyle(color: Colors.black54))),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(value)),
                if (onHelp != null) ...[
                  const SizedBox(width: 2),
                  Tooltip(
                    message: helpTooltip ?? L10n.of(context).termHelp,
                    child: InkWell(
                      onTap: onHelp,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 2, top: 1),
                        child: Icon(Icons.help_outline, size: 18, color: Colors.grey.shade400),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
