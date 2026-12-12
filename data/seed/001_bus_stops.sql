INSERT INTO bus_stops (osm_id, name, location)
SELECT (feature #>> '{properties,osm_id}')::bigint,
       feature #>> '{properties,name}',
       ST_GeomFromGeoJSON(feature->'geometry')::geography
FROM jsonb_array_elements(pg_read_file('/seed/bus-stops.geojson')::jsonb->'features') AS feature
ON CONFLICT (osm_id) DO UPDATE SET name = EXCLUDED.name, location = EXCLUDED.location;

ANALYZE bus_stops;
