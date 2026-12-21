"use client";

import { useEffect, useState } from 'react';
import type { LatLng } from 'leaflet';
import { Circle, CircleMarker, MapContainer, Polygon, Popup, TileLayer, useMapEvents } from 'react-leaflet';

type Mode = 'nearest' | 'radius' | 'polygon';
type Lookup = { path: string; body?: string };

const hints: Record<Mode, string> = {
  nearest: 'Bấm vào bản đồ để tìm 5 trạm gần nhất.',
  radius: 'Bấm vào bản đồ để chọn tâm, rồi tìm trong bán kính.',
  polygon: 'Bấm vào bản đồ để chọn ít nhất 3 đỉnh, rồi tìm trong đa giác.',
};
const api = process.env.NEXT_PUBLIC_LOOKUP_PATH || '/api/bus-stops';

type Stop = {
  id: number;
  geometry: { coordinates: [number, number] };
  properties: { name: string; distance_m: number | null };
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
  const [mode, setMode] = useState<Mode>('nearest');
  const [point, setPoint] = useState<LatLng | null>(null);
  const [vertices, setVertices] = useState<LatLng[]>([]);
  const [radius, setRadius] = useState('500');
  const [lookup, setLookup] = useState<Lookup | null>(null);
  const [stops, setStops] = useState<Stop[]>([]);
  const [tileError, setTileError] = useState(false);
  const [status, setStatus] = useState(hints.nearest);
  const validRadius = Number(radius) > 0 && Number(radius) <= 10000;

  function reset(next = mode) {
    setMode(next);
    setPoint(null);
    setVertices([]);
    clearResult(next);
  }

  function clearResult(next = mode) {
    setLookup(null);
    setStops([]);
    setStatus(hints[next]);
  }

  function start(path: string, body?: string) {
    setStops([]);
    setStatus('Đang tìm trạm…');
    setLookup({ path, body });
  }

  function select(location: LatLng) {
    if (mode === 'polygon') {
      if (vertices.length < 100) {
        setVertices([...vertices, location]);
        clearResult();
      }
      return;
    }
    setPoint(location);
    if (mode === 'nearest') start(`/nearest?lat=${location.lat}&lon=${location.lng}`);
    else clearResult();
  }

  function searchArea() {
    if (mode === 'radius' && point && validRadius) {
      start(`/radius?lat=${point.lat}&lon=${point.lng}&radius_m=${Number(radius)}`);
    }
    if (mode === 'polygon' && vertices.length >= 3) {
      const ring = [...vertices, vertices[0]].map(({ lng, lat }) => [lng, lat]);
      start('/polygon', JSON.stringify({ type: 'Polygon', coordinates: [ring] }));
    }
  }

  useEffect(() => {
    if (!lookup) return;
    const { path, body } = lookup;
    const request = new AbortController();
    async function loadStops() {
      try {
        const response = await fetch(`${api}${path}`, {
          signal: request.signal,
          ...(body && { method: 'POST', headers: { 'Content-Type': 'application/json' }, body }),
        });
        if (response.status === 400 && body) {
          if (!request.signal.aborted) setStatus('Đa giác không hợp lệ. Hãy chọn lại các đỉnh, không để cạnh tự cắt.');
          return;
        }
        if (!response.ok) throw new Error('Lookup failed');
        const data: { features: Stop[] } = await response.json();
        if (request.signal.aborted) return;
        setStops(data.features);
        setStatus(data.features.length ? `Tìm thấy ${data.features.length} trạm` : 'Không có trạm trong dữ liệu mẫu.');
      } catch {
        if (!request.signal.aborted) setStatus('Không tải được trạm. Vui lòng thử lại.');
      }
    }
    void loadStops();
    return () => request.abort();
  }, [lookup]);

  return (
    <main>
      <aside>
        <p className="eyebrow">Mapping on RDS{hostedTiles ? '' : ' · Demo local'}</p>
        <h1>Trạm xe buýt TP.HCM</h1>
        <form className="search-controls" onSubmit={event => { event.preventDefault(); searchArea(); }}>
          <label>Chế độ tra cứu
            <select value={mode} onChange={event => reset(event.target.value as Mode)}>
              <option value="nearest">5 trạm gần nhất</option>
              <option value="radius">Theo bán kính</option>
              <option value="polygon">Theo đa giác</option>
            </select>
          </label>
          {mode === 'radius' && <label>Bán kính (m)
            <input type="number" min="1" max="10000" value={radius} onChange={event => {
              setRadius(event.target.value);
              clearResult();
            }} required />
          </label>}
          {mode !== 'nearest' && <div>
            <button disabled={mode === 'radius' ? !point || !validRadius : vertices.length < 3}>Tìm trạm</button>
            <button type="button" onClick={() => reset()}>Xóa vùng chọn</button>
          </div>}
        </form>
        <p className="status" role="status">{status}</p>
        {tileError && <p className="tile-warning">Không tải được một phần bản đồ nền. Bạn vẫn có thể chọn điểm để tra cứu.</p>}
        {stops.length > 0 && (
          <ol className="results" aria-label="Kết quả tra cứu">
            {stops.map(({ id, properties }) => (
              <li key={id}>
                <span>{properties.name}</span>
                {properties.distance_m !== null && <span className="distance">{meters.format(properties.distance_m)} m</span>}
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
        {mode === 'radius' && point && validRadius && <Circle center={point} radius={Number(radius)} interactive={false} />}
        {mode === 'polygon' && vertices.length >= 3 && <Polygon positions={vertices} interactive={false} />}
        {vertices.map((vertex, index) => <CircleMarker key={index} center={vertex} radius={4} interactive={false} />)}
        {stops.map(({ id, geometry: { coordinates: [lon, lat] }, properties }) => (
          <CircleMarker key={id} center={[lat, lon]} radius={7} pathOptions={{ color: '#145f88', fillOpacity: 0.8 }}>
            <Popup>{properties.name}{properties.distance_m !== null && ` · ${meters.format(properties.distance_m)} m`}</Popup>
          </CircleMarker>
        ))}
      </MapContainer>
    </main>
  );
}
