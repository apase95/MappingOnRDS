"use client";

import { useEffect, useState } from 'react';
import type { LatLng } from 'leaflet';
import { CircleMarker, MapContainer, Popup, TileLayer, useMapEvents } from 'react-leaflet';

type Stop = {
  id: number;
  geometry: { coordinates: [number, number] };
  properties: { name: string; distance_m: number };
};

const meters = new Intl.NumberFormat('vi-VN', { maximumFractionDigits: 0 });
const hostedTiles = process.env.NEXT_PUBLIC_MAP_TILE_URL;
const osmAttribution = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap contributors</a>';
const cartoAttribution = '&copy; <a href="https://carto.com/attributions">CARTO</a>';

function MapClick({ select }: { select: (point: LatLng) => void }) {
  useMapEvents({ click: ({ latlng }) => select(latlng.wrap()) });
  return null;
}

export default function MapView() {
  const [point, setPoint] = useState<LatLng | null>(null);
  const [stops, setStops] = useState<Stop[]>([]);
  const [tileError, setTileError] = useState(false);
  const [status, setStatus] = useState('Bấm vào bản đồ để tìm 5 trạm gần nhất.');

  function select(location: LatLng) {
    setPoint(location);
    setStops([]);
    setStatus('Đang tìm trạm…');
  }

  useEffect(() => {
    if (!point) return;
    const request = new AbortController();
    const query = new URLSearchParams({ lat: String(point.lat), lon: String(point.lng) });
    async function lookup() {
      try {
        const response = await fetch(`/api/bus-stops/nearest?${query}`, { signal: request.signal });
        if (!response.ok) throw new Error('Lookup failed');
        const data: { features: Stop[] } = await response.json();
        if (request.signal.aborted) return;
        setStops(data.features);
        setStatus(data.features.length ? `Tìm thấy ${data.features.length} trạm` : 'Không có trạm trong dữ liệu mẫu.');
      } catch {
        if (!request.signal.aborted) setStatus('Không tải được trạm. Vui lòng chọn lại một điểm.');
      }
    }
    void lookup();
    return () => request.abort();
  }, [point]);

  return (
    <main>
      <aside>
        <p className="eyebrow">Mapping on RDS{hostedTiles ? '' : ' · Demo local'}</p>
        <h1>Trạm xe buýt TP.HCM</h1>
        <p className="status" role="status">{status}</p>
        {tileError && <p className="tile-warning">Không tải được một phần bản đồ nền. Bạn vẫn có thể chọn điểm để tra cứu.</p>}
        {stops.length > 0 && (
          <ol className="results" aria-label="Các trạm gần nhất">
            {stops.map(({ id, properties }) => (
              <li key={id}>
                <span>{properties.name}</span>
                <span className="distance">{meters.format(properties.distance_m)} m</span>
              </li>
            ))}
          </ol>
        )}
        <p className="coverage">30 trạm mẫu quanh khu trung tâm. Kết quả chỉ xếp hạng trong bộ mẫu, không đại diện toàn TP.HCM.</p>
      </aside>
      <MapContainer center={[10.776, 106.702]} zoom={15} className="map">
        <TileLayer
          attribution={hostedTiles ? osmAttribution : `${osmAttribution} ${cartoAttribution}`}
          url={hostedTiles || '/api/tiles/{z}/{x}/{y}'}
          eventHandlers={{ loading: () => setTileError(false), tileerror: () => setTileError(true) }}
        />
        <MapClick select={select} />
        {point && <CircleMarker center={point} radius={8} pathOptions={{ color: '#843cb9' }} interactive={false} />}
        {stops.map(({ id, geometry: { coordinates: [lon, lat] }, properties }) => (
          <CircleMarker key={id} center={[lat, lon]} radius={7} pathOptions={{ color: '#145f88', fillOpacity: 0.8 }}>
            <Popup>{properties.name} · {meters.format(properties.distance_m)} m</Popup>
          </CircleMarker>
        ))}
      </MapContainer>
    </main>
  );
}
