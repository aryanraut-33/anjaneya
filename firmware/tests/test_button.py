"""Unit tests for debounced multi-click and gated PTT button controller."""

from __future__ import annotations

from anjaneya.button import ButtonController, ButtonEventType


def _tap(ctrl: ButtonController, t: float, hold_s: float = 0.08) -> list:
    events = []
    events.extend(ctrl.feed_edge(True, t))
    events.extend(ctrl.tick(t + 0.025))
    events.extend(ctrl.feed_edge(False, t + hold_s))
    events.extend(ctrl.tick(t + hold_s + 0.025))
    return events


def test_debounce_ignores_chatter_under_20ms() -> None:
    ctrl = ButtonController()
    assert ctrl.feed_edge(True, 1.000) == []
    # Bounce released before 20ms expires -> ignored completely
    assert ctrl.feed_edge(False, 1.010) == []
    assert ctrl.tick(2.000) == []


def test_single_double_triple_click_disambiguation() -> None:
    ctrl = ButtonController()

    # Single click
    ev = _tap(ctrl, 1.0)
    ev.extend(ctrl.tick(1.6))
    assert [e.kind for e in ev] == [ButtonEventType.SINGLE_CLICK]

    # Double click within 400ms
    ev2 = _tap(ctrl, 3.0) + _tap(ctrl, 3.22) + ctrl.tick(3.8)
    assert [e.kind for e in ev2] == [ButtonEventType.DOUBLE_CLICK]

    # Triple click within 400ms spacing
    ev3 = _tap(ctrl, 5.0) + _tap(ctrl, 5.18) + _tap(ctrl, 5.36) + ctrl.tick(5.9)
    assert [e.kind for e in ev3] == [ButtonEventType.TRIPLE_CLICK]


def test_ptt_hold_and_release_gating() -> None:
    ctrl = ButtonController()
    assert ctrl.feed_edge(True, 10.000) == []
    assert ctrl.tick(10.025) == []
    assert not ctrl.is_ptt_active

    started = ctrl.tick(10.500)
    assert [e.kind for e in started] == [ButtonEventType.PTT_START]
    assert ctrl.is_ptt_active

    rel = ctrl.feed_edge(False, 13.000) + ctrl.tick(13.025)
    assert [e.kind for e in rel] == [ButtonEventType.PTT_RELEASE]
    assert not ctrl.is_ptt_active
    assert 2.4 <= rel[0].duration_s <= 2.6


def test_stuck_button_30s_safety_cap() -> None:
    ctrl = ButtonController()
    ctrl.feed_edge(True, 0.000)
    ev_start = ctrl.tick(0.500)
    assert [e.kind for e in ev_start] == [ButtonEventType.PTT_START]

    ev_cap = ctrl.tick(30.500)
    assert [e.kind for e in ev_cap] == [ButtonEventType.PTT_TIMEOUT_CAP]
    assert not ctrl.is_ptt_active

    # Eventual release after timeout must not trigger a click or extra release
    ev_after = ctrl.feed_edge(False, 32.000) + ctrl.tick(33.000)
    assert ev_after == []
