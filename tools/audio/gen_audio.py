#!/usr/bin/env python3
"""Original chiptune-style music and sound effects for Ruinbound.

All sounds are synthesized from scratch with numpy (square/triangle/noise
oscillators, envelopes, a small feedback delay). Melodies are composed here
note by note; nothing is sampled or transcribed from any other work.
Outputs .wav then converts to .ogg (Vorbis) with ffmpeg.
"""
import os, subprocess, wave
import numpy as np

SR = 32000
ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "audio")
rng = np.random.default_rng(7)


def note_hz(n):
    """n: semitones relative to A4 or a name like 'D4'."""
    if isinstance(n, str):
        names = {"C": -9, "C#": -8, "D": -7, "D#": -6, "E": -5, "F": -4, "F#": -3, "G": -2, "G#": -1, "A": 0, "A#": 1, "B": 2}
        name, octv = (n[:-1], int(n[-1]))
        n = names[name] + (octv - 4) * 12
    return 440.0 * 2 ** (n / 12)


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def square(f, dur, duty=0.5):
    ph = (t_axis(dur) * f) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def triangle(f, dur):
    ph = (t_axis(dur) * f) % 1.0
    return 4 * np.abs(ph - 0.5) - 1


def sine(f, dur):
    return np.sin(2 * np.pi * f * t_axis(dur))


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def env(n, a=0.005, d=0.05, s=0.6, r=0.05, total=None):
    total = n / SR if total is None else total
    t = np.arange(n) / SR
    e = np.ones(n) * s
    e = np.where(t < a, t / max(a, 1e-4), e)
    m = (t >= a) & (t < a + d)
    e = np.where(m, 1 - (1 - s) * (t - a) / max(d, 1e-4), e)
    rel_start = total - r
    e = np.where(t > rel_start, e * np.clip((total - t) / max(r, 1e-4), 0, 1), e)
    return e


def sweep(f0, f1, dur, wave="square", duty=0.5):
    t = t_axis(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    ph = np.cumsum(f) / SR
    if wave == "square":
        return np.where(ph % 1 < duty, 1.0, -1.0)
    if wave == "tri":
        return 4 * np.abs(ph % 1 - 0.5) - 1
    return np.sin(2 * np.pi * ph)


def lowpass(x, k=0.2):
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += k * (x[i] - acc)
        y[i] = acc
    return y


def delay(x, ms=180, fb=0.3, mix=0.25):
    dly = int(SR * ms / 1000)
    y = np.copy(x)
    for i in range(dly, len(y)):
        y[i] += y[i - dly] * fb
    return x * (1 - mix) + y * mix


def write(path, x, vol=0.8):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak * vol
    data = (x * 32767).astype(np.int16)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    wav = path + ".wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(data.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", path + ".ogg"], check=True)
    os.remove(wav)


def cat(*parts):
    return np.concatenate(parts)


def pad(x, dur):
    n = int(SR * dur)
    return np.pad(x, (0, max(0, n - len(x))))[:n]

# ------------------------------------------------------------------ SFX

