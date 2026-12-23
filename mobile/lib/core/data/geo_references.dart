import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/geo.dart';
import '../network/api_client.dart';
import '../storage/key_value_cache.dart';

/// Reference data: provinces and communes.
///
/// Cached for a day, because Burundi's administrative divisions change about
/// once a decade but a filter sheet should still open instantly on a second
/// launch. Stale-while-revalidate: the cached list is returned immediately and
/// a refresh runs behind it.
final FutureProvider<List<Province>> provincesProvider =
    FutureProvider<List<Province>>((Ref ref) async {
      final KeyValueCache cache = ref.watch(keyValueCacheProvider);
      final List<Object?>? cached = cache.readStale<List<Object?>>(
        CacheKeys.provinces,
      );

      if (cached != null) {
        unawaited(_refresh(cache, CacheKeys.provinces, ref));
        return cached.map(Province.fromJson).toList(growable: false);
      }

      final List<Province> fresh = await ref
          .read(apiClientProvider)
          .geo
          .provinces();
      await _write(cache, CacheKeys.provinces, fresh, _provinceToJson);
      return fresh;
    });

/// Communes of one province. Family-keyed by id so switching province can never
/// reuse the previous province's list.
final FutureProviderFamily<List<Commune>, String> communesProvider =
    FutureProvider.family<List<Commune>, String>((
      Ref ref,
      String provinceId,
    ) async {
      final KeyValueCache cache = ref.watch(keyValueCacheProvider);
      final String key = CacheKeys.communes(provinceId);
      final List<Object?>? cached = cache.readStale<List<Object?>>(key);

      if (cached != null) {
        unawaited(_refreshCommunes(cache, key, provinceId, ref));
        return cached.map(Commune.fromJson).toList(growable: false);
      }

      final List<Commune> fresh = await ref
          .read(apiClientProvider)
          .geo
          .communes(provinceId);
      await _write(cache, key, fresh, _communeToJson);
      return fresh;
    });

Future<void> _refresh(KeyValueCache cache, String key, Ref ref) async {
  try {
    final List<Province> fresh = await ref
        .read(apiClientProvider)
        .geo
        .provinces();
    await _write(cache, key, fresh, _provinceToJson);
  } on Object {
    // A failed background refresh leaves the cached list in place, which is
    // exactly the behaviour we want.
  }
}

Future<void> _refreshCommunes(
  KeyValueCache cache,
  String key,
  String provinceId,
  Ref ref,
) async {
  try {
    final List<Commune> fresh = await ref
        .read(apiClientProvider)
        .geo
        .communes(provinceId);
    await _write(cache, key, fresh, _communeToJson);
  } on Object {
    // Same as above.
  }
}

Future<void> _write<T>(
  KeyValueCache cache,
  String key,
  List<T> items,
  Map<String, Object?> Function(T) toJson,
) => cache.write(key, items.map(toJson).toList());

Map<String, Object?> _provinceToJson(Province province) => <String, Object?>{
  'id': province.id,
  'name': province.name,
  'code': province.code,
  'slug': province.slug,
  'communeCount': province.communeCount,
};

Map<String, Object?> _communeToJson(Commune commune) => <String, Object?>{
  'id': commune.id,
  'name': commune.name,
  'code': commune.code,
  'provinceId': commune.provinceId,
  'zones': commune.zones
      .map(
        (Zone zone) => <String, Object?>{
          'id': zone.id,
          'name': zone.name,
          'code': zone.code,
        },
      )
      .toList(),
};
