"""Crash-safe SQLite flash queue storing unsynced handheld transcripts."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
import sqlite3
from typing import List, Optional
import uuid


@dataclass(frozen=True)
class RawLogRecord:
    seq_id: int
    uuid: str
    created_epoch: int
    duration_ms: int
    raw_text: str
    synced: int = 0


class FlashQueueStore:
    """WAL + synchronous=FULL SQLite queue with strict two-phase BLE ACK purge."""

    def __init__(self, db_path: Path | str) -> None:
        self._path = Path(db_path)
        self._path.parent.mkdir(parents=True, exist_ok=True)
        self._conn = sqlite3.connect(str(self._path), isolation_level=None)
        self._conn.row_factory = sqlite3.Row
        self._init_schema()

    def _init_schema(self) -> None:
        self._conn.execute("PRAGMA journal_mode=WAL;")
        self._conn.execute("PRAGMA synchronous=FULL;")
        self._conn.execute(
            """
            CREATE TABLE IF NOT EXISTS raw_logs (
                seq_id        INTEGER PRIMARY KEY AUTOINCREMENT,
                uuid          TEXT NOT NULL UNIQUE,
                created_epoch INTEGER NOT NULL,
                duration_ms   INTEGER NOT NULL,
                raw_text      TEXT NOT NULL,
                synced        INTEGER NOT NULL DEFAULT 0
            );
            """
        )

    def enqueue(
        self,
        raw_text: str,
        duration_ms: int,
        created_epoch: int,
        record_uuid: Optional[str] = None,
    ) -> RawLogRecord:
        text = raw_text.strip()
        if not text:
            raise ValueError("raw_text must not be empty")
        uid = record_uuid or str(uuid.uuid4())
        with self._conn:
            cur = self._conn.execute(
                """
                INSERT INTO raw_logs (uuid, created_epoch, duration_ms, raw_text, synced)
                VALUES (?, ?, ?, ?, 0)
                """,
                (uid, int(created_epoch), int(duration_ms), text),
            )
            seq_id = int(cur.lastrowid)
        return RawLogRecord(
            seq_id=seq_id,
            uuid=uid,
            created_epoch=int(created_epoch),
            duration_ms=int(duration_ms),
            raw_text=text,
            synced=0,
        )

    def pending(self, limit: Optional[int] = None) -> List[RawLogRecord]:
        sql = (
            "SELECT seq_id, uuid, created_epoch, duration_ms, raw_text, synced "
            "FROM raw_logs WHERE synced = 0 ORDER BY seq_id ASC"
        )
        params: tuple = ()
        if limit is not None:
            sql += " LIMIT ?"
            params = (int(limit),)
        rows = self._conn.execute(sql, params).fetchall()
        return [
            RawLogRecord(
                seq_id=int(r["seq_id"]),
                uuid=str(r["uuid"]),
                created_epoch=int(r["created_epoch"]),
                duration_ms=int(r["duration_ms"]),
                raw_text=str(r["raw_text"]),
                synced=int(r["synced"]),
            )
            for r in rows
        ]

    def pending_count(self) -> int:
        row = self._conn.execute(
            "SELECT COUNT(*) AS cnt FROM raw_logs WHERE synced = 0"
        ).fetchone()
        return int(row["cnt"]) if row else 0

    def mark_synced_up_to(self, max_seq_id: int, *, prune: bool = True) -> int:
        """Mark records <= max_seq_id as synced only after Android commit + BLE ACK."""
        with self._conn:
            cur = self._conn.execute(
                "UPDATE raw_logs SET synced = 1 WHERE synced = 0 AND seq_id <= ?",
                (int(max_seq_id),),
            )
            updated = int(cur.rowcount)
            if prune and updated > 0:
                self._conn.execute("DELETE FROM raw_logs WHERE synced = 1")
        return updated

    def integrity_check(self) -> str:
        row = self._conn.execute("PRAGMA integrity_check;").fetchone()
        return str(row[0]) if row else "unknown"

    def close(self) -> None:
        self._conn.close()
