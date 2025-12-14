import 'package:flutter/material.dart';

class ResultStatusCard extends StatelessWidget {
  final String personName;

  const ResultStatusCard({
    Key? key,
    required this.personName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isUnknown = personName == 'Unknown';
    final Color accent = isUnknown ? Colors.red : Colors.green;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white,
        border: Border.all(
          color: accent,
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isUnknown ? Icons.error_outline : Icons.verified_rounded,
              size: 32,
              color: accent,
            ),
            const SizedBox(height: 8),
            Text(
              personName,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              isUnknown
                  ? "Doesn't exist in the database"
                  : "Match found in the database",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