def sfx():
    out = os.path.join(ROOT, "sfx")
    S = {}
    n = noise(0.07); S["step"] = lowpass(n, 0.08) * env(len(n), 0.001, 0.03, 0.2, 0.03)
    n = noise(0.22); S["bush"] = lowpass(n, 0.35) * env(len(n), 0.002, 0.08, 0.3, 0.12) + 0.2 * square(900, 0.22, 0.1) * env(len(n), 0.001, 0.02, 0.0, 0.01)
    x = lowpass(noise(0.25), 0.05) + 0.6 * sweep(110, 70, 0.25, "tri"); S["push"] = x * env(len(x), 0.01, 0.1, 0.5, 0.1)
    x = lowpass(noise(0.35), 0.06) * 1.2 + sweep(120, 40, 0.35, "sine"); S["land"] = x * env(len(x), 0.001, 0.12, 0.2, 0.2)
    x = lowpass(noise(0.3), 0.04) + 0.4 * sweep(90, 60, 0.3, "tri"); S["roll"] = x * env(len(x), 0.02, 0.1, 0.4, 0.15)
    x = cat(square(note_hz("E6"), 0.06, 0.25), square(note_hz("B6"), 0.12, 0.25)); S["diamond"] = delay(x * env(len(x), 0.001, 0.05, 0.6, 0.08), 90, 0.35, 0.35)
    x = cat(*(square(note_hz(n_), 0.07, 0.3) for n_ in ("C6", "E6", "G6", "C7", "E7"))); S["red_gem"] = delay(x * env(len(x), 0.001, 0.1, 0.7, 0.1), 110, 0.4, 0.4)
    x = cat(triangle(note_hz("A5"), 0.08), triangle(note_hz("E6"), 0.08), triangle(note_hz("A6"), 0.16)); S["key"] = x * env(len(x), 0.001, 0.1, 0.7, 0.1)
    x = cat(lowpass(noise(0.08), 0.5), sweep(300, 900, 0.18, "square", 0.3) * 0.5); S["unlock"] = x * env(len(x), 0.001, 0.05, 0.6, 0.08)
    x = square(110, 0.18, 0.5) * 0.6 + lowpass(noise(0.18), 0.1); S["locked"] = x * env(len(x), 0.001, 0.05, 0.3, 0.06)
    x = cat(*(triangle(note_hz(n_), 0.09) for n_ in ("D5", "A5", "D6", "F#6", "A6"))); S["exit_open"] = delay(x * env(len(x), 0.005, 0.2, 0.7, 0.2), 140, 0.45, 0.45)
    x = cat(sine(note_hz("G5"), 0.1), sine(note_hz("D6"), 0.25)) + 0.3 * cat(square(note_hz("G5"), 0.1, 0.12), square(note_hz("D6"), 0.25, 0.12)); S["checkpoint"] = delay(x * env(len(x), 0.002, 0.2, 0.6, 0.15), 160, 0.4, 0.4)
    x = sweep(700, 80, 0.7, "square", 0.4) * 0.6 + lowpass(noise(0.7), 0.2) * 0.4; S["death"] = x * env(len(x), 0.001, 0.3, 0.5, 0.3)
    x = lowpass(noise(0.3), 0.3) + sweep(400, 100, 0.3, "square", 0.25) * 0.5; S["crush"] = x * env(len(x), 0.001, 0.1, 0.3, 0.15)
    x = lowpass(noise(0.6), 0.25) * (0.6 + 0.4 * sine(9, 0.6)); S["fire"] = x * env(len(x), 0.08, 0.2, 0.6, 0.25)
    x = cat(lowpass(noise(0.03), 0.6), sweep(1600, 900, 0.1, "square", 0.2) * 0.4); S["spikes"] = x * env(len(x), 0.001, 0.04, 0.4, 0.05)
    x = cat(*(square(note_hz(n_), 0.07, 0.4) for n_ in ("G5", "C6", "E6", "G6", "C7"))); S["chest"] = delay(x * env(len(x), 0.001, 0.1, 0.7, 0.15), 120, 0.35, 0.35)
    x = square(note_hz("A5"), 0.04, 0.25); S["click"] = x * env(len(x), 0.001, 0.02, 0.3, 0.02)
    x = square(note_hz("E5"), 0.05, 0.25); S["back"] = x * env(len(x), 0.001, 0.02, 0.3, 0.02)
    x = cat(*(square(note_hz(n_), d, 0.3) for n_, d in (("C5", 0.1), ("E5", 0.1), ("G5", 0.1), ("C6", 0.18), ("G5", 0.08), ("C6", 0.4))))
    S["win"] = delay(x * env(len(x), 0.002, 0.2, 0.8, 0.25), 150, 0.4, 0.4)
    x = cat(*(triangle(note_hz(n_), d) for n_, d in (("A4", 0.2), ("F4", 0.2), ("D4", 0.2), ("A3", 0.6)))); S["gameover"] = delay(x * env(len(x), 0.002, 0.2, 0.8, 0.3), 200, 0.35, 0.35)
    x = lowpass(noise(0.45), 0.12) * env(int(SR * 0.45), 0.001, 0.2, 0.4, 0.2); S["collapse"] = x
    x = lowpass(noise(0.3), 0.08) + sweep(160, 50, 0.3, "sine"); S["pit_fill"] = x * env(len(x), 0.001, 0.1, 0.3, 0.15)
    x = cat(square(180, 0.08, 0.3), square(140, 0.1, 0.3)) + lowpass(noise(0.18), 0.4) * 0.5; S["gate"] = x * env(len(x), 0.001, 0.05, 0.5, 0.06)
    x = sine(90, 0.07) + lowpass(noise(0.07), 0.2) * 0.4; S["bump"] = x * env(len(x), 0.001, 0.03, 0.2, 0.03)
    x = lowpass(noise(0.35), 0.6) * (0.5 + 0.5 * np.sin(2 * np.pi * 30 * t_axis(0.35))); S["hiss"] = x * env(len(x), 0.05, 0.1, 0.5, 0.15)
    x = cat(*(square(note_hz(n_), 0.06, 0.25) for n_ in ("E6", "G6", "B6", "E7"))); S["achievement"] = delay(x * env(len(x), 0.001, 0.1, 0.7, 0.15), 120, 0.4, 0.4)
    x = sweep(200, 600, 0.18, "tri"); S["rewind"] = x * env(len(x), 0.01, 0.05, 0.6, 0.06)
    for k, v in S.items():
        write(os.path.join(out, k), v, 0.75 if k not in ("step",) else 0.45)
    return list(S)

