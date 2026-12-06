"""BLE GATT binary chunk framing, CRC16-CCITT-FALSE, and control codecs."""

from __future__ import annotations

from dataclasses import dataclass
import json
import struct
from typing import Dict, List, Optional, Tuple

from anjaneya.storage import RawLogRecord

DEVICE_NAME = "Anjaneya-Fit"
SERVICE_UUID = "a4e70001-6c4b-4a8e-9b2d-1f3a8c90e100"
CHAR_SYNC_STATUS_UUID = "a4e70002-6c4b-4a8e-9b2d-1f3a8c90e100"
CHAR_TIME_SYNC_UUID = "a4e70003-6c4b-4a8e-9b2d-1f3a8c90e100"
CHAR_LOG_STREAM_UUID = "a4e70004-6c4b-4a8e-9b2d-1f3a8c90e100"
CHAR_SYNC_CTRL_UUID = "a4e70005-6c4b-4a8e-9b2d-1f3a8c90e100"

HEADER_STRUCT = struct.Struct("<HBBH")  # seq_id, chunk_index, total_chunks, crc16
HEADER_BYTES = HEADER_STRUCT.size  # 6
DEFAULT_MTU_TARGET = 247
ATT_OVERHEAD_BYTES = 3
END_OF_STREAM_SEQ_ID = 0xFFFF


class ChecksumMismatchError(ValueError):
    """Raised when reassembled BLE chunks fail CRC16-CCITT-FALSE."""


@dataclass(frozen=True)
class ChunkPacket:
    seq_id: int
    chunk_index: int
    total_chunks: int
    crc16: int
    payload: bytes

    @property
    def is_end_of_stream(self) -> bool:
        return self.seq_id == END_OF_STREAM_SEQ_ID


def crc16_ccitt_false(data: bytes) -> int:
    """Compute CRC16-CCITT-FALSE (poly=0x1021, init=0xFFFF, no reflection/xorout)."""
    crc = 0xFFFF
    for byte in data:
        crc ^= byte << 8
        for _ in range(8):
            if crc & 0x8000:
                crc = ((crc << 1) ^ 0x1021) & 0xFFFF
            else:
                crc = (crc << 1) & 0xFFFF
    return crc


def encode_record_chunks(record: RawLogRecord, mtu_target: int = DEFAULT_MTU_TARGET) -> List[bytes]:
    """Serialize RawLogRecord to UTF-8 JSON and split into MTU-safe framed chunks."""
    max_chunk_payload = max(16, mtu_target - ATT_OVERHEAD_BYTES - HEADER_BYTES)
    payload = json.dumps(
        {
            "seq_id": record.seq_id,
            "uuid": record.uuid,
            "created_epoch": record.created_epoch,
            "duration_ms": record.duration_ms,
            "raw_text": record.raw_text,
        },
        separators=(",", ":"),
        ensure_ascii=False,
    ).encode("utf-8")
    crc = crc16_ccitt_false(payload)
    slices = [payload[i : i + max_chunk_payload] for i in range(0, len(payload), max_chunk_payload)] or [b""]
    total = len(slices)
    if total > 255:
        raise ValueError(f"Record too large for 8-bit chunk index: {total} chunks")
    return [
        HEADER_STRUCT.pack(record.seq_id & 0xFFFF, idx, total, crc) + chunk
        for idx, chunk in enumerate(slices)
    ]


def decode_chunk_packet(packet: bytes) -> ChunkPacket:
    if len(packet) < HEADER_BYTES:
        raise ValueError(f"Packet shorter than {HEADER_BYTES}B header")
    seq_id, idx, total, crc = HEADER_STRUCT.unpack_from(packet, 0)
    return ChunkPacket(
        seq_id=seq_id,
        chunk_index=idx,
        total_chunks=total,
        crc16=crc,
        payload=packet[HEADER_BYTES:],
    )


def encode_end_of_stream_sentinel() -> bytes:
    return HEADER_STRUCT.pack(END_OF_STREAM_SEQ_ID, 0, 1, 0)


class ChunkAssembler:
    """Reassembles incoming ChunkPackets and verifies whole-record CRC16."""

    def __init__(self) -> None:
        self._buffers: Dict[int, Dict[int, bytes]] = {}
        self._totals: Dict[int, int] = {}
        self._crcs: Dict[int, int] = {}

    def feed(self, packet_bytes: bytes) -> Optional[dict]:
        pkt = decode_chunk_packet(packet_bytes)
        if pkt.is_end_of_stream:
            return None
        chunks = self._buffers.setdefault(pkt.seq_id, {})
        chunks[pkt.chunk_index] = pkt.payload
        self._totals[pkt.seq_id] = pkt.total_chunks
        self._crcs[pkt.seq_id] = pkt.crc16

        if len(chunks) < pkt.total_chunks:
            return None

        ordered = b"".join(chunks[i] for i in range(pkt.total_chunks))
        expected_crc = self._crcs.pop(pkt.seq_id)
        self._totals.pop(pkt.seq_id, None)
        self._buffers.pop(pkt.seq_id, None)

        actual_crc = crc16_ccitt_false(ordered)
        if actual_crc != expected_crc:
            raise ChecksumMismatchError(
                f"CRC mismatch on seq_id={pkt.seq_id}: expected 0x{expected_crc:04X}, got 0x{actual_crc:04X}"
            )
        return json.loads(ordered.decode("utf-8"))


def encode_sync_status(
    pending_count: int,
    uptime_s: int,
    fw_version: str = "0.1.0",
    battery_mv: Optional[int] = None,
) -> bytes:
    return json.dumps(
        {
            "pending_count": int(pending_count),
            "battery_mv": battery_mv,
            "uptime_s": int(uptime_s),
            "fw_version": fw_version,
        },
        separators=(",", ":"),
    ).encode("utf-8")


def encode_time_sync(epoch_s: int) -> bytes:
    return struct.pack("<Q", int(epoch_s))


def decode_time_sync(payload: bytes) -> int:
    if len(payload) != 8:
        raise ValueError("TIME_SYNC expects 8-byte uint64 little-endian payload")
    return int(struct.unpack("<Q", payload)[0])


def parse_sync_ctrl(payload: bytes) -> Tuple[str, Optional[int]]:
    cmd = payload.decode("utf-8").strip()
    if cmd == "START_SYNC":
        return ("START_SYNC", None)
    if cmd.startswith("ACK:"):
        return ("ACK", int(cmd.split(":", 1)[1]))
    if cmd.startswith("RESEND:"):
        return ("RESEND", int(cmd.split(":", 1)[1]))
    raise ValueError(f"Unsupported SYNC_CTRL command: {cmd!r}")
