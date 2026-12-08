"""Puzzle #8 ("The photo") phone, camera, van charger & hidden button sounds, made here (no samples).

  camera_shutter.wav     crisp mechanical shutter click + faint capacitor tick
  phone_dead.wav         short descending two-tone low-battery chime
  charger_plug.wav       crisp plug-in click + gentle confirmation chime
  stone_button_click.wav deep heavy buried stone mechanical clunk + sand shift
  sea_rumble_far.wav     subtle distant low sea/earth rumble foreshadowing

Run: python tools/gen/photo_sounds.py  (writes FindingNaresh/audio/)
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


def camera_shutter() -> np.ndarray:
    rng = np.random.default_rng(801)
    tt = t(0.24)
    x = np.zeros_like(tt)
    # First mechanical shutter leaf click (sharp damped noise + mid resonance)
    n1 = rng.standard_normal(len(tt))
    e1 = np.exp(-tt * 220.0)
    c1 = (n1 * 0.85 + np.sin(2 * np.pi * 2400.0 * tt) * 0.35 + np.sin(2 * np.pi * 980.0 * tt) * 0.45) * e1
    # Second curtain snap ~38 ms later
    d2 = tt - 0.038
    on2 = d2 >= 0.0
    d2c = np.where(on2, d2, 0.0)
    n2 = rng.standard_normal(len(tt))
    e2 = np.where(on2, np.exp(-d2c * 260.0), 0.0)
    c2 = (n2 * 0.65 + np.sin(2 * np.pi * 3100.0 * d2c) * 0.30 + np.sin(2 * np.pi * 1250.0 * d2c) * 0.35) * e2
    # Subtle capacitor recharge tick/whine from 0.08 s to 0.22 s
    d3 = tt - 0.08
    on3 = d3 >= 0.0
    d3c = np.where(on3, d3, 0.0)
    freq3 = 2800.0 + d3c * 6500.0
    ph3 = 2 * np.pi * np.cumsum(np.where(on3, freq3, 0.0)) / RATE
    e3 = np.where(on3, (1.0 - np.exp(-d3c * 60.0)) * np.exp(-d3c * 18.0), 0.0)
    cap = np.sin(ph3) * e3 * 0.09
    x = c1 + c2 * 0.82 + cap
    # Smooth fade-out at end
    x *= np.minimum(1.0, (0.24 - tt) * 50.0)
    return x


def phone_dead() -> np.ndarray:
    tt = t(0.46)
    x = np.zeros_like(tt)
    # Tone 1: 660 Hz (0.00 .. 0.18 s)
    e1 = np.where(tt < 0.19, (1.0 - np.exp(-tt * 140.0)) * np.exp(-tt * 11.0), 0.0)
    s1 = (np.sin(2 * np.pi * 660.0 * tt) + 0.18 * np.sin(2 * np.pi * 1320.0 * tt)) * e1
    # Tone 2: 440 Hz descending slightly to 392 Hz (0.17 .. 0.44 s)
    d2 = tt - 0.17
    on2 = d2 >= 0.0
    d2c = np.where(on2, d2, 0.0)
    f2 = 440.0 - 45.0 * np.minimum(1.0, d2c / 0.25)
    ph2 = 2 * np.pi * np.cumsum(np.where(on2, f2, 0.0)) / RATE
    e2 = np.where(on2, (1.0 - np.exp(-d2c * 140.0)) * np.exp(-d2c * 9.5), 0.0)
    s2 = (np.sin(ph2) + 0.15 * np.sin(2.0 * ph2)) * e2
    x = s1 * 0.78 + s2 * 0.90
    x *= np.minimum(1.0, (0.46 - tt) * 40.0)
    return x


def charger_plug() -> np.ndarray:
    rng = np.random.default_rng(802)
    tt = t(0.36)
    # Crisp plastic/metal USB socket click at t = 0
    click = (rng.standard_normal(len(tt)) * 0.7 + np.sin(2 * np.pi * 1800.0 * tt) * 0.5) * np.exp(-tt * 280.0)
    # Gentle rising two-note chime (C5 -> G5: 523 Hz -> 784 Hz)
    d1 = tt - 0.045
    on1 = d1 >= 0.0
    d1c = np.where(on1, d1, 0.0)
    e1 = np.where(on1, (1.0 - np.exp(-d1c * 160.0)) * np.exp(-d1c * 16.0), 0.0)
    t1 = np.sin(2 * np.pi * 523.25 * d1c) * e1 * 0.55

    d2 = tt - 0.13
    on2 = d2 >= 0.0
    d2c = np.where(on2, d2, 0.0)
    e2 = np.where(on2, (1.0 - np.exp(-d2c * 160.0)) * np.exp(-d2c * 11.0), 0.0)
    t2 = (np.sin(2 * np.pi * 783.99 * d2c) + 0.15 * np.sin(2 * np.pi * 1567.98 * d2c)) * e2 * 0.65

    x = click * 0.85 + t1 + t2
    x *= np.minimum(1.0, (0.36 - tt) * 40.0)
    return x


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


def stone_button_click() -> np.ndarray:
    rng = np.random.default_rng(803)
    tt = t(0.78)
    # 1. Brief sand crunch/shift right as the buried plate gives way (0.00..0.14 s)
    grit = _lowpass(rng.standard_normal(len(tt)), 950.0)
    e_grit = np.exp(-tt * 14.0) * (1.0 - np.exp(-tt * 90.0))
    sand = grit * e_grit * 0.28

    # 2. Heavy stone-on-stone mechanical drop/clunk at t = 0.04 s
    d1 = tt - 0.04
    on1 = d1 >= 0.0
    d1c = np.where(on1, d1, 0.0)
    f_thump = 115.0 * np.exp(-d1c * 8.0) + 52.0
    ph1 = 2 * np.pi * np.cumsum(np.where(on1, f_thump, 0.0)) / RATE
    e1 = np.where(on1, (1.0 - np.exp(-d1c * 320.0)) * np.exp(-d1c * 9.0), 0.0)
    thump = (np.sin(ph1) + 0.45 * np.sin(2.0 * ph1 + 0.4)) * e1 * 0.95

    # 3. Sharp stone latch click transient at t = 0.055 s
    d2 = tt - 0.055
    on2 = d2 >= 0.0
    d2c = np.where(on2, d2, 0.0)
    n2 = _lowpass(rng.standard_normal(len(tt)), 1800.0)
    e2 = np.where(on2, np.exp(-d2c * 65.0), 0.0)
    latch = (n2 * 0.8 + np.sin(2 * np.pi * 340.0 * d2c) * 0.55 + np.sin(2 * np.pi * 620.0 * d2c) * 0.30) * e2 * 0.85

    # 4. Second settled stone lock thud at t = 0.16 s + deep subterranean resonance tail
    d3 = tt - 0.16
    on3 = d3 >= 0.0
    d3c = np.where(on3, d3, 0.0)
    e3 = np.where(on3, (1.0 - np.exp(-d3c * 180.0)) * np.exp(-d3c * 5.2), 0.0)
    lock = (np.sin(2 * np.pi * 68.0 * d3c) * 0.7 + np.sin(2 * np.pi * 134.0 * d3c) * 0.25) * e3 * 0.72

    x = sand + thump + latch + lock
    x *= np.minimum(1.0, (0.78 - tt) * 20.0)
    return x


def sea_rumble_far() -> np.ndarray:
    rng = np.random.default_rng(804)
    tt = t(1.85)
    # Very low, distant rolling sea/earth rumble (double-filtered noise + gentle 52 Hz swell)
    noise = rng.standard_normal(len(tt))
    low = _lowpass(_lowpass(noise, 110.0), 85.0)
    low = low / (np.max(np.abs(low)) + 1e-9)
    swell = np.sin(2 * np.pi * 48.0 * tt) * 0.22 + np.sin(2 * np.pi * 71.0 * tt + 0.8) * 0.14
    mod = 0.65 + 0.35 * np.sin(2 * np.pi * 0.75 * tt - 0.6)
    env = (1.0 - np.exp(-tt * 3.8)) * np.exp(-np.maximum(0.0, tt - 0.45) * 2.1)
    x = (low * 0.75 + swell) * mod * env
    x *= np.minimum(1.0, (1.85 - tt) * 12.0)
    return x


if __name__ == "__main__":
    write("camera_shutter.wav", camera_shutter())
    write("phone_dead.wav", phone_dead())
    write("charger_plug.wav", charger_plug())
    write("stone_button_click.wav", stone_button_click())
    write("sea_rumble_far.wav", sea_rumble_far())
