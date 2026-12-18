#!/usr/bin/env python3
"""Check that the weather search uses Open-Meteo geocoding."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_weather_geocoding():
    text = (ROOT / "kcm/weather/ui/main.qml").read_text()
    assert "https://geocoding-api.open-meteo.com/v1/search" in text
    assert '"openmeteo|"' in text
    assert 'engine: "weather"' not in text
    assert "bbcukmet|validate" not in text


if __name__ == "__main__":
    test_weather_geocoding()
    print("Weather geocoding checks passed")
