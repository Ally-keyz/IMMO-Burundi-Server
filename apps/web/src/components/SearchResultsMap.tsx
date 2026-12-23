import { useEffect, useRef, useState } from 'react';
import mapboxgl from 'mapbox-gl';
import 'mapbox-gl/dist/mapbox-gl.css';
import { ArrowRight, Search } from 'lucide-react';
import type { PropertySummaryDTO } from '@immo/shared-types';
import { useLanguage } from '../contexts/LanguageContext';
import { DEFAULT_MAP_CENTER, MAPBOX_STYLES, MAPBOX_TOKEN, geocodePlace } from '../lib/maps';

interface SearchResultsMapProps {
  properties: PropertySummaryDTO[];
  query: string;
  onSearch: (location: string) => void;
  className?: string;
}

if (MAPBOX_TOKEN) {
  mapboxgl.accessToken = MAPBOX_TOKEN;
}

function escapeHtml(value: string): string {
  return value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

/**
 * Mapbox search-results map. Shows a pin for every result on the current page
 * and flies to the geocoded place whenever the user searches for a location.
 */
export default function SearchResultsMap({ properties, query, onSearch, className = '' }: SearchResultsMapProps): JSX.Element {
  const { t } = useLanguage();
  const containerRef = useRef<HTMLDivElement>(null);
  const mapRef = useRef<mapboxgl.Map | null>(null);
  const resultMarkersRef = useRef<mapboxgl.Marker[]>([]);
  const searchMarkerRef = useRef<mapboxgl.Marker | null>(null);
  const [draft, setDraft] = useState(query);
  const [locating, setLocating] = useState(false);

  useEffect(() => {
    setDraft(query);
  }, [query]);

  /* Create the map once. */
  useEffect(() => {
    if (!MAPBOX_TOKEN || !containerRef.current) return;
    const dark = document.documentElement.classList.contains('dark');
    const map = new mapboxgl.Map({
      container: containerRef.current,
      style: dark ? MAPBOX_STYLES.dark : MAPBOX_STYLES.streets,
      center: DEFAULT_MAP_CENTER,
      zoom: 10,
      attributionControl: true,
    });
    mapRef.current = map;
    map.addControl(new mapboxgl.NavigationControl({ showCompass: true }), 'top-right');

    const observer = new MutationObserver(() => {
      map.setStyle(document.documentElement.classList.contains('dark') ? MAPBOX_STYLES.dark : MAPBOX_STYLES.streets);
    });
    observer.observe(document.documentElement, { attributes: true, attributeFilter: ['class'] });

    const resize = new ResizeObserver(() => map.resize());
    resize.observe(containerRef.current);

    return () => {
      resize.disconnect();
      observer.disconnect();
      resultMarkersRef.current.forEach((m) => m.remove());
      resultMarkersRef.current = [];
      searchMarkerRef.current?.remove();
      searchMarkerRef.current = null;
      map.remove();
      mapRef.current = null;
    };
  }, []);

  /* Render markers for the current result page. */
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    resultMarkersRef.current.forEach((m) => m.remove());
    resultMarkersRef.current = [];

    const coords: Array<[number, number]> = [];
    properties.forEach((p) => {
      const lat = p.location?.latitude;
      const lng = p.location?.longitude;
      if (typeof lat !== 'number' || typeof lng !== 'number' || !Number.isFinite(lat) || !Number.isFinite(lng)) return;
      coords.push([lng, lat]);
      const popup = new mapboxgl.Popup({ offset: 24, closeButton: false }).setHTML(
        `<a href="/property/${escapeHtml(p._id)}" style="display:block;max-width:210px;text-decoration:none;color:#111">` +
          `<div style="font-weight:700;font-size:12px;line-height:1.35;margin-bottom:2px">${escapeHtml(p.title)}</div>` +
          `<div style="font-size:11px;color:#0057ff;font-weight:600">${Number(p.price.amount).toLocaleString()} ${escapeHtml(p.price.currency)}</div>` +
          `</a>`,
      );
      const marker = new mapboxgl.Marker({ color: '#0057ff' }).setLngLat([lng, lat]).setPopup(popup).addTo(map);
      resultMarkersRef.current.push(marker);
    });

    if (!query && coords.length > 0) {
      if (coords.length === 1) {
        map.easeTo({ center: coords[0], zoom: 13, duration: 500 });
      } else {
        const bounds = coords.reduce(
          (b, c) => b.extend(c),
          new mapboxgl.LngLatBounds(coords[0], coords[0]),
        );
        map.fitBounds(bounds, { padding: 56, maxZoom: 13, duration: 500 });
      }
    }
  }, [properties, query]);

  /* Geocode the searched location and move the map there. */
  useEffect(() => {
    const map = mapRef.current;
    const q = query.trim();
    if (!map || !q) {
      searchMarkerRef.current?.remove();
      searchMarkerRef.current = null;
      return;
    }
    const controller = new AbortController();
    setLocating(true);
    geocodePlace(q, controller.signal)
      .then((place) => {
        if (controller.signal.aborted || !place) return;
        searchMarkerRef.current?.remove();
        searchMarkerRef.current = new mapboxgl.Marker({ color: '#f97316' })
          .setLngLat(place.center)
          .setPopup(
            new mapboxgl.Popup({ offset: 24, closeButton: false }).setHTML(
              `<div style="font-weight:600;font-size:12px;max-width:210px">${escapeHtml(place.placeName)}</div>`,
            ),
          )
          .addTo(map);
        if (place.bbox) {
          map.fitBounds(
            [
              [place.bbox[0], place.bbox[1]],
              [place.bbox[2], place.bbox[3]],
            ],
            { padding: 60, maxZoom: 14, duration: 900 },
          );
        } else {
          map.flyTo({ center: place.center, zoom: 13, duration: 900 });
        }
      })
      .finally(() => {
        if (!controller.signal.aborted) setLocating(false);
      });
    return () => controller.abort();
  }, [query]);

  const submit = (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    onSearch(draft.trim());
  };

  return (
    <div className={`relative overflow-hidden rounded-2xl border border-gray-200 bg-gray-100 ${className}`}>
      {/* Rectangular location search input over the map */}
      <form
        onSubmit={submit}
        className="absolute inset-x-3 top-3 z-10 flex items-center gap-2 rounded-lg border border-gray-200 bg-surface p-1.5 shadow-pop"
      >
        <Search className="ml-2 h-4 w-4 shrink-0 text-gray-400" aria-hidden="true" />
        <input
          type="text"
          value={draft}
          onChange={(e) => setDraft(e.target.value)}
          placeholder={t('search.mapSearchPlaceholder')}
          aria-label={t('search.mapSearchPlaceholder')}
          className="h-9 min-w-0 flex-1 rounded-md bg-transparent px-1 text-sm text-gray-900 outline-none placeholder:text-placeholder"
        />
        <button
          type="submit"
          disabled={locating}
          aria-label={t('common.search')}
          className="flex h-9 w-9 shrink-0 items-center justify-center rounded-md bg-accent text-ink transition-colors hover:bg-accent-strong disabled:opacity-60"
        >
          <ArrowRight className="h-4 w-4" aria-hidden="true" />
        </button>
      </form>

      {!MAPBOX_TOKEN ? (
        <div className="flex h-full min-h-[360px] w-full flex-col items-center justify-center gap-1 px-6 pt-14 text-center text-sm text-gray-500">
          <span className="font-semibold text-gray-700">Mapbox map</span>
          <span>
            Set <code className="rounded bg-gray-200 px-1 py-0.5 text-xs">VITE_MAPBOX_TOKEN</code> to display the map.
          </span>
        </div>
      ) : (
        <div ref={containerRef} className="h-full min-h-[360px] w-full" />
      )}
    </div>
  );
}
