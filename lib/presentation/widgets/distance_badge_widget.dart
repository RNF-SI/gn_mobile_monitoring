import 'package:flutter/material.dart';

/// Badge de distance d'un élément de liste (aire, site).
///
/// - [distanceInMeters] connue : la distance, en vert quand elle vaut 0
///   (utilisateur à l'intérieur), en bleu sinon ;
/// - sinon, [locating] vrai : « Calcul… » (position GPS ou géométrie en
///   cours de chargement) ;
/// - sinon : « Position inconnue » — l'élément n'a rien qui permette de le
///   situer (#260).
class DistanceBadgeWidget extends StatelessWidget {
  final double? distanceInMeters;
  final bool locating;

  const DistanceBadgeWidget({
    super.key,
    required this.distanceInMeters,
    this.locating = false,
  });

  static String format(double distanceInMeters) => distanceInMeters < 1000
      ? '${distanceInMeters.toStringAsFixed(0)} m'
      : '${(distanceInMeters / 1000).toStringAsFixed(2)} km';

  @override
  Widget build(BuildContext context) {
    final distance = distanceInMeters;
    if (distance != null) {
      final color = distance == 0.0 ? Colors.green : Colors.blue;
      return _frame(
        color: color,
        children: [
          Icon(Icons.location_on, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            format(distance),
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }
    return _frame(
      color: Colors.grey,
      children: [
        if (locating)
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: Colors.grey,
            ),
          )
        else
          const Icon(Icons.location_off, color: Colors.grey, size: 14),
        const SizedBox(width: 6),
        Text(
          locating ? 'Calcul…' : 'Position inconnue',
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _frame({required Color color, required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.only(left: 8.0),
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}
