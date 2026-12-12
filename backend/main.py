import json
import os
from typing import Annotated

import psycopg
import uvicorn
from fastapi import FastAPI, Query

app = FastAPI()
DATABASE_URL = os.environ.get(
    "DATABASE_URL", "postgresql://mapping:local-only@127.0.0.1:55432/mapping"
)


@app.get("/bus-stops/nearest")
def nearest(
    lat: Annotated[float, Query(ge=-90, le=90)],
    lon: Annotated[float, Query(ge=-180, le=180)],
):
    return nearest_features(DATABASE_URL, lat, lon)


def nearest_features(database_url, lat, lon):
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
        return {
            "statusCode": 400,
            "headers": {"content-type": "application/json"},
            "body": json.dumps({"detail": "lat and lon must be valid WGS84 coordinates"}),
        }

    return {
        "statusCode": 200,
        "headers": {"content-type": "application/geo+json"},
        "body": json.dumps(nearest_features(os.environ["DATABASE_URL"], lat, lon)),
    }


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=8080)
