"""Builds every sound effect in assets/sfx/ from CC0 recordings (sources/) and simple synthesis.

Usage: python tools/audio/build_sfx.py [name ...]    (needs numpy, scipy and ffmpeg)

Each recipe returns stereo samples. `master` then rounds off harsh highs, adds the shared hall and
sets the loudness, so a new sound sits in the mix by picking a level next to its neighbours.
"""

import subprocess
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt, sosfiltfilt

RATE = 44100
HERE = Path(__file__).parent
OUT = HERE.parents[1] / "assets" / "sfx"
PEAK = 10 ** (-3 / 20)
rng = np.random.default_rng()

# D, E, F#, A, B: sits with the battle music's B minor and never clashes with itself.
D4, E4, FS4, A4, B4 = 293.66, 329.63, 369.99, 440.0, 493.88
D5, E5, FS5, A5, B5, D6 = 2 * D4, 2 * E4, 2 * FS4, 2 * A4, 2 * B4, 4 * D4


def times(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def stereo(mono, pan=0.0):
    """Pan runs from -1 (left) to 1 (right), as a number or one value per sample."""
    angle = (np.asarray(pan) + 1) * np.pi / 4
    return np.stack([mono * np.cos(angle), mono * np.sin(angle)], axis=1) * np.sqrt(2)


def band(audio, low=None, high=None, order=2):
    if low:
        audio = sosfilt(butter(order, low, "high", fs=RATE, output="sos"), audio, axis=0)
    if high:
        audio = sosfilt(butter(order, high, "low", fs=RATE, output="sos"), audio, axis=0)
    return audio


def unit(audio):
    return audio / max(np.abs(audio).max(), 1e-9)


def mix(*layers):
    """Sums (gain, start seconds, audio) layers. Each is peak-normalised first."""
    size = max(int(start * RATE) + len(audio) for _, start, audio in layers)
    out = np.zeros((size, 2))
    for gain, start, audio in layers:
        audio = stereo(audio) if audio.ndim == 1 else audio
        at = int(start * RATE)
        out[at : at + len(audio)] += gain * unit(audio)
    return out


def rec(name, length=None, speed=1.0, low=None, high=None, reverse=False):
    """A source recording, trimmed to its first audible moment."""
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(HERE / "sources" / f"{name}.ogg")]
        + ["-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"],
        capture_output=True,
        check=True,
    ).stdout
    audio = np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)
    loud = np.abs(audio).max(axis=1)
    audio = audio[np.argmax(loud > loud.max() * 0.03) :]
    if speed != 1.0:
        at = np.arange(0, len(audio) - 1, speed)
        audio = np.stack([np.interp(at, np.arange(len(audio)), audio[:, c]) for c in (0, 1)], 1)
    if length:
        audio = audio[: int(length * RATE)].copy()
        fade = min(len(audio), int(length * RATE * 0.5))
        audio[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade))[:, None] ** 2
    return band(audio[::-1] if reverse else audio, low, high)


def bell(freq, decay=0.6, pan=0.0, attack=0.006):
    """A soft celesta-like note: few overtones, and the high ones die first."""
    t = times(decay * 3)
    note = sum(
        gain * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * speed / decay)
        for ratio, gain, speed in ((1, 1, 2.2), (2.0, 0.28, 4), (3.01, 0.10, 7), (4.2, 0.04, 11))
    )
    return stereo(note * np.minimum(1, t / attack), pan)


def notes(freqs, gap, decay=0.6, gain=1.0):
    """Bells one after another, spread gently across the stereo field."""
    return mix(
        *(
            (gain * (0.85 + 0.15 * (i % 2)), i * gap, bell(f, decay, 0.35 * (-1) ** i))
            for i, f in enumerate(freqs)
        )
    )