# ------------------------------------------------------------------ music

def render_track(bpm, bars, chords, melody, bass_style, lead_wave="square", lead_duty=0.25, swing=0.0, perc=True, pad_wave="tri"):
    """chords: list of (root_note_name, quality) per bar. melody: list of (note or None, beats)."""
    beat = 60.0 / bpm
    total = bars * 4 * beat
    N = int(SR * total)
    mix_ = np.zeros(N)

    def place(sig, start_s, gain):
        i = int(start_s * SR)
        j = min(N, i + len(sig))
        if i < N:
            mix_[i:j] += sig[: j - i] * gain

    qual = {"m": [0, 3, 7], "M": [0, 4, 7], "sus": [0, 5, 7], "m7": [0, 3, 7, 10]}
    for b in range(bars):
        root, q = chords[b % len(chords)]
        rhz = note_hz(root)
        # arpeggio pad (eighth notes)
        tones = qual[q] + [12]
        for k in range(8):
            f = rhz * 2 ** (tones[k % len(tones)] / 12) * 2
            dur = beat / 2
            s = (triangle(f, dur) if pad_wave == "tri" else square(f, dur, 0.5) * 0.5)
            s = s * env(len(s), 0.005, 0.08, 0.35, 0.05)
            place(s, b * 4 * beat + k * dur + (swing * dur if k % 2 else 0), 0.16)
        # bass
        pattern = {"walk": [0, 0, 7, 5], "pulse": [0, 12, 0, 12], "drone": [0, 0, 0, 0], "gallop": [0, 0, 7, 0]}[bass_style]
        for k, iv in enumerate(pattern):
            f = rhz * 2 ** (iv / 12) / 2
            s = triangle(f, beat * 0.9)
            s = s * env(len(s), 0.004, 0.1, 0.7, 0.08)
            place(s, b * 4 * beat + k * beat, 0.42)
        if perc:
            for k in range(4):
                kick = sweep(150, 45, 0.12, "sine") * env(int(SR * 0.12), 0.001, 0.05, 0.3, 0.06)
                hat = lowpass(noise(0.04), 0.9) * env(int(SR * 0.04), 0.001, 0.02, 0.1, 0.02)
                if k in (0, 2):
                    place(kick, b * 4 * beat + k * beat, 0.5)
                else:
                    snare = lowpass(noise(0.1), 0.5) * env(int(SR * 0.1), 0.001, 0.05, 0.2, 0.05)
                    place(snare, b * 4 * beat + k * beat, 0.22)
                place(hat, b * 4 * beat + k * beat + beat / 2, 0.12)
    # melody
    pos = 0.0
    while pos < total - 1e-6:
        for (n_, beats) in melody:
            if pos >= total - 1e-6:
                break
            dur = beats * beat
            if n_ is not None:
                f = note_hz(n_)
                if lead_wave == "square":
                    s = square(f, dur * 0.95, lead_duty)
                else:
                    s = triangle(f, dur * 0.95)
                vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t_axis(dur * 0.95))
                s = s * env(len(s), 0.01, 0.12, 0.6, min(0.12, dur * 0.3)) * vib
                place(s, pos, 0.26)
            pos += dur
    mix_ = delay(mix_, int(beat * 1000 * 0.75), 0.25, 0.22)
    return mix_


