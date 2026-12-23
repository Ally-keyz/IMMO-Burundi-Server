import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../utils/mapbox.dart';

/// Rounded Mapbox map surface used on the property detail screen.
class PropertyLocationMap extends StatelessWidget {
  const PropertyLocationMap({
    required this.latitude,
    required this.longitude,
    required this.exact,
    super.key,
  });

  final double latitude;
  final double longitude;
  final bool exact;

  @override
  Widget build(BuildContext context) {
    final LatLng point = LatLng(latitude, longitude);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: AppRadii.brMd,
      child: SizedBox(
        height: 200,
        width: double.infinity,
        child: Stack(
          children: <Widget>[
            FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: exact ? 15 : 13,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: <Widget>[
                TileLayer(
                  urlTemplate: MapboxConfig.tileUrl(dark: dark),
                  userAgentPackageName: 'bi.immoburundi.immoburundi',
                  maxZoom: 19,
                ),
                if (!exact)
                  CircleLayer(
                    circles: <CircleMarker>[
                      CircleMarker(
                        point: point,
                        radius: 55,
                        color: AppColors.accent.withValues(alpha: 0.18),
                        borderColor: AppColors.accent,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: <Marker>[
                    Marker(
                      point: point,
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 40,
                        color: exact ? AppColors.brand : AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 6,
              bottom: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    '© Mapbox © OpenStreetMap',
                    style: TextStyle(fontSize: 9, color: Colors.black87),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
