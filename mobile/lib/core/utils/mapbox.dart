import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../../app/config/app_config.dart';

/// Mapbox configuration shared by the property map and the search map.
abstract final class MapboxConfig {
  static String get token => AppConfig.mapboxToken;

  /// Default view: Bujumbura, Burundi.
  static const LatLng defaultCenter = LatLng(-3.3822, 29.3644);

  /// Mapbox raster tile URL for a style (`streets-v12`, `dark-v11`, ...).
  static String tileUrl({bool dark = false}) {
    final String style = dark ? 'dark-v11' : 'streets-v12';
    return 'https://api.mapbox.com/styles/v1/mapbox/$style/tiles/256/{z}/{x}/{y}'
        '?access_token=$token';
  }
}

class GeocodePlace {
  const GeocodePlace({required this.center, required this.placeName});

  final LatLng center;
  final String placeName;
}

/// Forward-geocode a location query with Mapbox Geocoding, biased to Burundi.
Future<GeocodePlace?> geocodePlace(String query) async {
  final String q = query.trim();
  if (q.isEmpty || MapboxConfig.token.isEmpty) return null;
  try {
    final Response<dynamic> res = await Dio().get<dynamic>(
      'https://api.mapbox.com/geocoding/v5/mapbox.places/${Uri.encodeComponent(q)}.json',
      queryParameters: <String, dynamic>{
        'access_token': MapboxConfig.token,
        'country': 'bi',
        'language': 'fr',
        'limit': 1,
      },
    );
    final dynamic features = res.data is Map ? res.data['features'] : null;
    if (features is! List || features.isEmpty) return null;
    final dynamic feature = features.first;
    final dynamic center = feature is Map ? feature['center'] : null;
    if (center is! List || center.length < 2) return null;
    final double? lng = double.tryParse('${center[0]}');
    final double? lat = double.tryParse('${center[1]}');
    if (lng == null || lat == null) return null;
    return GeocodePlace(
      center: LatLng(lat, lng),
      placeName: '${feature is Map ? (feature['place_name'] ?? q) : q}',
    );
  } on Object {
    return null;
  }
}
