#!/usr/bin/env python3
"""Switch Logitech HERO 2 mouse DPI automatically while osu! is focused in Niri.

Reads the desktop DPI & LOD from Solaar's config (~/.config/solaar/config.yaml)
without modifying it, and applies `desktop_dpi * OSU_DPI_MULTIPLIER` directly
over HID++ 2.0 (feature 0x2202 EXTENDED_ADJUSTABLE_DPI) whenever osu! has focus
and Niri's Overview is closed.
"""

from __future__ import annotations

import json
import logging
import os
import signal
import struct
import subprocess
import sys
from pathlib import Path

import yaml
from logitech_receiver import base

TARGET_APP_ID = os.environ.get("OSU_APP_ID", "osu!")
OSU_DPI_MULTIPLIER = float(os.environ.get("OSU_DPI_MULTIPLIER", "0.6"))
DEFAULT_DPI = 1200
DEFAULT_LOD = 2  # HIGH

FEATURE_EXTENDED_DPI = 0x2202
FN_SET_DPI = 0x60

# Supported PRO X 2 (HERO 2) sensor ranges as (upper_bound, step).
DPI_RANGES = (
    (200, 1),
    (500, 2),
    (1000, 5),
    (2000, 10),
    (5000, 20),
    (10000, 50),
    (20000, 100),
    (32000, 125),
    (44000, 200),
)

logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s",
)
logging.getLogger("logitech_receiver").setLevel(logging.WARNING)
logging.getLogger("hidapi").setLevel(logging.WARNING)
log = logging.getLogger("osu-dpi-watcher")


def snap_dpi(target: float) -> int:
    """Snap a target DPI to the nearest valid PRO X 2 sensor step."""
    clamped = max(100.0, min(44000.0, target))
    low = 100
    for high, step in DPI_RANGES:
        if clamped <= high:
            snapped = low + round((clamped - low) / step) * step
            return max(low, min(high, int(snapped)))
        low = high
    return 44000


def read_solaar_dpi() -> tuple[int, int, int]:
    """Read desktop (dpi_x, dpi_y, lod) from Solaar's saved config without mutating it."""
    config_home = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
    config_path = config_home / "solaar" / "config.yaml"
    try:
        data = yaml.safe_load(config_path.read_text(encoding="utf-8"))
    except Exception as exc:
        log.debug("Could not read %s (%s); using defaults", config_path, exc)
        return DEFAULT_DPI, DEFAULT_DPI, DEFAULT_LOD

    if not isinstance(data, list):
        return DEFAULT_DPI, DEFAULT_DPI, DEFAULT_LOD

    for entry in data:
        if not isinstance(entry, dict):
            continue
        dpi_ext = entry.get("dpi_extended")
        if isinstance(dpi_ext, dict):
            dpi_x = int(dpi_ext.get(0, dpi_ext.get("0", DEFAULT_DPI)))
            dpi_y = int(dpi_ext.get(1, dpi_ext.get("1", dpi_x)))
            lod = int(dpi_ext.get(2, dpi_ext.get("2", DEFAULT_LOD)))
            return dpi_x, dpi_y, lod

    return DEFAULT_DPI, DEFAULT_DPI, DEFAULT_LOD


class MouseController:
    """Stateless-handle HID++ 2.0 EXTENDED_ADJUSTABLE_DPI writer."""

    def __init__(self) -> None:
        self._target: tuple[str, int, int] | None = None

    def _discover(self) -> tuple[str, int, int] | None:
        # Prefer direct USB devices first (e.g. charging cable) to avoid waiting on an idle receiver.
        candidates = sorted(
            base.receivers_and_devices(),
            key=lambda dev_info: not bool(getattr(dev_info, "isDevice", False)),
        )
        hi = (FEATURE_EXTENDED_DPI >> 8) & 0xFF
        lo = FEATURE_EXTENDED_DPI & 0xFF

        for dev_info in candidates:
            handle = None
            try:
                handle = base.open_path(dev_info.path)
                if not handle:
                    continue
                devnums = (0xFF,) if getattr(dev_info, "isDevice", False) else range(1, 7)
                for devnum in devnums:
                    try:
                        reply = base.request(handle, devnum, 0x0000, hi, lo, protocol=4.2)
                    except Exception:
                        continue
                    if isinstance(reply, bytes) and len(reply) >= 1 and reply[0] != 0:
                        feat_idx = reply[0]
                        log.info(
                            "Detected EXTENDED_ADJUSTABLE_DPI at %s (dev=%d, feat=%d)",
                            dev_info.path,
                            devnum,
                            feat_idx,
                        )
                        return (dev_info.path, devnum, feat_idx)
            except Exception as exc:
                log.debug("Skipping %s: %s", dev_info.path, exc)
            finally:
                if handle:
                    base.close(handle)
        return None

    def set_dpi(self, dpi_x: int, dpi_y: int, lod: int) -> bool:
        payload = struct.pack("!BHHB", 0x00, dpi_x, dpi_y, lod)
        for attempt in range(2):
            if self._target is None:
                self._target = self._discover()
                if self._target is None:
                    log.warning("No online Logitech mouse with EXTENDED_ADJUSTABLE_DPI found")
                    return False

            path, devnum, feat_idx = self._target
            handle = None
            try:
                handle = base.open_path(path)
                if handle:
                    reply = base.request(
                        handle,
                        devnum,
                        (feat_idx << 8) | FN_SET_DPI,
                        payload,
                        protocol=4.2,
                    )
                    if isinstance(reply, bytes):
                        return True
            except Exception as exc:
                log.warning("HID++ DPI write failed on %s (attempt %d): %s", path, attempt + 1, exc)
            finally:
                if handle:
                    base.close(handle)

            self._target = None
        return False


