CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE IF NOT EXISTS bus_stops (
    osm_id bigint PRIMARY KEY,
    name text NOT NULL,
    location geography(Point, 4326) NOT NULL
);

CREATE INDEX IF NOT EXISTS bus_stops_location_gist ON bus_stops USING gist (location);
