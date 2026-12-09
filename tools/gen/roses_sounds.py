"""Puzzle #9 ("The Five Roses") & whistle procedural sounds, made here (no samples).

  whistle_call.wav   bright two-note human-style friendly whistle callout (~0.65 s)
  sand_brush.wav     grainy coastal sand-scraping / brushing noise burst (~0.50 s)
  rose_boom.wav      deep resonant stone boom + whooshing smoke burst (~1.10 s)

Run: python tools/gen/roses_sounds.py  (writes FindingNaresh/audio/)
"""
import os
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "FindingNaresh", "audio")


def write(name: str, x: np.ndarray) -> None:
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.88
    data = (np.clip(x, -1.0, 1.0) * 32767).astype(np.int16)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())
    print("wrote %s (%.2f s)" % (name, len(x) / RATE))


def t(sec: float) -> np.ndarray:
    return np.arange(int(sec * RATE)) / RATE


def _lowpass(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    rc = 1.0 / (2.0 * np.pi * cutoff_hz)
    dt = 1.0 / RATE
    alpha = dt / (rc + dt)
    out = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        out[i] = acc
    return out


def _highpass(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    return x - _lowpass(x, cutoff_hz)


def whistle_call() -> np.ndarray:
    rng = np.random.default_rng(901)
    tt = t(0.65)
    x = np.zeros_like(tt)
    breath_raw = _highpass(_lowpass(rng.standard_normal(len(tt)), 4200.0), 1100.0)
    breath_raw /= np.max(np.abs(breath_raw)) + 1e-9

    # Note 1: short rising call (0.02..0.22 s, 1480 Hz -> 1920 Hz)
    d1 = tt - 0.02
    on1 = (d1 >= 0.0) & (d1 <= 0.21)
    d1c = np.where(on1, d1, 0.0)
    u1 = np.clip(d1c / 0.21, 0.0, 1.0)
    f1 = 1480.0 + 440.0 * (u1 ** 0.85) + 14.0 * np.sin(2.0 * np.pi * 6.5 * d1c)
    ph1 = 2.0 * np.pi * np.cumsum(np.where(on1, f1, 0.0)) / RATE
    e1 = np.where(on1, np.sin(np.pi * u1) ** 0.65, 0.0)
    n1 = (np.sin(ph1) + 0.14 * np.sin(2.0 * ph1) + 0.04 * np.sin(3.0 * ph1) + 0.09 * breath_raw) * e1

    # Note 2: bright rising-then-falling friendly answer call (0.27..0.62 s, 1860 -> 2360 -> 1680 Hz)
    d2 = tt - 0.27
    on2 = (d2 >= 0.0) & (d2 <= 0.35)
    d2c = np.where(on2, d2, 0.0)
    u2 = np.clip(d2c / 0.35, 0.0, 1.0)
    f2 = 1860.0 + 520.0 * np.sin(np.pi * np.clip(u2 * 1.15, 0.0, 1.0)) - 220.0 * (u2 ** 2.2) + 18.0 * np.sin(2.0 * np.pi * 6.8 * d2c)
    ph2 = 2.0 * np.pi * np.cumsum(np.where(on2, f2, 0.0)) / RATE
    e2 = np.where(on2, (1.0 - np.exp(-d2c * 45.0)) * np.sin(np.pi * u2) ** 0.55, 0.0)
    n2 = (np.sin(ph2) + 0.16 * np.sin(2.0 * ph2) + 0.05 * np.sin(3.0 * ph2) + 0.10 * breath_raw) * e2

    x = n1 * 0.84 + n2 * 0.96
    x *= np.minimum(1.0, (0.65 - tt) * 35.0)
    return x


def sand_brush() -> np.ndarray:
    rng = np.random.default_rng(902)
    tt = t(0.50)
    raw = rng.standard_normal(len(tt))
    # Grainy coastal sand-on-stone scrape: mid-high bandpass + subtle fine grit sparkle
    mid = _highpass(_lowpass(raw, 4800.0), 950.0)
    grit = _highpass(_lowpass(rng.standard_normal(len(tt)), 8200.0), 3200.0)
    # Two quick hand-brushing strokes across stone relief
    s1 = np.exp(-((tt - 0.13) / 0.095) ** 2)
    s2 = np.exp(-((tt - 0.35) / 0.105) ** 2) * 0.88
    grain_mod = 0.72 + 0.28 * np.sin(2.0 * np.pi * 42.0 * tt) * np.cos(2.0 * np.pi * 17.0 * tt)
    # Faint dry stone scrape undertone
    stone = _lowpass(rng.standard_normal(len(tt)), 420.0) * 0.24
    x = (mid * 0.78 + grit * 0.46 + stone) * (s1 + s2) * grain_mod
    x *= np.minimum(1.0, tt * 45.0) * np.minimum(1.0, (0.50 - tt) * 30.0)
    return x


def rose_boom() -> np.ndarray:
    rng = np.random.default_rng(903)
    tt = t(1.10)
    # 1. Deep resonant stone boom (118 Hz dropping to 38 Hz)
    f_boom = 82.0 * np.exp(-tt * 6.5) + 38.0
    ph = 2.0 * np.pi * np.cumsum(f_boom) / RATE
    e_boom = (1.0 - np.exp(-tt * 180.0)) * np.exp(-tt * 3.1)
    boom = (np.sin(ph) + 0.42 * np.sin(2.0 * ph + 0.3) + 0.22 * np.sin(3.0 * ph)) * e_boom * 0.95

    # 2. Sharp stone slab impact crack at t = 0..0.12 s
    crack_n = _lowpass(rng.standard_normal(len(tt)), 2200.0)
    e_crack = np.exp(-tt * 38.0)
    crack = (crack_n * 0.85 + np.sin(2.0 * np.pi * 210.0 * tt) * 0.45) * e_crack * 0.72

    # 3. Whooshing white smoke blast swelling out (0.04..1.05 s)
    d_w = np.maximum(0.0, tt - 0.03)
    whoosh_raw = rng.standard_normal(len(tt))
    whoosh_lo = _lowpass(whoosh_raw, 650.0)
    whoosh_hi = _highpass(_lowpass(whoosh_raw, 2400.0), 420.0)
    e_whoosh = (1.0 - np.exp(-d_w * 14.0)) * np.exp(-d_w * 2.6)
    whoosh = (whoosh_lo * 0.70 + whoosh_hi * 0.42) * e_whoosh * 0.85

    x = boom + crack + whoosh
    x *= np.minimum(1.0, (1.10 - tt) * 14.0)
    return x


if __name__ == "__main__":
    write("whistle_call.wav", whistle_call())
    write("sand_brush.wav", sand_brush())
    write("rose_boom.wav", rose_boom())
