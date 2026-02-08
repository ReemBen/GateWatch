import 'package:flutter/material.dart';
import 'package:license_plate_checker/services/supabase_service.dart';
import 'package:license_plate_checker/feature_flags.dart';

class PlateSuggestionItem extends StatelessWidget {
  final LicensePlate plate;
  final VoidCallback onRemove;
  final VoidCallback? onTap;

  const PlateSuggestionItem({
    super.key,
    required this.plate,
    required this.onRemove,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: plate.addedByUser ? Color(0xFFE3F2FD) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: plate.addedByUser ? Color(0xFF1976D2) : Colors.grey.shade300,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: onTap != null ? (plate.addedByUser ? Color(0xFF90CAF9) : Colors.blue.shade200) : null,
          highlightColor: onTap != null ? (plate.addedByUser ? Color(0xFFBBDEFB) : Colors.blue.shade100) : null,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            mouseCursor: onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: plate.addedByUser ? Color(0xFFBBDEFB) : Colors.blue.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.directions_car,
                color: plate.addedByUser ? Color(0xFF1976D2) : Color(0xFF1E88E5),
                size: 24,
              ),
            ),
            title: Text(
              plate.plateNumber,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: plate.addedByUser ? Color(0xFF0D47A1) : Colors.black87,
              ),
            ),
            subtitle: FeatureFlags.enableTags && plate.addedByUser
                ? Row(
                    children: [
                      const Icon(
                        Icons.label,
                        size: 16,
                        color: Color(0xFF1976D2),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Added by user',
                        style: TextStyle(
                          color: Color(0xFF0D47A1),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  )
                : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (FeatureFlags.enableTags && plate.addedByUser)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(0xFFBBDEFB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '🏷️',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                const SizedBox(width: 8),
                // Red minus button for removal
                GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.remove,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

