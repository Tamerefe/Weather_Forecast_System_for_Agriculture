import io
import unittest
from unittest.mock import patch
from urllib.parse import urlsplit, parse_qs
import weather_proxy as proxy


class ProxyTests(unittest.TestCase):
    def setUp(self):
        proxy._cache.clear()
        proxy._requests.clear()

    @patch.dict("os.environ", {"OPENWEATHER_API_KEY": "key", "OPENWEATHER_REQUESTS_PER_MINUTE": "1"})
    @patch("weather_proxy.monotonic")
    @patch("weather_proxy.urlopen")
    def test_quota_covers_upstream_attempts_and_cache_hits_remain_available(self, fetch, clock):
        clock.return_value = 100
        observation = b'{"main":{"temp":15,"humidity":70},"wind":{"speed":2}}'
        fetch.side_effect = lambda *args, **kwargs: io.BytesIO(observation)
        self.assertEqual(self.request()[0], "200 OK")
        self.assertEqual(self.request("Ankara")[0], "429 Too Many Requests")
        self.assertEqual(self.request()[0], "200 OK")
        clock.return_value += 60
        self.assertEqual(self.request("Ankara")[0], "200 OK")
        self.assertEqual(fetch.call_count, 2)

    def request(self, city="Izmir", endpoint="weather"):
        results = []
        body = proxy.application({"PATH_INFO": "/" + endpoint, "QUERY_STRING": "q=" + city,
                                  "REQUEST_METHOD": "GET"}, lambda s, h: results.append(s))
        return results[0], b"".join(body)

    @patch.dict("os.environ", {"OPENWEATHER_API_KEY": "test-secret"})
    @patch("weather_proxy.urlopen")
    def test_provider_key_stays_upstream_and_success_is_cached(self, fetch):
        fetch.return_value = io.BytesIO(b'{"main":{"temp":15,"humidity":70},"wind":{"speed":2}}')
        result = self.request()
        self.assertEqual(result[0], "200 OK")
        self.assertNotIn(b"test-secret", result[1])
        self.assertEqual(self.request(), result)
        self.assertEqual(fetch.call_count, 1)
        query = parse_qs(urlsplit(fetch.call_args.args[0]).query)
        self.assertEqual(query["q"], ["Izmir,TR"])
        self.assertEqual(query["appid"], ["test-secret"])

    @patch.dict("os.environ", {}, clear=True)
    def test_no_key_or_unknown_city(self):
        self.assertEqual(self.request()[0], "503 Service Unavailable")
        self.assertEqual(self.request("unknown")[0], "400 Bad Request")
        self.assertEqual(self.request(endpoint="other")[0], "404 Not Found")

    @patch.dict("os.environ", {"OPENWEATHER_API_KEY": "test-secret"})
    @patch("weather_proxy.urlopen")
    def test_coordinates_are_rounded_and_validated(self, fetch):
        fetch.return_value = io.BytesIO(b'{"main":{"temp":3,"humidity":80},"wind":{"speed":1}}')
        result = []
        body = proxy.application({"PATH_INFO": "/weather", "QUERY_STRING": "lat=38.42&lon=27.14",
                                  "REQUEST_METHOD": "GET"}, lambda s, h: result.append(s))
        self.assertEqual(result[0], "200 OK")
        query = parse_qs(urlsplit(fetch.call_args.args[0]).query)
        self.assertEqual((query["lat"], query["lon"]), (["38.42"], ["27.14"]))
        self.assertNotIn("q", query)
        self.assertEqual(proxy.location("q=Izmir&lang=tr"), {"q": "Izmir,TR", "lang": "tr"})
        self.assertEqual(proxy.location("q=Izmir&lang=xx"), {"q": "Izmir,TR"})
        for bad in ("lat=38.4234&lon=27.1", "lat=95&lon=27", "lat=abc&lon=1", "lat=38.4", ""):
            self.assertIsNone(proxy.location(bad), bad)

    @patch.dict("os.environ", {"OPENWEATHER_API_KEY": "test-secret"})
    @patch("weather_proxy.urlopen")
    def test_incomplete_observation_is_not_cached(self, fetch):
        fetch.return_value = io.BytesIO(b'{"main":{}}')
        self.assertEqual(self.request()[0], "503 Service Unavailable")
        self.assertFalse(proxy._cache)

