"""Unit tests for crash-safe SQLite flash queue and two-phase ACK semantics."""

from __future__ import annotations

from pathlib import Path
import sqlite3

import pytest

from anjaneya.storage import FlashQueueStore


def test_enqueue_capacity_over_500_and_strict_seq_order(tmp_path: Path) -> None:
    db = tmp_path / "logs.db"
    store = FlashQueueStore(db)
    for i in range(520):
        rec = store.enqueue(f"incline dumbell press set {i}", duration_ms=1400, created_epoch=1765000000 + i)
        assert rec.seq_id == i + 1

    assert store.pending_count() == 520
    pending = store.pending()
    assert [r.seq_id for r in pending[:3]] == [1, 2, 3]
    assert store.integrity_check() == "ok"
    store.close()


def test_two_phase_ack_and_reopen_persistence(tmp_path: Path) -> None:
    db = tmp_path / "logs.db"
    store = FlashQueueStore(db)
    r1 = store.enqueue("breakfast my protein shake", duration_ms=1100, created_epoch=100, record_uuid="u-1")
    r2 = store.enqueue("barbel bench press sixty kg", duration_ms=1200, created_epoch=105, record_uuid="u-2")
    r3 = store.enqueue("lunch 200 gram turdal", duration_ms=1500, created_epoch=110, record_uuid="u-3")

    # Duplicate uuid must fail cleanly rather than inserting duplicates
    with pytest.raises(sqlite3.IntegrityError):
        store.enqueue("duplicate", duration_ms=500, created_epoch=120, record_uuid="u-1")

    # Simulate reopen before ACK (nothing lost)
    store.close()
    reopened = FlashQueueStore(db)
    assert [r.seq_id for r in reopened.pending()] == [r1.seq_id, r2.seq_id, r3.seq_id]

    # Partial ACK up to r2 leaves r3 safely queued
    acked = reopened.mark_synced_up_to(r2.seq_id)
    assert acked == 2
    remaining = reopened.pending()
    assert [r.seq_id for r in remaining] == [r3.seq_id]
    assert reopened.integrity_check() == "ok"
    reopened.close()
