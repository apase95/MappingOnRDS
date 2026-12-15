import json
import os

import psycopg


def nearest_stops(database_url, lat, lon):
    with psycopg.connect(database_url) as conn:
        rows = conn.execute(
            """
            SELECT osm_id, name, ST_AsGeoJSON(location),
                   location <-> ST_SetSRID(ST_MakePoint(%s, %s), 4326)::geography AS distance_m
            FROM bus_stops
            ORDER BY distance_m
            LIMIT 5
            """,
            (lon, lat),
        ).fetchall()
    return {
        "type": "FeatureCollection",
        "features": [
            {
                "type": "Feature",
                "id": osm_id,
                "geometry": json.loads(geometry),
                "properties": {"name": name, "distance_m": distance},
            }
            for osm_id, name, geometry, distance in rows
        ],
    }


def lambda_handler(event, context):
    query = event.get("queryStringParameters") or {}
    try:
        lat, lon = float(query["lat"]), float(query["lon"])
        if not (-90 <= lat <= 90 and -180 <= lon <= 180):
            raise ValueError
    except (KeyError, TypeError, ValueError):
        return response(400, {"message": "Valid lat and lon are required"})
    try:
        return response(200, nearest_stops(os.environ["DATABASE_URL"], lat, lon))
    except psycopg.Error:
        return response(503, {"message": "Bus stop database unavailable"})


def response(status, payload):
    return {
        "statusCode": status,
        "headers": {"content-type": "application/geo+json" if status == 200 else "application/json"},
        "body": json.dumps(payload),
    }
