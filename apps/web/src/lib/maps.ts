/**
 * Mapbox configuration + helpers shared by every map on the site.
 *
 * The access token is a public (`pk.*`) token inlined at build time through
 * `VITE_MAPBOX_TOKEN`. When it is missing the map components render a small
 * placeholder instead of crashing, so the rest of the site keeps working.
 */

export const MAPBOX_TOKEN = (import.meta.env.VITE_MAPBOX_TOKEN ?? '').trim();

export const MAPBOX_STYLES = {
  streets: 'mapbox://styles/mapbox/streets-v12',
  dark: 'mapbox://styles/mapbox/dark-v11',
  satellite: 'mapbox://styles/mapbox/satellite-streets-v12',
} as const;

/** Default view: Bujumbura, Burundi. */
export const DEFAULT_MAP_CENTER: [number, number] = [29.3644, -3.3822];

export interface GeocodePlace {
  /** [lng, lat] — Mapbox order. */
  center: [number, number];
  /** [west, south, east, north] when available. */
  bbox?: [number, number, number, number];
  placeName: string;
}

/**
 * Forward-geocode a free-form location query with the Mapbox Geocoding API.
 * Biased to Burundi so "Gitenga" / "Bujumbura" resolve to the right place
 * instead of a same-named town abroad.
 */
export async function geocodePlace(query: string, signal?: AbortSignal): Promise<GeocodePlace | null> {
  const q = query.trim();
  if (!q || !MAPBOX_TOKEN) return null;
  const url =
    `https://api.mapbox.com/geocoding/v5/mapbox.places/${encodeURIComponent(q)}.json` +
    `?access_token=${encodeURIComponent(MAPBOX_TOKEN)}` +
    '&country=bi&language=fr&limit=1';
  try {
    const res = await fetch(url, { signal });
    if (!res.ok) return null;
    const json: any = await res.json();
    const feature = json?.features?.[0];
    if (!feature || !Array.isArray(feature.center) || feature.center.length < 2) return null;
    const center: [number, number] = [Number(feature.center[0]), Number(feature.center[1])];
    const bbox =
      Array.isArray(feature.bbox) && feature.bbox.length === 4
        ? (feature.bbox.map(Number) as [number, number, number, number])
        : undefined;
    return { center, bbox, placeName: String(feature.place_name ?? feature.text ?? q) };
  } catch {
    return null;
  }
}
