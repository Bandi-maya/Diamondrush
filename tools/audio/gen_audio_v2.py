#!/usr/bin/env python3
"""v2 additions: Greywald Keep music, looping world ambience and chest/new-mechanic SFX.
Synthesised from scratch (numpy) with the same toolkit as gen_audio.py - all original."""
import os
import numpy as np
import gen_audio as G

SR = G.SR
rng = np.random.default_rng(23)


def lp(x, k):
    # one-pole low-pass
    return G.lowpass(np.asarray(x, dtype=np.float64), k)


def hp(x, k):
    return x - lp(x, k)


def loopify(x, fade=1.0):
    """Crossfade the tail into the head so the clip loops seamlessly."""
    n = int(SR * fade)
    head, body, tail = x[:n], x[n:-n], x[-n:]
    w = np.linspace(0, 1, n)
    return np.concatenate([tail * (1 - w) + head * w, body])


def chirp(f0, f1, dur, amp=1.0):
    t = G.t_axis(dur)
    f = np.linspace(f0, f1, len(t))
    ph = np.cumsum(f) / SR
    return np.sin(2 * np.pi * ph) * np.sin(np.pi * t / dur) ** 2 * amp


def place(buf, sig, at):
    i = int(at * SR)
    j = min(len(buf), i + len(sig))
    if i < len(buf):
        buf[i:j] += sig[: j - i]


def ambience():
    out = os.path.join(G.ROOT, "ambient")
    D = 14.0
    N = int(SR * D)
    A = {}
    # jungle: warm rustle + insects + occasional bird calls
    x = lp(rng.uniform(-1, 1, N), 0.02) * 0.6
    x += hp(rng.uniform(-1, 1, N), 0.5) * 0.03 * (0.6 + 0.4 * np.sin(2 * np.pi * 7.3 * np.arange(N) / SR))
    for k in range(9):
        t0 = rng.uniform(0.5, D - 1.5)
        f = rng.uniform(1800, 3200)
        for r in range(rng.integers(2, 5)):
            place(x, chirp(f, f * 1.25, 0.09, 0.25), t0 + r * 0.13)
    A["jungle"] = x
    # castle: low wind + water drips in stone
    x = lp(rng.uniform(-1, 1, N), 0.008) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.11 * np.arange(N) / SR)) * 1.4
    for k in range(12):
        t0 = rng.uniform(0.3, D - 0.6)
        d = G.sine(rng.uniform(900, 1500), 0.12) * np.exp(-np.linspace(0, 9, int(SR * 0.12)))
        place(x, G.delay(np.pad(d, (0, int(SR * 0.5))), 120, 0.35, 0.4) * 0.35, t0)
    A["castle"] = x
    # frost: howling wind (band-limited noise with slow sweeps)
    n = rng.uniform(-1, 1, N)
    x = lp(n, 0.03) - lp(n, 0.004)
    x *= 0.6 + 0.4 * np.sin(2 * np.pi * 0.07 * np.arange(N) / SR + 1.0)
    x += 0.15 * np.sin(2 * np.pi * (420 + 60 * np.sin(2 * np.pi * 0.05 * np.arange(N) / SR)) * np.arange(N) / SR) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.09 * np.arange(N) / SR))
    A["frost"] = x
    # desert: dry gusts + sand hiss
    n = rng.uniform(-1, 1, N)
    x = lp(n, 0.015) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 0.06 * np.arange(N) / SR))) + hp(n, 0.6) * 0.02
    A["desert"] = x
    # volcano: deep rumble + crackles
    x = lp(rng.uniform(-1, 1, N), 0.003) * 3.0
    for k in range(60):
        t0 = rng.uniform(0, D - 0.05)
        c = rng.uniform(-1, 1, int(SR * 0.01)) * np.exp(-np.linspace(0, 6, int(SR * 0.01)))
        place(x, c * rng.uniform(0.1, 0.4), t0)
    A["volcano"] = x
    # abyss: muffled water + bubbles
    x = lp(rng.uniform(-1, 1, N), 0.006) * 1.6
    for k in range(18):
        t0 = rng.uniform(0.2, D - 0.4)
        place(x, chirp(rng.uniform(300, 500), rng.uniform(700, 1100), 0.06, 0.3), t0)
    A["abyss"] = x
    for k, v in A.items():
        G.write(os.path.join(out, k), loopify(v), 0.55)
    return list(A)


