import json
import os
from base64 import b64decode

from backend.db_secret import database_url, SecretUnavailable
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
    return feature_collection(rows)


def radius_stops(database_url, lat, lon, radius):
    with psycopg.connect(database_url) as conn:
        rows = conn.execute(
            """
            SELECT osm_id, name, ST_AsGeoJSON(location), distance_m
            FROM (
                SELECT osm_id, name, location, ST_Distance(location, center) AS distance_m
                FROM bus_stops
                CROSS JOIN (SELECT ST_SetSRID(ST_MakePoint(%s, %s), 4326)::geography AS center) AS origin
                WHERE ST_DWithin(location, center, %s)
            ) AS candidates
            WHERE distance_m <= %s
            ORDER BY distance_m, osm_id
            """,
            (lon, lat, radius + 0.000001, radius),
        ).fetchall()
    return feature_collection(rows)


def polygon_stops(database_url, polygon):
    if not isinstance(polygon, dict) or polygon.get("type") != "Polygon":
        raise ValueError("A GeoJSON Polygon is required")
    rings = polygon.get("coordinates")
    if not isinstance(rings, list) or len(rings) != 1:
        raise ValueError("One exterior ring is required")
    ring = rings[0]
    if not isinstance(ring, list) or not 4 <= len(ring) <= 101:
        raise ValueError("Use 3 to 100 vertices and close the ring")
    for point in ring:
        if (not isinstance(point, list) or len(point) != 2
                or any(type(value) not in (int, float) for value in point)
                or not (-180 <= point[0] <= 180 and -90 <= point[1] <= 90)):
            raise ValueError("Use valid longitude and latitude pairs")
    if ring[0] != ring[-1]:
        raise ValueError("Close the polygon ring")

    polygon_json = json.dumps({"type": "Polygon", "coordinates": [ring]})
    with psycopg.connect(database_url) as conn:
        if not conn.execute("SELECT ST_IsValid(ST_GeomFromGeoJSON(%s))", (polygon_json,)).fetchone()[0]:
            raise ValueError("Polygon must be a simple, non-degenerate ring")
        rows = conn.execute(
            """
            SELECT osm_id, name, ST_AsGeoJSON(location), NULL
            FROM bus_stops
            WHERE ST_Covers(ST_GeomFromGeoJSON(%s), location::geometry)
            ORDER BY osm_id
            """,
            (polygon_json,),
        ).fetchall()
    return feature_collection(rows)


def feature_collection(rows):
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
    if event == {"operation": "verify-db-readonly"}:
        from backend.probe import verify
        return verify("mapping_lookup")
    query = event.get("queryStringParameters") or {}
    route = event.get("routeKey")
    try:
        if route == "POST /bus-stops/polygon":
            body = event.get("body") or ""
            if len(body) > 16_384:
                return response(400, {"message": "Polygon body is too large"})
            if event.get("isBase64Encoded"):
                body = b64decode(body, validate=True)
            return response(200, polygon_stops(database_url("mapping_lookup"), json.loads(body)))
        try:
            lat, lon = float(query["lat"]), float(query["lon"])
            if not (-90 <= lat <= 90 and -180 <= lon <= 180):
                raise ValueError
        except (KeyError, TypeError, ValueError):
            return response(400, {"message": "Valid lat and lon are required"})
        if route == "GET /bus-stops/radius":
            try:
                radius = float(query["radius_m"])
                if not (0 < radius <= 10_000):
                    raise ValueError
            except (KeyError, TypeError, ValueError):
                return response(400, {"message": "radius_m must be between 0 (exclusive) and 10000"})
            return response(200, radius_stops(database_url("mapping_lookup"), lat, lon, radius))
        return response(200, nearest_stops(database_url("mapping_lookup"), lat, lon))
    except (ValueError, TypeError) as exc:
        return response(400, {"message": str(exc)})
    except (psycopg.Error, SecretUnavailable):
        return response(503, {"message": "Bus stop database unavailable"})


def response(status, payload):
    return {
        "statusCode": status,
        "headers": {"content-type": "application/geo+json" if status == 200 else "application/json"},
        "body": json.dumps(payload),
    }
