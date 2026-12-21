import os
from typing import Annotated

import uvicorn
from fastapi import Body, FastAPI, HTTPException, Query

if __package__:
    from .lookup import nearest_stops, polygon_stops, radius_stops
else:
    from lookup import nearest_stops, polygon_stops, radius_stops

app = FastAPI()
DATABASE_URL = os.environ.get(
    "DATABASE_URL", "postgresql://mapping:local-only@127.0.0.1:55432/mapping"
)


@app.get("/bus-stops/nearest")
def nearest(
    lat: Annotated[float, Query(ge=-90, le=90)],
    lon: Annotated[float, Query(ge=-180, le=180)],
):
    return nearest_stops(DATABASE_URL, lat, lon)


@app.get("/bus-stops/radius")
def radius(
    lat: Annotated[float, Query(ge=-90, le=90)],
    lon: Annotated[float, Query(ge=-180, le=180)],
    radius_m: str = "",
):
    try:
        distance = float(radius_m)
        if not (0 < distance <= 10_000):
            raise ValueError
    except ValueError:
        raise HTTPException(400, "radius_m must be between 0 (exclusive) and 10000") from None
    return radius_stops(DATABASE_URL, lat, lon, distance)


@app.post("/bus-stops/polygon")
def polygon(geometry: Annotated[dict, Body()]):
    try:
        return polygon_stops(DATABASE_URL, geometry)
    except ValueError as exc:
        raise HTTPException(400, str(exc)) from exc


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=8080)
