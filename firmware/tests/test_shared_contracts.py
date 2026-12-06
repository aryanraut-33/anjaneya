"""Smoke tests validating shared BLE GATT and 20-phrase corpus contracts."""

from __future__ import annotations

import json
from pathlib import Path
import uuid

REPO_ROOT = Path(__file__).resolve().parents[2]
SHARED_DIR = REPO_ROOT / "shared"


def test_ble_gatt_spec_is_valid() -> None:
    spec_path = SHARED_DIR / "protocol" / "ble_gatt_spec.json"
    spec = json.loads(spec_path.read_text(encoding="utf-8"))

    assert spec["device_name"] == "Anjaneya-Fit"
    uuid.UUID(spec["service_uuid"])

    chars = spec["characteristics"]
    assert set(chars.keys()) == {"SYNC_STATUS", "TIME_SYNC", "LOG_STREAM", "SYNC_CTRL"}
    for char_def in chars.values():
        uuid.UUID(char_def["uuid"])


def test_benchmark_20_phrases_corpus_is_valid() -> None:
    corpus_path = SHARED_DIR / "corpus" / "benchmark_20_phrases.json"
    corpus = json.loads(corpus_path.read_text(encoding="utf-8"))

    phrases = corpus["phrases"]
    assert len(phrases) == 20

    workout_count = sum(1 for p in phrases if p["expected_type"] == "workout")
    diet_count = sum(1 for p in phrases if p["expected_type"] == "diet")
    assert workout_count == 10
    assert diet_count == 10
    assert len(corpus["seeded_personal_staples"]) >= 1

    mobile_copy = REPO_ROOT / "mobile" / "assets" / "corpus" / "benchmark_20_phrases.json"
    assert mobile_copy.read_text(encoding="utf-8") == corpus_path.read_text(encoding="utf-8")