def music():
    out = os.path.join(ROOT, "music")
    # Menu: "Map of Forgotten Stones" - calm D dorian, 84 bpm
    menu_mel = [("D5", 1), ("F5", 0.5), ("G5", 0.5), ("A5", 2), (None, 0.5), ("C6", 0.5), ("A5", 1), ("G5", 1), ("F5", 1), ("E5", 1), ("D5", 1),
                ("A4", 1), ("C5", 1), ("D5", 2), (None, 1), ("F5", 1), ("E5", 0.5), ("D5", 0.5), ("C5", 1), ("D5", 3), (None, 1)]
    write(os.path.join(out, "menu"), render_track(84, 16, [("D3", "m"), ("C3", "M"), ("A#2", "M"), ("A2", "m")], menu_mel, "drone", "tri", perc=False), 0.7)
    # Jungle: "Vines Over Sandstone" - adventurous A minor pentatonic, 118 bpm
    jungle_mel = [("A4", 0.5), ("C5", 0.5), ("D5", 0.5), ("E5", 1), ("G5", 0.5), ("E5", 1), ("D5", 0.5), ("C5", 0.5), ("D5", 1), (None, 1),
                  ("E5", 0.5), ("G5", 0.5), ("A5", 1), ("G5", 0.5), ("E5", 0.5), ("D5", 1), ("C5", 0.5), ("A4", 1.5), (None, 1),
                  ("C5", 0.5), ("D5", 0.5), ("E5", 1), ("E5", 0.5), ("G5", 0.5), ("A5", 1.5), ("C6", 0.5), ("B5", 1), ("A5", 1), (None, 1),
                  ("G5", 0.5), ("E5", 0.5), ("D5", 1), ("E5", 0.5), ("C5", 0.5), ("A4", 2), (None, 2)]
    write(os.path.join(out, "jungle"), render_track(118, 24, [("A2", "m"), ("F2", "M"), ("G2", "M"), ("E2", "m"), ("A2", "m"), ("D3", "m"), ("F2", "M"), ("E2", "sus")], jungle_mel, "walk", "square", 0.25, swing=0.12), 0.7)
    # Frost: "Breath on the Glacier" - airy E minor, 96 bpm
    frost_mel = [("E5", 1.5), ("B5", 0.5), ("A5", 1), ("G5", 1), ("F#5", 1.5), ("D5", 0.5), ("E5", 2), (None, 1), ("G5", 0.5), ("A5", 0.5),
                 ("B5", 1.5), ("D6", 0.5), ("B5", 1), ("A5", 1), ("G5", 2), ("F#5", 1), (None, 1)]
    write(os.path.join(out, "frost"), render_track(96, 16, [("E2", "m"), ("C3", "M"), ("D3", "M"), ("B2", "m")], frost_mel, "pulse", "tri", perc=True, pad_wave="sq"), 0.7)


if __name__ == "__main__":
    print("sfx:", sfx())
    music()
    print("audio done")
