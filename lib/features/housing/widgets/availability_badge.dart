import 'package:flutter/material.dart';

class AvailabilityBadge extends StatelessWidget {
  const AvailabilityBadge({
    super.key,
    required this.status,
    required this.label,
  });

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, dotColor) = switch (status) {
      'penuh' => (
        const Color(0xFFFEE4E2),
        const Color(0xFFB42318),
        const Color(0xFFD92D20),
      ),
      'tersisa_1' => (
        const Color(0xFFFEF0C7),
        const Color(0xFF93370D),
        const Color(0xFFF79009),
      ),
      _ => (
        const Color(0xFFE8F7ED),
        const Color(0xFF087443),
        const Color(0xFF12B76A),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
