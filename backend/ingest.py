import argparse
import json
import os
from pathlib import Path

from backend.db_secret import database_url
import psycopg


MAX_SAMPLE_BYTES = 10 * 1024 * 1024


def import_stops(payload, database_url):
    if len(payload) > MAX_SAMPLE_BYTES:
        raise ValueError("GeoJSON sample exceeds 10 MiB")
    document = json.loads(payload)
    if not isinstance(document, dict) or document.get("type") != "FeatureCollection":
        raise ValueError("Expected a GeoJSON FeatureCollection")
    features = document.get("features")
    if not isinstance(features, list) or not features:
        raise ValueError("Expected at least one bus-stop feature")

    rows = {}
    for position, feature in enumerate(features, start=1):
        try:
            if feature["type"] != "Feature" or feature["geometry"]["type"] != "Point":
                raise ValueError
            props = feature["properties"]
            osm_id, name = props["osm_id"], props["name"]
            lon, lat = feature["geometry"]["coordinates"]
            if (
                type(osm_id) is not int
                or not 0 < osm_id < 2**63
                or osm_id in rows
                or not isinstance(name, str)
                or not name.strip()
                or type(lon) not in (int, float)
                or type(lat) not in (int, float)
                or not (-180 <= lon <= 180 and -90 <= lat <= 90)
            ):
                raise ValueError
        except (KeyError, TypeError, ValueError):
            raise ValueError(f"Invalid or duplicate bus-stop feature at position {position}") from None
        rows[osm_id] = (osm_id, name, lon, lat)

    with psycopg.connect(database_url) as conn, conn.cursor() as cursor:
        cursor.executemany(
            """
            INSERT INTO bus_stops (osm_id, name, location)
            VALUES (%s, %s, ST_SetSRID(ST_MakePoint(%s, %s), 4326)::geography)
            ON CONFLICT (osm_id) DO UPDATE
            SET name = EXCLUDED.name, location = EXCLUDED.location
            """,
            rows.values(),
        )
    return len(rows)


def lambda_handler(event, context):
    if event == {"operation": "verify-db-readonly"}:
        from backend.probe import verify
        return verify("mapping_import")
    import boto3

    response = boto3.client("s3").get_object(
        Bucket=os.environ["BUS_STOPS_BUCKET"], Key=os.environ["BUS_STOPS_KEY"]
    )
    with response["Body"] as body:
        payload = body.read(MAX_SAMPLE_BYTES + 1)
    return {"imported": import_stops(payload, database_url("mapping_import"))}


def main():
    parser = argparse.ArgumentParser(description="Import a GeoJSON bus-stop sample into PostGIS.")
    parser.add_argument("sample", type=Path)
    args = parser.parse_args()
    database_url = os.environ.get("DATABASE_URL")
    if not database_url:
        parser.error("Set DATABASE_URL for the destination PostgreSQL database")
    with args.sample.open("rb") as file:
        payload = file.read(MAX_SAMPLE_BYTES + 1)
    print(f"Imported {import_stops(payload, database_url)} bus stops")


if __name__ == "__main__":
    main()
