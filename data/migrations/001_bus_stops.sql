CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE bus_stops (
    osm_id bigint PRIMARY KEY,
    name text NOT NULL,
    location geography(Point, 4326) NOT NULL
);

INSERT INTO bus_stops (osm_id, name, location)
SELECT (feature #>> '{properties,osm_id}')::bigint,
       feature #>> '{properties,name}',
       ST_GeomFromGeoJSON(feature->'geometry')::geography
FROM jsonb_array_elements(pg_read_file('/seed/bus-stops.geojson')::jsonb->'features') AS feature;

CREATE INDEX bus_stops_location_gist ON bus_stops USING gist (location);
ANALYZE bus_stops;