def main() -> int:
    mouse = MouseController()
    windows: dict[int, str | None] = {}
    focused_id: int | None = None
    overview_open = False
    active_osu = False
    desktop_profile = read_solaar_dpi()

    proc = subprocess.Popen(
        ["niri", "msg", "-j", "event-stream"],
        stdout=subprocess.PIPE,
        text=True,
        bufsize=1,
    )

    stopping = False

    def handle_signal(signum: int, _frame: object) -> None:
        nonlocal stopping
        stopping = True
        proc.terminate()

    signal.signal(signal.SIGTERM, handle_signal)
    signal.signal(signal.SIGINT, handle_signal)

    def apply_state(want_osu: bool) -> None:
        nonlocal active_osu, desktop_profile
        if want_osu == active_osu:
            return

        if want_osu:
            desktop_profile = read_solaar_dpi()
            desk_x, desk_y, lod = desktop_profile
            osu_x = snap_dpi(desk_x * OSU_DPI_MULTIPLIER)
            osu_y = snap_dpi(desk_y * OSU_DPI_MULTIPLIER)
            if mouse.set_dpi(osu_x, osu_y, lod):
                active_osu = True
                log.info("osu! focused -> DPI %dx%d (LOD=%d)", osu_x, osu_y, lod)
        else:
            desk_x, desk_y, lod = read_solaar_dpi()
            if mouse.set_dpi(desk_x, desk_y, lod):
                active_osu = False
                log.info("osu! unfocused -> restored DPI %dx%d (LOD=%d)", desk_x, desk_y, lod)

    try:
        assert proc.stdout is not None
        for raw_line in proc.stdout:
            line = raw_line.strip()
            if not line:
                continue
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                continue

            if "WindowsChanged" in event:
                windows.clear()
                focused_id = None
                for win in event["WindowsChanged"].get("windows", ()):
                    wid = win["id"]
                    windows[wid] = win.get("app_id")
                    if win.get("is_focused"):
                        focused_id = wid
            elif "WindowOpenedOrChanged" in event:
                win = event["WindowOpenedOrChanged"].get("window")
                if isinstance(win, dict):
                    wid = win["id"]
                    windows[wid] = win.get("app_id")
                    if win.get("is_focused"):
                        focused_id = wid
                    elif focused_id == wid:
                        focused_id = None
            elif "WindowClosed" in event:
                wid = event["WindowClosed"].get("id")
                windows.pop(wid, None)
                if focused_id == wid:
                    focused_id = None
            elif "WindowFocusChanged" in event:
                focused_id = event["WindowFocusChanged"].get("id")
            elif "OverviewOpenedOrClosed" in event:
                overview_open = bool(event["OverviewOpenedOrClosed"].get("is_open", False))
            else:
                continue

            want_osu = (
                not overview_open
                and focused_id is not None
                and windows.get(focused_id) == TARGET_APP_ID
            )
            apply_state(want_osu)
    finally:
        if active_osu:
            desk_x, desk_y, lod = desktop_profile
            if mouse.set_dpi(desk_x, desk_y, lod):
                log.info("Exiting -> restored DPI %dx%d (LOD=%d)", desk_x, desk_y, lod)
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                proc.kill()

    return 0 if stopping else 1


if __name__ == "__main__":
    sys.exit(main())
