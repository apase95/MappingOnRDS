"""Read-only check for direct Lambda test events. No credentials in the response."""
def verify(role):
    from backend.db_secret import database_url
    import psycopg
    try:
        with psycopg.connect(database_url(role)) as db:
            db.execute("SET TRANSACTION READ ONLY")
            who, tls, can_read, can_insert, can_update, count, gist = db.execute("""
                SELECT current_user, (SELECT ssl FROM pg_stat_ssl WHERE pid = pg_backend_pid()),
                has_table_privilege(current_user, 'public.bus_stops', 'SELECT'),
                has_table_privilege(current_user, 'public.bus_stops', 'INSERT'),
                has_table_privilege(current_user, 'public.bus_stops', 'UPDATE'),
                (SELECT count(*) FROM public.bus_stops),
                to_regclass('public.bus_stops_location_gist') IS NOT NULL
            """).fetchone()
            expected = role == 'mapping_import'
            ok = (who == role and tls and can_read and can_insert == expected
                  and can_update == expected and count == 30 and gist)
            return dict(verified=bool(ok), tls=tls, rows=count, gist=gist,
                        select=can_read, insert=can_insert, update=can_update)
    except Exception:
        return {"verified":False, "error":"verification unavailable"}
