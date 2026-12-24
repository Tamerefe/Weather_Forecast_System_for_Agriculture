"""WSGI entry point for the Farm Weather client. Mount behind HTTPS at /api."""
import json
import math
import os
import re
import threading
from collections import deque
from time import monotonic
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qs, urlencode
from urllib.request import urlopen
from wsgiref.simple_server import make_server

CITIES = frozenset("Izmir Istanbul Ankara Antalya Adana Bursa Konya Gaziantep Kayseri Mersin Samsun Trabzon Hatay".split())
_cache = {}
_lock = threading.Lock()
_requests = deque()


class ProviderQuotaReached(Exception):
    pass


_COORD = re.compile(r"^-?\d{1,3}(\.\d{1,2})?$")


def location(query):
    """Upstream query parameters for a supported city or for coordinates
    rounded to two decimals (about 1 km), or None when invalid. An optional
    lang of "tr" or "en" selects the language of weather descriptions."""
    params = parse_qs(query)
    lang = params.get("lang", [""])[0]
    extra = {"lang": lang} if lang in ("tr", "en") else {}
    city = params.get("q", [""])[0]
    if city:
        return {"q": city + ",TR", **extra} if city in CITIES else None
    lat, lon = params.get("lat", [""])[0], params.get("lon", [""])[0]
    if not (_COORD.match(lat) and _COORD.match(lon)):
        return None
    lat, lon = float(lat), float(lon)
    if abs(lat) > 90 or abs(lon) > 180:
        return None
    return {"lat": "%.2f" % lat, "lon": "%.2f" % lon, **extra}


def weather(place, endpoint):
    """place: upstream location parameters from location()."""
    key = tuple(sorted(place.items())), endpoint
    with _lock:
        entry = _cache.get(key)
        if entry and monotonic() < entry[0]:
            return entry[1]
        secret = os.environ.get("OPENWEATHER_API_KEY")
        if not secret:
            raise RuntimeError("Weather provider is not configured")
        now = monotonic()
        while _requests and _requests[0] <= now - 60:
            _requests.popleft()
        if len(_requests) >= int(os.environ.get("OPENWEATHER_REQUESTS_PER_MINUTE", "60")):
            raise ProviderQuotaReached
        query = urlencode({**place, "units": "metric", "appid": secret})
        url = "https://api.openweathermap.org/data/2.5/" + endpoint + "?" + query
        _requests.append(now)
        with urlopen(url, timeout=8) as response:
            body = response.read(512_001)
        if len(body) > 512_000:
            raise ValueError("Unexpected provider response")
        data = json.loads(body)
        if endpoint == "weather":
            main = data.get("main", {})
            values = [main.get("temp"), main.get("humidity"), data.get("wind", {}).get("speed")]
            if not all(type(v) in (float, int) and math.isfinite(v) for v in values):
                raise ValueError("Incomplete observation")
            if not 0 <= values[1] <= 100 or values[2] < 0:
                raise ValueError("Invalid observation")
        elif not isinstance(data.get("city", {}).get("timezone"), int) or not any(
            isinstance(slot, dict) and isinstance(slot.get("dt"), int)
            and isinstance(slot.get("main"), dict)
            and type(slot["main"].get("temp")) in (float, int)
            and math.isfinite(slot["main"]["temp"])
            for slot in (data.get("list") or [])
        ):
            raise ValueError("Missing forecast")
        _cache[key] = monotonic() + 600, body
        return body


def application(environ, start_response):
    path = environ.get("PATH_INFO", "").strip("/")
    place = location(environ.get("QUERY_STRING", ""))
    body = b'{}'
    if environ.get("REQUEST_METHOD") != "GET":
        status = "405 Method Not Allowed"
    elif path not in ("forecast", "weather"):
        status = "404 Not Found"
    elif place is None:
        status = "400 Bad Request"
    else:
        try:
            body = weather(place, path)
            status = "200 OK"
        except ProviderQuotaReached:
            status = "429 Too Many Requests"
        except HTTPError as error:
            status = "429 Too Many Requests" if error.code == 429 else "502 Bad Gateway"
        except (URLError, OSError, ValueError, TypeError, AttributeError, RuntimeError):
            status = "503 Service Unavailable"
    start_response(status, [("Content-Type", "application/json"), ("Content-Length", str(len(body)))])
    return [body]


if __name__ == "__main__":
    # Hosts that run a start command set PORT; HOST=0.0.0.0 accepts outside
    # connections there. The defaults serve this computer only.
    address = os.environ.get("HOST", "127.0.0.1"), int(os.environ.get("PORT", "8080"))
    with make_server(*address, application) as server:
        server.serve_forever()

