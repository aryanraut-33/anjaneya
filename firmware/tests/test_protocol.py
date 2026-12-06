"""Unit tests for BLE GATT chunk framing, CRC16-CCITT-FALSE, and control payloads."""

from __future__ import annotations

import pytest

from anjaneya.protocol import (
    ChecksumMismatchError,
    ChunkAssembler,
    crc16_ccitt_false,
    decode_chunk_packet,
    decode_time_sync,
    encode_end_of_stream_sentinel,
    encode_record_chunks,
    encode_sync_status,
    encode_time_sync,
    parse_sync_ctrl,
)
from anjaneya.storage import RawLogRecord


def test_crc16_standard_vector_and_multi_chunk_roundtrip() -> None:
    assert crc16_ccitt_false(b"123456789") == 0x29B1

    long_text = "lunch 200 gram cooked turdal 150 gram rice 2 chapati " * 6
    record = RawLogRecord(
        seq_id=42,
        uuid="abc-123",
        created_epoch=1765001234,
        duration_ms=4200,
        raw_text=long_text.strip(),
    )
    packets = encode_record_chunks(record, mtu_target=80)
    assert len(packets) >= 4
    for idx, pkt_bytes in enumerate(packets):
        pkt = decode_chunk_packet(pkt_bytes)
        assert pkt.seq_id == 42
        assert pkt.chunk_index == idx
        assert pkt.total_chunks == len(packets)

    assembler = ChunkAssembler()
    decoded = None
    for pkt_bytes in packets:
        res = assembler.feed(pkt_bytes)
        if res is not None:
            decoded = res
    assert decoded is not None
    assert decoded["seq_id"] == 42
    assert decoded["raw_text"] == record.raw_text


def test_corrupted_chunk_raises_checksum_mismatch() -> None:
    rec = RawLogRecord(seq_id=7, uuid="u-7", created_epoch=10, duration_ms=900, raw_text="test phrase")
    packets = encode_record_chunks(rec)
    corrupted = bytearray(packets[0])
    corrupted[-1] ^= 0xFF

    assembler = ChunkAssembler()
    with pytest.raises(ChecksumMismatchError):
        assembler.feed(bytes(corrupted))


def test_status_time_sync_sentinel_and_ctrl_codecs() -> None:
    sentinel = decode_chunk_packet(encode_end_of_stream_sentinel())
    assert sentinel.is_end_of_stream

    assert decode_time_sync(encode_time_sync(1765040000)) == 1765040000
    assert parse_sync_ctrl(b"START_SYNC") == ("START_SYNC", None)
    assert parse_sync_ctrl(b"ACK:12") == ("ACK", 12)
    assert parse_sync_ctrl(b"RESEND:5") == ("RESEND", 5)

    status = encode_sync_status(pending_count=3, uptime_s=95)
    assert b'"battery_mv":null' in status
    assert b'"pending_count":3' in status
