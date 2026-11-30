"""Synthesises the sounds of picking a lock (resources/[scavengesurvive]/lockpick/files/*.wav).

The player picks by ear, so each thing a pin can do has its own sound:

    click     the binding pin reaches its shear line: one bright tick
    false     a spool pin catches on its ledge: a duller, lower double tick
    set       a pin stays up: a firm clack with the plug giving a little
    overset   a pin lifted too far jams: a soft thud
    drop      a set pin falls back: a light tick sliding down
    creak     too much tension: the plug straining
    snap      the pick breaks: a sharp crack with a ring
    open      the plug turns: a latch clunk

No sample libraries: oscillators and filtered noise from a fixed seed, so a run rewrites identical files.
Run from the repo root:  python -m tools.make_lockpick_sounds [--out DIR]
"""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np

SR = 22050
DEFAULT_OUT = Path("resources/[scavengesurvive]/lockpick/files")
PEAK = 0.8


def bandpass(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    spectrum = np.fft.rfft(x)
    freq = np.fft.rfftfreq(len(x), 1 / SR)
    spectrum[(freq < lo) | (freq > hi)] = 0
    return np.fft.irfft(spectrum, len(x))


def hit(buf: np.ndarray, at: float, rng: np.random.Generator, tones, grit: float = 0.0, grit_tau: float = 0.004,
        lo: float = 800, hi: float = 9000) -> None:
    """Add one struck sound at `at` seconds: tones = [(hz, tau seconds, amplitude)], plus a burst of noise."""
    start = int(at * SR)
    n = len(buf) - start
    if n <= 0:
        return
    t = np.arange(n) / SR
    seg = np.zeros(n)
    for hz, tau, amp in tones:
        seg += amp * np.sin(2 * np.pi * hz * t) * np.exp(-t / tau)
    if grit:
        seg += grit * bandpass(rng.standard_normal(n), lo, hi) * np.exp(-t / grit_tau)
    edge = int(0.0005 * SR)
    seg[:edge] *= np.linspace(0, 1, edge)
    buf[start:] += seg


def blank(seconds: float) -> np.ndarray:
    return np.zeros(int(round(seconds * SR)))


def click(rng):
    buf = blank(0.09)
    hit(buf, 0.002, rng, [(3900, 0.006, 1.0), (6100, 0.004, 0.5)], grit=0.5, grit_tau=0.002, lo=2500)
    return buf


def false(rng):
    buf = blank(0.16)
    hit(buf, 0.002, rng, [(1700, 0.010, 1.0), (2600, 0.006, 0.4)], grit=0.4, grit_tau=0.004, lo=900, hi=5000)
    hit(buf, 0.045, rng, [(1400, 0.012, 0.6)], grit=0.3, grit_tau=0.004, lo=900, hi=4000)
    return buf


def set_(rng):
    buf = blank(0.22)
    hit(buf, 0.002, rng, [(2400, 0.012, 1.0), (4300, 0.006, 0.5), (620, 0.030, 0.5)], grit=0.6, grit_tau=0.004)
    hit(buf, 0.030, rng, [(900, 0.025, 0.35)], grit=0.2, grit_tau=0.01, lo=300, hi=2500)
    return buf


def overset(rng):
    buf = blank(0.22)
    hit(buf, 0.002, rng, [(310, 0.035, 1.0), (520, 0.020, 0.5)], grit=0.5, grit_tau=0.012, lo=200, hi=1800)
    return buf


def drop(rng):
    buf = blank(0.14)
    hit(buf, 0.002, rng, [(3000, 0.005, 0.7)], grit=0.3, grit_tau=0.002, lo=2000)
    hit(buf, 0.035, rng, [(1900, 0.010, 0.6), (1100, 0.014, 0.4)], grit=0.3, grit_tau=0.004, lo=700, hi=4000)
    return buf


def creak(rng):
    n = int(0.42 * SR)
    t = np.arange(n) / SR
    # stick-slip: a rising rasp in bursts
    rate = 38 + 30 * t / t[-1]
    saw = (np.cumsum(rate) / SR) % 1.0
    body = bandpass(rng.standard_normal(n), 500, 2600) * (saw < 0.35)
    body += 0.3 * np.sin(2 * np.pi * (410 + 160 * t) * t) * (saw < 0.5)
    env = np.minimum(1, t / 0.05) * np.minimum(1, (t[-1] - t) / 0.12)
    return body * env


def snap(rng):
    buf = blank(0.45)
    hit(buf, 0.002, rng, [(5200, 0.004, 1.0), (2900, 0.060, 0.6), (4350, 0.090, 0.35)], grit=1.2, grit_tau=0.003,
        lo=1500)
    hit(buf, 0.060, rng, [(3600, 0.050, 0.25)], grit=0.2, grit_tau=0.004, lo=2500)
    return buf


def open_(rng):
    buf = blank(0.5)
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    scrape = bandpass(rng.standard_normal(n), 700, 3200) * np.minimum(1, t / 0.03) * np.minimum(1, (t[-1] - t) / 0.03)
    buf[:n] += 0.35 * scrape
    hit(buf, 0.17, rng, [(240, 0.050, 1.0), (480, 0.030, 0.6), (1900, 0.012, 0.4)], grit=0.7, grit_tau=0.010, lo=200,
        hi=3500)
    hit(buf, 0.25, rng, [(160, 0.060, 0.4)], grit=0.2, grit_tau=0.02, lo=150, hi=1200)
    return buf


def car_alarm(rng):
    """One loop of a 1990s car alarm: six rising whoops, then six fast two-tone chirps. 3.2 s, loops clean."""
    n = int(3.2 * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    half = n // 2
    # whoops: 800 -> 1700 Hz sweeps
    th = t[:half]
    sweep = (th * 3.75) % 1.0
    freq = 800 + 900 * sweep
    phase = 2 * np.pi * np.cumsum(freq) / SR
    out[:half] = np.sign(np.sin(phase)) * 0.6 + 0.4 * np.sin(phase)
    # chirps: 2.1 kHz / 1.5 kHz alternating
    tc = t[half:] - t[half]
    which = ((tc * 7.5) % 1.0) < 0.5
    freq2 = np.where(which, 2100.0, 1500.0)
    phase2 = 2 * np.pi * np.cumsum(freq2) / SR
    out[half:] = np.sign(np.sin(phase2)) * 0.6 + 0.4 * np.sin(phase2)
    out = bandpass(out, 500, 5200)
    edge = int(0.004 * SR)
    out[:edge] *= np.linspace(0, 1, edge)
    out[-edge:] *= np.linspace(1, 0, edge)
    return out


SOUNDS = {"click": click, "false": false, "set": set_, "overset": overset, "drop": drop, "creak": creak,
          "snap": snap, "open": open_}
GAIN = {"click": 0.55, "false": 0.6, "drop": 0.5, "creak": 0.6}


def write(path: Path, samples: np.ndarray, gain: float) -> None:
    peak = np.max(np.abs(samples)) or 1.0
    data = (samples / peak * PEAK * gain * 32767).astype("<i2")
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(SR)
        out.writeframes(data.tobytes())


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for index, (name, make) in enumerate(SOUNDS.items()):
        rng = np.random.default_rng(20261130 + index)
        write(args.out / f"{name}.wav", make(rng), GAIN.get(name, 1.0))
        print(f"{name}.wav")
    # the car alarm belongs to the vehicles resource
    alarm_out = args.out.parent.parent / "vehicles" / "files"
    write(alarm_out / "car_alarm.wav", car_alarm(np.random.default_rng(20261201)), 0.9)
    print("vehicles/files/car_alarm.wav")


if __name__ == "__main__":
    main()