def pad(freqs, length, attack=0.15):
    """A soft held chord with a slow shimmer."""
    t = times(length)
    out = np.zeros((len(t), 2))
    for i, f in enumerate(freqs):
        for detune, pan in ((0.997, -0.6), (1.003, 0.6)):
            tone = np.sin(2 * np.pi * f * detune * t + i) + 0.2 * np.sin(4 * np.pi * f * t)
            out += stereo(tone, pan)
    env = np.minimum(1, t / attack) * np.cos(np.clip(t / length, 0, 1) * np.pi / 2) ** 1.5
    return out * env[:, None]


def air(length, start, end, peak=0.35, sweep=0.0, width=0.7):
    """An airy whoosh: noise through a band that glides from `start` to `end` Hz."""
    t = times(length)
    noise = rng.standard_normal(len(t))
    centers = np.geomspace(start, end, 12)
    out = np.zeros(len(t))
    x = t / length
    for i, center in enumerate(centers):
        weight = np.maximum(0, 1 - np.abs(x * 11 - i))
        sos = butter(2, [center * (1 - width / 2), center * (1 + width / 2)], "band", fs=RATE, output="sos")
        out += sosfiltfilt(sos, noise) * weight
    env = np.where(x < peak, (x / peak) ** 1.8, np.maximum(0, (1 - x) / (1 - peak)) ** 1.8)
    return stereo(out * env, np.linspace(-sweep, sweep, len(t)))


def thud(freq=95, length=0.28, drop=0.5):
    """A muted low bump whose pitch falls."""
    t = times(length)
    pitch = freq * (drop + (1 - drop) * np.exp(-t * 22))
    env = np.minimum(1, t / 0.004) * np.exp(-t * 5 / length)
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * env


def sparkle(count, length, low=0, decay=0.25):
    """A scatter of tiny quiet bells."""
    scale = [D5, E5, FS5, A5, B5, D6, 2 * E5, 2 * FS5][low:]
    starts = np.sort(rng.uniform(0, length, count))
    return mix(
        *(
            (rng.uniform(0.3, 1), s, bell(rng.choice(scale), decay, rng.uniform(-0.8, 0.8)))
            for s in starts
        )
    )


def hall(audio, amount, seconds):
    t = times(seconds)
    tail = rng.standard_normal((len(t), 2)) * np.exp(-6.9 * t / seconds)[:, None]
    tail = band(tail, 250, 3200)
    tail[: int(0.012 * RATE)] = 0
    tail /= np.sqrt((tail**2).sum(axis=0))
    padded = np.concatenate([audio, np.zeros((len(t), 2))])
    wet = np.stack([fftconvolve(padded[:, c], tail[:, c])[: len(padded)] for c in (0, 1)], 1)
    return padded + amount * wet


def loudness(audio):
    """The loudest 200 ms, K-weighted like LUFS so it follows the ear, not the peak meter."""
    shelf = audio + 0.58 * band(audio, 1700)
    weighted = band(shelf, 60)
    power = (weighted**2).sum(axis=1)
    window = int(0.2 * RATE)
    padded = np.concatenate([np.zeros(window), power, np.zeros(window)])
    total = np.cumsum(padded)
    return -0.69 + 10 * np.log10((total[window:] - total[:-window]).max() / window + 1e-12)


