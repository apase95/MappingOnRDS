from pathlib import Path

import psycopg
from psycopg import sql


def lambda_handler(event, context):
    migration = Path(__file__).with_name("001_bus_stops.sql").read_text(encoding="utf-8")
    with psycopg.connect(event["admin_url"]) as conn:
        conn.execute(migration)
        for role in ("mapping_import", "mapping_lookup"):
            exists = conn.execute("SELECT 1 FROM pg_roles WHERE rolname = %s", (role,)).fetchone()
            operation = sql.SQL("ALTER ROLE" if exists else "CREATE ROLE")
            conn.execute(sql.SQL("{} {} LOGIN PASSWORD {}").format(
                operation, sql.Identifier(role), sql.Literal(event[role])
            ))
            conn.execute(sql.SQL("GRANT USAGE ON SCHEMA public TO {}").format(sql.Identifier(role)))
        conn.execute("GRANT INSERT, UPDATE, SELECT ON TABLE public.bus_stops TO mapping_import")
        conn.execute("GRANT SELECT ON TABLE public.bus_stops TO mapping_lookup")
        version = conn.execute("SELECT postgis_lib_version()").fetchone()[0]
        index_exists = conn.execute(
            "SELECT to_regclass('public.bus_stops_location_gist') IS NOT NULL"
        ).fetchone()[0]
        return {"postgis": version, "gist_index": index_exists}
