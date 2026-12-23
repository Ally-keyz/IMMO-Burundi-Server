import { useEffect, useRef, useState } from 'react';
import mapboxgl from 'mapbox-gl';
import 'mapbox-gl/dist/mapbox-gl.css';
import { MAPBOX_STYLES, MAPBOX_TOKEN } from '../lib/maps';

type Precision = 'EXACT' | 'APPROXIMATE' | 'HIDDEN';

interface PropertyMapProps {
  latitude: number;
  longitude: number;
  precision: Precision;
  title?: string;
  className?: string;
}

if (MAPBOX_TOKEN) {
  mapboxgl.accessToken = MAPBOX_TOKEN;
}

/** Build a small GeoJSON polygon approximating a circle around the point. */
function circlePolygon(lng: number, lat: number, radiusMeters: number): GeoJSON.Feature<GeoJSON.Polygon> {
  const points = 64;
  const earthRadius = 6371000;
  const latRad = (lat * Math.PI) / 180;
  const lngRad = (lng * Math.PI) / 180;
  const d = radiusMeters / earthRadius;
  const coords: Array<[number, number]> = [];
  for (let i = 0; i <= points; i += 1) {
    const bearing = (i / points) * 2 * Math.PI;
    const lat2 = Math.asin(
      Math.sin(latRad) * Math.cos(d) + Math.cos(latRad) * Math.sin(d) * Math.cos(bearing),
    );
    const lng2 =
      lngRad +
      Math.atan2(
        Math.sin(bearing) * Math.sin(d) * Math.cos(latRad),
        Math.cos(d) - Math.sin(latRad) * Math.sin(lat2),
      );
    coords.push([(lng2 * 180) / Math.PI, (lat2 * 180) / Math.PI]);
  }
  return {
    type: 'Feature',
    properties: {},
    geometry: { type: 'Polygon', coordinates: [coords] },
  };
}

export default function PropertyMap({ latitude, longitude, precision, title, className }: PropertyMapProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const mapRef = useRef<mapboxgl.Map | null>(null);
  const markerRef = useRef<mapboxgl.Marker | null>(null);
  const satelliteRef = useRef(false);
  const [satellite, setSatellite] = useState(false);

  useEffect(() => {
    if (!MAPBOX_TOKEN || !containerRef.current) return;

    const dark = document.documentElement.classList.contains('dark');
    const map = new mapboxgl.Map({
      container: containerRef.current,
      style: dark ? MAPBOX_STYLES.dark : MAPBOX_STYLES.streets,
      center: [longitude, latitude],
      zoom: precision === 'EXACT' ? 15 : 13,
      scrollZoom: false,
      attributionControl: true,
    });
    mapRef.current = map;
    map.addControl(new mapboxgl.NavigationControl({ showCompass: false }), 'bottom-right');

    const addApproxCircle = () => {
      if (precision === 'EXACT' || precision === 'HIDDEN') return;
      if (!map.isStyleLoaded() || map.getSource('property-approx-radius')) return;
      map.addSource('property-approx-radius', {
        type: 'geojson',
        data: circlePolygon(longitude, latitude, 1200),
      });
      map.addLayer({
        id: 'property-approx-fill',
        type: 'fill',
        source: 'property-approx-radius',
        paint: { 'fill-color': '#14b8a6', 'fill-opacity': 0.18 },
      });
      map.addLayer({
        id: 'property-approx-line',
        type: 'line',
        source: 'property-approx-radius',
        paint: { 'line-color': '#0f766e', 'line-width': 2, 'line-opacity': 0.7 },
      });
    };

    map.on('load', addApproxCircle);
    map.on('style.load', addApproxCircle);

    const popup = title
      ? new mapboxgl.Popup({ offset: 32, closeButton: false }).setHTML(
          `<div style="font-weight:600;font-size:12px;max-width:200px">${title.replace(/</g, '&lt;')}</div>`,
        )
      : undefined;

    const marker = new mapboxgl.Marker({
      color: precision === 'EXACT' ? '#0057ff' : '#0f766e',
    })
      .setLngLat([longitude, latitude])
      .addTo(map);
    if (popup) {
      marker.setPopup(popup);
      if (precision === 'EXACT') marker.togglePopup();
    }
    markerRef.current = marker;

    const observer = new MutationObserver(() => {
      if (satelliteRef.current) return;
      const isDark = document.documentElement.classList.contains('dark');
      map.setStyle(isDark ? MAPBOX_STYLES.dark : MAPBOX_STYLES.streets);
    });
    observer.observe(document.documentElement, { attributes: true, attributeFilter: ['class'] });

    const resize = new ResizeObserver(() => map.resize());
    resize.observe(containerRef.current);

    return () => {
      resize.disconnect();
      observer.disconnect();
      markerRef.current?.remove();
      markerRef.current = null;
      map.remove();
      mapRef.current = null;
    };
  }, [latitude, longitude, precision, title]);

  const toggleSatellite = () => {
    const map = mapRef.current;
    if (!map) return;
    const next = !satelliteRef.current;
    satelliteRef.current = next;
    setSatellite(next);
    map.setStyle(next ? MAPBOX_STYLES.satellite : document.documentElement.classList.contains('dark') ? MAPBOX_STYLES.dark : MAPBOX_STYLES.streets);
  };

  return (
    <div className={`relative overflow-hidden ${className ?? ''}`}>
      {!MAPBOX_TOKEN ? (
        <div className="flex h-full min-h-[220px] w-full flex-col items-center justify-center gap-1 bg-gray-100 px-6 text-center text-sm text-gray-500">
          <span className="font-semibold text-gray-700">Mapbox map</span>
          <span>Set <code className="rounded bg-gray-200 px-1 py-0.5 text-xs">VITE_MAPBOX_TOKEN</code> to display the map.</span>
        </div>
      ) : (
        <div ref={containerRef} className="h-full w-full" />
      )}
      <div className="absolute right-2 top-2 z-[500] flex flex-col gap-1.5">
        <a
          href={`https://www.mapbox.com/directions/?map=streets-v12&route=${longitude},${latitude}`}
          target="_blank"
          rel="noopener noreferrer"
          className="flex h-8 w-8 items-center justify-center rounded-md bg-white text-gray-700 shadow ring-1 ring-black/5 transition hover:bg-gray-100 dark:bg-neutral-800 dark:text-gray-200 dark:ring-white/10"
          title="Directions"
        >
          <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
            <polygon points="3 11 22 2 13 21 11 13 3 11" />
          </svg>
        </a>
        {MAPBOX_TOKEN ? (
          <button
            type="button"
            onClick={toggleSatellite}
            className="flex h-8 items-center gap-1.5 rounded-md bg-white px-2 text-[11px] font-semibold text-gray-700 shadow ring-1 ring-black/5 transition hover:bg-gray-100 dark:bg-neutral-800 dark:text-gray-200 dark:ring-white/10"
          >
            <span className="inline-block h-3 w-3 rounded-full align-middle" style={{ background: 'conic-gradient(from 0deg,#22c55e,#3b82f6,#f59e0b,#22c55e)' }} />
            {satellite ? 'Map' : 'Satellite'}
          </button>
        ) : null}
      </div>
    </div>
  );
}