def master(audio, level, room=0.25, tail=0.9, top=7500):
    audio = hall(band(audio, 45, top), room, tail)
    ramp = int(0.003 * RATE)
    audio[:ramp] *= np.linspace(0, 1, ramp)[:, None]
    # Repeated, because the limiter takes a little loudness back.
    for _ in range(6):
        audio = audio * 10 ** ((level - loudness(audio)) / 20)
        over = np.abs(audio) > PEAK * 0.7
        knee = PEAK * 0.7
        soft = np.sign(audio) * (knee + (PEAK - knee) * np.tanh((np.abs(audio) - knee) / (PEAK - knee)))
        audio = np.where(over, soft, audio)
    heard = np.nonzero(np.abs(audio).max(axis=1) > 10 ** (-60 / 20))[0]
    audio = audio[: heard[-1] + 1]
    fade = min(len(audio), int(0.05 * RATE))
    audio[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return audio


# Casts swell for 0.2 s, release as the projectile leaves, and trail off while it flies.
def cast_fire():
    return mix(
        (0.5, 0.0, air(0.3, 250, 900, 0.8)),
        (0.9, 0.16, rec("fire_7", 0.65, 0.9, high=5000)),
        (0.7, 0.17, rec("fire_4", 0.7, 0.75, low=120, high=2600)),
        (0.8, 0.16, air(0.5, 2200, 500, 0.2, 0.3)),
        (0.4, 0.17, thud(110, 0.3)),
    )


def cast_water():
    return mix(
        (0.5, 0.0, rec("bubble_1", 0.35, high=2500)),
        (0.8, 0.16, rec("wave_1", 0.7, 1.4, high=2800)),
        (0.45, 0.18, rec("splash_4", 0.5, 0.9, high=2600)),
        (0.6, 0.16, air(0.5, 800, 2200, 0.3, 0.3)),
        (0.3, 0.17, notes([A4, D5], 0.07, 0.35)),
    )


def cast_nature():
    return mix(
        (0.45, 0.0, rec("creak", 0.3, 0.8, high=1800)),
        (0.6, 0.12, rec("leaves", 0.6, 0.8, high=3400)),
        (0.8, 0.14, rec("wind", 0.7, 1.3, high=2200)),
        (0.7, 0.16, air(0.5, 800, 1900, 0.25, 0.3)),
        (0.3, 0.17, notes([E4, B4], 0.06, 0.4)),
    )


def cast_light():
    return mix(
        (0.45, 0.0, pad([D5, A5], 0.6, 0.2)),
        (0.6, 0.16, notes([D5, A5, D6], 0.045, 0.45)),
        (0.3, 0.18, sparkle(7, 0.35, 3, 0.2)),
        (0.5, 0.14, air(0.5, 700, 2200, 0.3, 0.3)),
    )


def cast_dark():
    return mix(
        (0.7, 0.0, rec("teleport", 0.45, 0.9, high=1400, reverse=True)),
        (0.6, 0.15, rec("ghost", 0.7, 0.8, high=2600)),
        (0.8, 0.16, air(0.55, 1500, 300, 0.2, 0.3)),
        (0.45, 0.0, pad([D4 / 2, A4 / 2, D4 * 1.189], 0.8, 0.2)),
    )


# Layers added on top of a cast, one per way a skill travels.
def travel_storm():
    return mix(
        (0.8, 0.0, rec("rumble", 1.0, 0.9, high=500)),
        (0.8, 0.1, air(0.8, 300, 1700, 0.7, 0.8)),
    )


def travel_barrage():
    zips = [(0.9 - 0.1 * i, 0.22 + i * 0.09, air(0.2, 900 + 120 * i, 420, 0.25, 0.5 * (-1) ** i)) for i in range(4)]
    return mix(*zips)


def travel_column():
    return mix(
        (0.9, 0.2, air(0.5, 350, 1100, 0.45, 0.9)),
        (0.5, 0.2, rec("swosh_24", 0.6, 0.9, low=150, high=2500)),
    )


def travel_execute():
    return mix(
        (0.7, 0.0, air(0.6, 180, 1200, 0.92)),
        (0.7, 0.1, rec("swosh_29", 0.5, 0.8, low=120, high=2200, reverse=True)),
        (0.4, 0.55, thud(80, 0.35)),
    )


def cast_ward():
    return mix(
        (0.5, 0.0, pad([D4, A4, E5], 0.9, 0.25)),
        (0.45, 0.12, notes([A4, D5, E5], 0.07, 0.5)),
        (0.35, 0.05, air(0.6, 400, 1400, 0.5, 0.4)),
    )


def impact_fire():
    return mix(
        (0.7, 0.0, thud(105, 0.35)),
        (0.7, 0.0, rec("boom_dull", 0.3, 0.9, high=2200)),
        (0.7, 0.01, rec("fire_6", 0.7, 0.8, high=2800)),
        (0.4, 0.0, rec("flame", 0.4, high=2500)),
    )


def impact_water():
    return mix(
        (0.5, 0.0, thud(120, 0.25)),
        (0.9, 0.0, rec("splash_4", 0.7, 0.9, high=3000)),
        (0.4, 0.03, rec("splash_2", 0.4, 0.8, high=3000)),
        (0.3, 0.08, rec("bubble_1", 0.4, 1.2, high=2500)),
    )


def impact_nature():
    return mix(
        (0.8, 0.0, thud(100, 0.28)),
        (0.7, 0.0, rec("punch_3", 0.3, high=1500)),
        (0.6, 0.01, rec("leaves", 0.5, 1.0, high=3200)),
        (0.35, 0.0, rec("creak", 0.25, 1.1, high=2000)),
    )


def impact_light():
    return mix(
        (0.7, 0.0, thud(130, 0.22)),
        (0.7, 0.0, notes([D5, FS5, A5], 0.012, 0.5)),
        (0.3, 0.04, sparkle(8, 0.3, 3, 0.2)),
        (0.4, 0.0, air(0.35, 1800, 700, 0.08)),
    )


def impact_dark():
    return mix(
        (1.0, 0.0, thud(75, 0.45, 0.45)),
        (0.6, 0.0, rec("boom_dull", 0.3, 0.6, high=1200)),
        (0.5, 0.03, rec("ghost", 0.6, 0.65, high=1200)),
        (0.65, 0.0, air(0.45, 1500, 300, 0.08)),
    )


def slash(source, start):
    return lambda: mix(
        (0.8, 0.0, rec(source, 0.35, low=250, high=4500)),
        (0.7, 0.02, air(0.24, start * 2, start * 0.8, 0.4, 0.4)),
    )


def hit(source, speed, freq):
    return lambda: mix(
        (0.9, 0.0, rec(source, 0.22, speed, low=60, high=1900)),
        (0.7, 0.0, thud(freq, 0.18)),
        (0.4, 0.0, rec(source, 0.12, speed * 1.7, low=500, high=4500)),
        (0.35, 0.0, air(0.12, 2600, 1100, 0.06)),
    )


def crit():
    return mix(
        (1.0, 0.0, thud(85, 0.45, 0.45)),
        (0.7, 0.0, rec("punch_2", 0.35, 0.85, high=1800)),
        (0.5, 0.0, rec("punch_3", 0.15, 1.7, low=500, high=4500)),
        (0.5, 0.0, rec("boom_far", 0.9, 1.1, high=2000)),
        (0.45, 0.01, notes([A4, E5, A5], 0.02, 0.4)),
        (0.6, 0.0, air(0.4, 2800, 600, 0.05)),
    )


def burn():
    return mix((0.8, 0.0, rec("flame", 0.4, 1.3, high=4000)), (0.7, 0.0, air(0.3, 2000, 900, 0.2)))


def heal():
    return mix(
        (0.7, 0.0, notes([D5, FS5, A5], 0.075, 0.5)),
        (0.4, 0.0, pad([D4, A4], 0.7, 0.12)),
        (0.12, 0.15, sparkle(5, 0.3, 4, 0.2)),
    )


def buff():
    return mix(
        (0.7, 0.0, notes([A4, E5], 0.07, 0.35)),
        (0.4, 0.0, air(0.35, 450, 1300, 0.6)),
    )


def debuff():
    return mix(
        (0.7, 0.0, notes([E4, D4 * 0.7937], 0.09, 0.35)),
        (0.5, 0.0, air(0.4, 900, 260, 0.25)),
    )


def resist():
    return mix((0.6, 0.0, rec("glass", 0.13, 0.7, high=2600)), (0.6, 0.0, bell(A4, 0.2)))


def miss():
    return mix((0.8, 0.0, air(0.28, 900, 2200, 0.45, 0.6)), (0.5, 0.0, rec("swosh_16", 0.35, low=200, high=2200)))


def death():
    return mix(
        (0.8, 0.0, rec("cloth", 0.4, 0.9, high=3500)),
        (0.7, 0.02, thud(70, 0.4)),
        (0.45, 0.05, rec("ghost", 0.9, 0.8, high=1600)),
        (0.5, 0.05, notes([B4, FS4, D4], 0.1, 0.45)),
    )


def domain():
    return mix(
        (0.8, 0.0, rec("rumble", 1.5, 0.8, high=400)),
        (0.7, 0.0, pad([D4 / 2, A4 / 2, D4, E4], 1.8, 0.5)),
        (0.7, 0.0, air(1.1, 300, 1800, 0.5, 0.9)),
        (0.35, 0.45, notes([D4, A4, E5], 0.1, 0.8)),
    )


def beast():
    return mix(
        (0.7, 0.0, rec("teleport", 0.8, 1.0, high=1600)),
        (0.6, 0.25, thud(85, 0.35)),
        (0.45, 0.22, notes([D4, A4, D5], 0.05, 0.5)),
    )


def order():
    return mix(
        (0.7, 0.0, notes([D4, A4, D5], 0.05, 0.6)),
        (0.5, 0.0, thud(95, 0.3)),
        (0.4, 0.0, air(0.45, 400, 1200, 0.4)),
    )


def passive():
    return mix((0.7, 0.0, notes([FS4, B4], 0.06, 0.4)), (0.3, 0.0, air(0.3, 600, 1200, 0.4)))


def signature():
    return mix(
        (0.7, 0.0, air(0.55, 250, 1500, 0.8, 0.9)),
        (0.8, 0.4, thud(80, 0.5)),
        (0.5, 0.38, notes([D4, A4, D5, FS5], 0.025, 0.9)),
        (0.4, 0.0, pad([D4 / 2, D4, A4], 1.3, 0.4)),
    )


def finish():
    return mix(
        (1.0, 0.0, thud(65, 0.8, 0.45)),
        (0.7, 0.0, rec("boom_far", 1.8, 0.9, high=2000)),
        (0.5, 0.05, sparkle(14, 0.8, 1, 0.4)),
        (0.7, 0.0, air(1.0, 2600, 400, 0.06, 0.6)),
    )


def click():
    return mix((0.8, 0.0, rec("drop", 0.1, high=1600)), (0.4, 0.0, bell(D5, 0.07)))


def place():
    return mix((0.9, 0.0, thud(120, 0.2)), (0.7, 0.0, rec("drop", 0.12, high=1200)))


def upgrade():
    return mix((0.7, 0.0, notes([D5, E5, A5], 0.07, 0.5)), (0.4, 0.0, air(0.4, 400, 1400, 0.7)))


def reward():
    return mix(
        (0.35, 0.0, rec("coins", 0.5, 0.8, high=3200)),
        (0.7, 0.04, notes([A4, D5, FS5, A5], 0.06, 0.5)),
    )


def summon():
    return mix(
        (0.6, 0.0, rec("slide", 0.5, 0.85, high=2400)),
        (0.6, 0.05, air(0.6, 300, 1300, 0.6, 0.5)),
        (0.6, 0.35, notes([D5, A5], 0.07, 0.6)),
        (0.4, 0.0, pad([D4, A4], 1.0, 0.35)),
    )


def summon_legendary():
    return mix(
        (0.6, 0.0, air(0.8, 200, 1600, 0.85, 0.8)),
        (0.7, 0.6, thud(75, 0.6)),
        (0.7, 0.6, notes([D4, A4, D5, FS5, A5, D6], 0.075, 1.0)),
        (0.6, 0.45, pad([D4 / 2, D4, FS4, A4], 2.2, 0.3)),
        (0.2, 0.9, sparkle(14, 1.1, 3, 0.35)),
    )


def victory():
    return mix(
        (0.7, 0.0, notes([D4, FS4, A4, D5], 0.13, 0.9)),
        (0.7, 0.42, notes([D5, FS5, A5], 0.01, 1.1)),
        (0.6, 0.35, pad([D4 / 2, D4, FS4, A4], 2.0, 0.2)),
        (0.4, 0.4, thud(80, 0.5)),
    )


def defeat():
    return mix(
        (0.7, 0.0, notes([A4, FS4, E4, B4 / 2], 0.24, 0.9)),
        (0.6, 0.1, pad([B4 / 4, B4 / 2, D4], 2.0, 0.4)),
    )


# name: (recipe, loudness, extra `master` settings). Loudness is the mix: a louder number is
# nearer. Frequent sounds sit low, rare moments sit high.
BIG = {"room": 0.4, "tail": 1.5}
SOUNDS = {
    "cast_fire": (cast_fire, -21, {}),
    "cast_water": (cast_water, -21, {}),
    "cast_nature": (cast_nature, -21, {}),
    "cast_light": (cast_light, -22, {}),
    "cast_dark": (cast_dark, -21, {}),
    "cast_ward": (cast_ward, -22, {}),
    "travel_storm": (travel_storm, -23, {}),
    "travel_barrage": (travel_barrage, -24, {}),
    "travel_column": (travel_column, -24, {}),
    "travel_execute": (travel_execute, -23, {}),
    "impact_fire": (impact_fire, -18, {}),
    "impact_water": (impact_water, -18, {}),
    "impact_nature": (impact_nature, -18, {}),
    "impact_light": (impact_light, -19, {}),
    "impact_dark": (impact_dark, -18, {}),
    "slash_1": (slash("swosh_15", 1300), -25, {"room": 0.12, "tail": 0.6}),
    "slash_2": (slash("swosh_16", 1100), -25, {"room": 0.12, "tail": 0.6}),
    "slash_3": (slash("swish_9", 1500), -25, {"room": 0.12, "tail": 0.6}),
    "hit_1": (hit("punch_2", 1.0, 105), -21, {"room": 0.12, "tail": 0.6}),
    "hit_2": (hit("punch_3", 1.05, 95), -21, {"room": 0.12, "tail": 0.6}),
    "hit_3": (hit("leather", 0.8, 115), -21, {"room": 0.12, "tail": 0.6}),
    "crit": (crit, -16, {}),
    "burn": (burn, -26, {}),
    "heal": (heal, -23, {}),
    "buff": (buff, -25, {}),
    "debuff": (debuff, -25, {}),
    "resist": (resist, -27, {}),
    "miss": (miss, -26, {}),
    "death": (death, -20, {}),
    "domain": (domain, -18, BIG),
    "beast": (beast, -20, {}),
    "order": (order, -20, {}),
    "passive": (passive, -26, {}),
    "signature": (signature, -17, BIG),
    "finish": (finish, -15, BIG),
    "click": (click, -29, {"room": 0.08, "tail": 0.4}),
    "place": (place, -26, {"room": 0.1, "tail": 0.4}),
    "upgrade": (upgrade, -22, {}),
    "reward": (reward, -21, {}),
    "summon": (summon, -20, {}),
    "summon_legendary": (summon_legendary, -17, BIG),
    "victory": (victory, -18, BIG),
    "defeat": (defeat, -20, BIG),
}


def build(name):
    global rng
    rng = np.random.default_rng(zlib.crc32(name.encode()))  # the same noise on every build
    recipe, level, settings = SOUNDS[name]
    audio = master(recipe(), level, **settings)
    assert np.isfinite(audio).all() and abs(loudness(audio) - level) < 1.5, name
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-"]
        + ["-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.ogg")],
        input=audio.astype(np.float32).tobytes(),
        check=True,
    )
    freqs = np.fft.rfftfreq(len(audio), 1 / RATE)
    power = (np.abs(np.fft.rfft(audio, axis=0)) ** 2).sum(axis=1)
    harsh = 100 * power[(freqs > 2500) & (freqs < 6000)].sum() / power.sum()
    return (
        f"{name:17} {len(audio) / RATE:4.1f}s {loudness(audio):6.1f} LUFS"
        f" peak {20 * np.log10(np.abs(audio).max()):5.1f}"
        f" small-speaker {loudness(band(audio, 300, order=4)) - loudness(audio):5.1f}"
        f" harsh {harsh:4.1f}%"
    )


def main():
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(build, sys.argv[1:] or SOUNDS):
            print(line)


if __name__ == "__main__":
    main()