def sfx():
    out = os.path.join(G.ROOT, "sfx")
    S = {}
    # wooden creak (lid) + coin shimmer
    creak = G.sweep(140, 95, 0.35, "square", 0.15) * 0.35 * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 38 * G.t_axis(0.35))))
    creak = lp(creak, 0.25) * G.env(len(creak), 0.01, 0.1, 0.7, 0.1)
    shimmer = G.cat(*(G.square(G.note_hz(n), 0.06, 0.25) for n in ("E6", "G6", "B6", "E7", "G7")))
    shimmer = G.delay(shimmer * G.env(len(shimmer), 0.001, 0.1, 0.6, 0.12), 90, 0.4, 0.4)
    S["chest_open"] = G.cat(creak, shimmer * 0.8)
    fan = G.cat(*(G.triangle(G.note_hz(n), 0.09) for n in ("C5", "G5", "C6", "E6", "G6", "C7")))
    S["chest_rare"] = G.cat(creak, G.delay(fan * G.env(len(fan), 0.002, 0.2, 0.7, 0.2), 140, 0.45, 0.45))
    mystic = sum(G.sine(G.note_hz(n), 1.0) for n in ("D5", "A5", "E6")) * G.env(int(SR * 1.0), 0.15, 0.3, 0.6, 0.4)
    S["chest_secret"] = G.cat(creak, G.delay(mystic, 180, 0.45, 0.5))
    x = lp(rng.uniform(-1, 1, int(SR * 0.4)), 0.35) + G.sweep(220, 60, 0.4, "square", 0.3) * 0.4
    S["smash"] = x * G.env(len(x), 0.001, 0.12, 0.35, 0.2)
    x = lp(rng.uniform(-1, 1, int(SR * 0.45)), 0.05) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * G.t_axis(0.45)))
    S["sink"] = x * G.env(len(x), 0.05, 0.15, 0.6, 0.2)
    x = hp(rng.uniform(-1, 1, int(SR * 0.25)), 0.3) * 0.6 + chirp(500, 900, 0.25, 0.3)
    S["splash"] = x * G.env(len(x), 0.005, 0.08, 0.4, 0.12)
    for k, v in S.items():
        G.write(os.path.join(out, k), v, 0.75)
    return list(S)


def music():
    out = os.path.join(G.ROOT, "music")
    # Greywald Keep: "Banners in the Draught" - stately G minor, 104 bpm, galloping bass
    mel = [("G4", 1), ("A#4", 0.5), ("C5", 0.5), ("D5", 1.5), ("C5", 0.5), ("A#4", 1), ("A4", 1), ("G4", 2),
           ("D5", 0.5), ("F5", 0.5), ("G5", 1.5), ("F5", 0.5), ("D#5", 1), ("D5", 1), ("C5", 1), ("D5", 3), (None, 1),
           ("A#4", 0.5), ("C5", 0.5), ("D5", 1), ("D#5", 1), ("F5", 1.5), ("D#5", 0.5), ("D5", 1), ("C5", 1), ("A#4", 1), ("A4", 1), ("G4", 3), (None, 1)]
    chords = [("G2", "m"), ("D#2", "M"), ("A#2", "M"), ("D2", "M"), ("G2", "m"), ("C3", "m"), ("D2", "sus"), ("D2", "M")]
    G.write(os.path.join(out, "castle"), G.render_track(104, 16, chords, mel, "gallop", "square", 0.125, swing=0.0, pad_wave="sq"), 0.7)


if __name__ == "__main__":
    print("ambient:", ambience())
    print("sfx:", sfx())
    music()
    print("v2 audio done")
