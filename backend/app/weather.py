"""Current weather from Open-Meteo (free, no API key)."""

import httpx

from .schemas import Weather

# WMO weather codes -> short text.
CODES = {
    0: "Clear", 1: "Mostly clear", 2: "Partly cloudy", 3: "Cloudy",
    45: "Fog", 48: "Fog", 51: "Drizzle", 53: "Drizzle", 55: "Drizzle",
    61: "Rain", 63: "Rain", 65: "Heavy rain", 71: "Light snow", 73: "Snow",
    75: "Heavy snow", 80: "Showers", 81: "Showers", 82: "Showers", 95: "Thunderstorm",
}


async def current_weather(lat: float, lon: float) -> Weather | None:
    url = "https://api.open-meteo.com/v1/forecast"
    params = {"latitude": lat, "longitude": lon, "current": "temperature_2m,weather_code"}
    try:
        async with httpx.AsyncClient(timeout=5) as client:
            r = await client.get(url, params=params)
            r.raise_for_status()
            cur = r.json()["current"]
    except (httpx.HTTPError, KeyError, ValueError):
        return None
    return Weather(
        temperature_c=float(cur["temperature_2m"]),
        description=CODES.get(int(cur["weather_code"]), "—"),
    )
