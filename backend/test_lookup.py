import json
import os
import unittest

import psycopg

from backend.lookup import lambda_handler


def invoke(route, query=None, geometry=None):
    result = lambda_handler({
        "routeKey": route,
        "queryStringParameters": query,
        "body": json.dumps(geometry),
    }, None)
    return result["statusCode"], json.loads(result["body"])


@unittest.skipUnless(os.getenv("DATABASE_URL"), "Set DATABASE_URL to a seeded test database")
class SpatialLookupTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with psycopg.connect(os.environ["DATABASE_URL"]) as conn:
            cls.stop_id, cls.lon, cls.lat = conn.execute(
                "SELECT osm_id, ST_X(location::geometry), ST_Y(location::geometry) "
                "FROM bus_stops ORDER BY osm_id LIMIT 1"
            ).fetchone()

    def test_nearest_sorted(self):
        status, data = invoke("GET /bus-stops/nearest", {"lat": self.lat, "lon": self.lon})
        self.assertEqual(status, 200)
        self.assertEqual(len(data["features"]), 5)
        distances = [item["properties"]["distance_m"] for item in data["features"]]
        self.assertEqual(distances, sorted(distances))

    def test_radius_empty_invalid_and_expansion(self):
        route = "GET /bus-stops/radius"
        query = {"lat": self.lat, "lon": self.lon}
        for size in (0, -1, 10001, "NaN"):
            self.assertEqual(invoke(route, {**query, "radius_m": size})[0], 400)
        self.assertEqual(invoke(route, {"lat": 0, "lon": 0, "radius_m": 100})[1]["features"], [])
        result_sets = []
        for size in (500, 1000):
            status, data = invoke(route, {**query, "radius_m": size})
            self.assertEqual(status, 200)
            self.assertTrue(all(item["properties"]["distance_m"] <= size for item in data["features"]))
            result_sets.append({item["id"] for item in data["features"]})
        self.assertIn(self.stop_id, result_sets[0])
        self.assertLessEqual(*result_sets)

    def test_radius_boundary(self):
        route = "GET /bus-stops/radius"
        with psycopg.connect(os.environ["DATABASE_URL"]) as conn:
            edge = conn.execute(
                "SELECT ST_Distance(location, ST_SetSRID(ST_MakePoint(%s, %s), 4326)::geography) "
                "FROM bus_stops WHERE osm_id = %s", (self.lon, self.lat + 0.001, self.stop_id)
            ).fetchone()[0]
        query = {"lon": self.lon, "lat": self.lat + 0.001}
        for radius, included in ((edge - 0.1, False), (edge, True), (edge + 0.1, True)):
            status, data = invoke(route, {**query, "radius_m": radius})
            self.assertEqual(status, 200)
            self.assertEqual(self.stop_id in {item["id"] for item in data["features"]}, included)

    def test_polygon_boundary_outside_and_invalid(self):
        route = "POST /bus-stops/polygon"
        x, y = self.lon, self.lat
        a, b, c, d = [x, y], [x + .001, y], [x + .001, y + .001], [x, y + .001]
        status, data = invoke(route, geometry={"type": "Polygon", "coordinates": [[a, b, c, d, a]]})
        self.assertEqual(status, 200)
        self.assertIn(self.stop_id, {item["id"] for item in data["features"]})
        self.assertTrue(all(item["properties"]["distance_m"] is None for item in data["features"]))
        for ring in ([a, b, c, d], [a, c, b, d, a]):
            self.assertEqual(invoke(route, geometry={"type": "Polygon", "coordinates": [ring]})[0], 400)
        status, data = invoke(route, geometry={"type": "Polygon", "coordinates": [[[0, 0], [1, 0], [0, 1], [0, 0]]]})
        self.assertEqual(status, 200)
        self.assertEqual(data["features"], [])
