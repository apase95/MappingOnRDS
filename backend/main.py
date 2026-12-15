import os
from typing import Annotated

import uvicorn
from fastapi import FastAPI, Query

if __package__:
    from .lookup import nearest_stops
else:
    from lookup import nearest_stops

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


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=8080)
