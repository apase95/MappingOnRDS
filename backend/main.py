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
    with psycopg.connect(DATABASE_URL) as conn:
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


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=8080)
