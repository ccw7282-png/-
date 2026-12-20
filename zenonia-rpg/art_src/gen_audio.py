#!/usr/bin/env python3
"""크로노 블레이드: 시공의 각성 — SFX + BGM 절차적 합성 (numpy)."""
import numpy as np, wave, os, math, random
SR = 22050
OUT = "/workspace/work/zenonia-rpg/assets/sfx"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)

def save_wav(name, x, peak=0.85, stereo=False):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = np.clip(x / m * peak, -1, 1)
    data = (x * 32767).astype("<i2")
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(2 if stereo else 1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())

def t(d): return np.arange(int(SR * d)) / SR
def noise(n): return rng.standard_normal(n)

def fftfilt(x, cutoff, high=False, order=4):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    H = 1.0 / (1.0 + (f / max(cutoff, 1.0)) ** order)
    if high: H = 1.0 - H
    return np.fft.irfft(X * H, len(x))

def tone(freq, d, shape="sine", vib=0.0, vibf=6.0, detune=0.0):
    tt = t(d); ph = 2 * np.pi * (freq + detune) * tt
    if vib: ph = ph + vib * np.sin(2 * np.pi * vibf * tt)
    if shape == "sine": return np.sin(ph)
    if shape == "tri": return 2 / np.pi * np.arcsin(np.sin(ph))
    if shape == "saw": return 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    if shape == "square": return np.sign(np.sin(ph)) * 0.7
    return np.sin(ph)

def fm(freq, d, ratio=2.0, idx=3.0, tau=0.2):
    tt = t(d)
    return np.sin(2 * np.pi * freq * tt + idx * np.exp(-tt / tau) * np.sin(2 * np.pi * freq * ratio * tt)) * np.exp(-tt / tau)

# ---------------- SFX ----------------
def sfx():
    d = 0.06; tt = t(d); save_wav("click", tone(900, d, "square") * np.exp(-tt / 0.02), 0.5)
    # swing
    d = 0.2; tt = t(d); sw = fftfilt(noise(len(tt)), 900, True) * np.exp(-tt / 0.06) * (1 - np.exp(-tt / 0.008)) + tone(700 - 2500 * 0, d, "sine") * 0.0
    sw += np.sin(2 * np.pi * (700 - 380 * tt / d) * tt) * np.exp(-tt / 0.05) * 0.2
    save_wav("swing", sw, 0.55)
    # hit
    d = 0.16; tt = t(d); h = tone(130, d, "sine") * np.exp(-tt / 0.04) + fftfilt(noise(len(tt)), 2600) * np.exp(-tt / 0.022) * 0.9
    save_wav("hit", h, 0.8)
    d = 0.24; tt = t(d); hh = tone(90, d, "sine") * np.exp(-tt / 0.07) + fftfilt(noise(len(tt)), 1800) * np.exp(-tt / 0.04) * 1.1
    save_wav("hit_heavy", hh, 0.9)
    d = 0.3; tt = t(d); cr = (tone(180, d, "sine") + 0.5 * tone(360, d, "tri")) * np.exp(-tt / 0.06) + fftfilt(noise(len(tt)), 5200) * np.exp(-tt / 0.05) + tone(1500, d, "sine") * np.exp(-tt / 0.09) * 0.35
    save_wav("crit", cr, 0.9)
    # gun
    d = 0.16; tt = t(d); gn = fftfilt(noise(len(tt)), 3000, True) * np.exp(-tt / 0.025) + tone(220, d, "square") * np.exp(-tt / 0.03) * 0.6
    save_wav("gun", gn, 0.75)
    # magic
    d = 0.4; tt = t(d); mg = sum(tone(f, d, "sine") * np.exp(-tt / 0.12) * a for f, a in ((660, .5), (990, .35), (1320, .28), (1980, .16))) + np.sin(2 * np.pi * (300 + 600 * tt / d) * tt) * np.exp(-tt / 0.2) * 0.25
    save_wav("magic", mg, 0.6)
    d = 0.5; tt = t(d); ps = fm(520, d, 1.5, 4.0, 0.18) * 0.6 + tone(1040, d, "sine") * np.exp(-tt / 0.1) * 0.3
    save_wav("psy", ps, 0.65)
    # dash
    d = 0.22; tt = t(d); da = fftfilt(noise(len(tt)), 1400, True) * np.exp(-tt / 0.07) * (1 - np.exp(-tt / 0.012))
    save_wav("dash", da, 0.5)
    # hurt
    d = 0.2; tt = t(d); hu = tone(300 - 500 * tt / d, d, "saw") * np.exp(-tt / 0.07) * 0.7 + fftfilt(noise(len(tt)), 1500) * np.exp(-tt / 0.03) * 0.5
    save_wav("hurt", hu, 0.7)
    # death
    d = 0.7; tt = t(d); de = tone(400 - 350 * (tt / d) ** 0.7, d, "tri") * np.exp(-tt / 0.3) + fftfilt(noise(len(tt)), 700) * np.exp(-tt / 0.2) * 0.4
    save_wav("death", de, 0.65)
    # levelup fanfare
    seq = [(523, 0.09), (659, 0.09), (784, 0.09), (1047, 0.35)]
    out = np.zeros(int(SR * 0.75))
    pos = 0
    for f, dd in seq:
        seg = (tone(f, dd, "square") * 0.5 + tone(f, dd, "sine") * 0.5) * np.exp(-t(dd) / (dd * 0.9))
        end = min(len(out), pos + len(seg)); out[pos:end] += seg[:end - pos]; pos += int(SR * dd * 0.85)
    save_wav("levelup", out, 0.7)
    # coin
    d = 0.18; tt = t(d); co = tone(1320, d, "sine") * np.exp(-tt / 0.05) + tone(1760, d, "sine") * np.exp(-tt / 0.07) * 0.6
    save_wav("coin", co, 0.5)
    d = 0.12; tt = t(d); save_wav("pickup", tone(880 + 400 * tt, d, "sine") * np.exp(-tt / 0.04), 0.45)
    # potion / heal
    d = 0.35; tt = t(d); po = np.sin(2 * np.pi * (380 + 300 * tt / d) * tt) * np.exp(-tt / 0.12) * 0.7 + fftfilt(noise(len(tt)), 500) * np.exp(-tt / 0.08) * 0.3
    save_wav("potion", po, 0.55)
    d = 0.6; tt = t(d); he = sum(tone(f, d, "sine") * np.exp(-tt / 0.25) * a for f, a in ((523, .5), (659, .4), (784, .35), (1047, .3)))
    save_wav("heal", he, 0.55)
    # boss roar
    d = 1.0; tt = t(d); ro = fftfilt(noise(len(tt)), 420) * (0.5 + 0.5 * np.sin(2 * np.pi * 28 * tt)) * np.exp(-tt / 0.5) + tone(70, d, "saw", vib=3, vibf=9) * np.exp(-tt / 0.4) * 0.8
    save_wav("boss_roar", ro, 0.85)
    # explosion
    d = 0.7; tt = t(d); ex = fftfilt(noise(len(tt)), 600) * np.exp(-tt / 0.18) + tone(80 - 40 * tt / d, d, "sine") * np.exp(-tt / 0.2) * 0.9 + fftfilt(noise(len(tt)), 4000, True) * np.exp(-tt / 0.05) * 0.4
    save_wav("explosion", ex, 0.9)
    # fire
    d = 0.45; tt = t(d); fi = fftfilt(noise(len(tt)), 800) * np.exp(-tt / 0.16) + np.sin(2 * np.pi * (170 - 110 * tt / d) * tt) * np.exp(-tt / 0.1) * 0.5 + fftfilt(noise(len(tt)), 2400, True) * np.exp(-tt / 0.05) * 0.3
    save_wav("fire", fi, 0.75)
    # thunder
    d = 0.45; tt = t(d); th = fftfilt(noise(len(tt)), 1600, True) * np.exp(-tt / 0.08) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 41 * tt)))
    th += sum(tone(f, d, "saw") * np.exp(-tt / 0.05) * 0.14 for f in (1700, 2200, 3000))
    save_wav("thunder", th, 0.8)
    # water / ice
    d = 0.4; tt = t(d); wa = np.sin(2 * np.pi * (500 + 400 * np.sin(2 * np.pi * 12 * tt)) * tt) * np.exp(-tt / 0.15) * 0.5 + fftfilt(noise(len(tt)), 2500, True) * np.exp(-tt / 0.08) * 0.4
    save_wav("water", wa, 0.55)
    # holy chime
    d = 0.7; tt = t(d); ho = sum(tone(f, d, "sine") * np.exp(-tt / 0.28) * a for f, a in ((784, .5), (1175, .35), (1568, .3), (2349, .2)))
    save_wav("holy", ho, 0.55)
    # portal
    d = 0.6; tt = t(d); pt = np.sin(2 * np.pi * (200 + 700 * (tt / d) ** 1.5) * tt) * np.exp(-tt / 0.3) * 0.5 + fm(440, d, 1.5, 3.0, 0.3) * 0.4
    save_wav("portal", pt, 0.55)
    # chest
    d = 0.4; tt = t(d); ch = tone(523, d, "tri") * np.exp(-tt / 0.1) * 0.5 + tone(784, d, "tri") * np.exp(-(tt - 0.08).clip(0) / 0.15) * (tt > 0.08) * 0.6
    save_wav("chest", ch, 0.55)
    # identify
    d = 0.5; tt = t(d); idf = sum(tone(f, d, "sine") * np.exp(-tt / 0.16) * a for f, a in ((659, .4), (880, .3), (1318, .25))) + fftfilt(noise(len(tt)), 5000, True) * np.exp(-tt / 0.04) * 0.15
    save_wav("identify", idf, 0.5)
    # refine success / fail
    d = 0.45; tt = t(d); rs = fm(700, d, 2.0, 2.0, 0.12) + tone(1047, d, "sine") * np.exp(-tt / 0.2) * 0.5
    save_wav("refine", rs, 0.6)
    d = 0.6; tt = t(d); rf = tone(220 - 130 * tt / d, d, "saw") * np.exp(-tt / 0.25) * 0.6 + fftfilt(noise(len(tt)), 500) * np.exp(-tt / 0.2) * 0.6
    save_wav("refine_fail", rf, 0.75)
    d = 0.7; tt = t(d); ev = sum(tone(f, d, "sine") * np.exp(-tt / 0.3) * a for f, a in ((392, .4), (523, .35), (659, .3), (880, .3), (1175, .25)))
    save_wav("evolve", ev, 0.6)
    d = 0.3; tt = t(d); st = tone(1000, d, "sine") * np.exp(-tt / 0.05) + tone(1500, d, "sine") * np.exp(-tt / 0.08) * 0.4
    save_wav("stone", st, 0.5)
    d = 0.25; tt = t(d); su = tone(660, d, "square") * np.exp(-tt / 0.06) * 0.4 + tone(990, d, "square") * np.exp(-tt / 0.09) * 0.3
    save_wav("stun", su, 0.5)
    d = 0.12; tt = t(d); save_wav("buy", tone(1200, d, "sine") * np.exp(-tt / 0.04), 0.45)
    d = 0.2; tt = t(d); save_wav("error", tone(160, d, "square") * np.exp(-tt / 0.08), 0.5)
    d = 0.8; tt = t(d); rv = np.sin(2 * np.pi * np.cumsum(300 + 600 * tt / d) / SR) * np.exp(-tt / 0.4) * 0.7 + sum(tone(f, d, "sine") * np.exp(-tt / 0.3) * 0.2 for f in (660, 990))
    save_wav("revive", rv, 0.6)
    # victory / clear
    seq = [(392, 0.12), (523, 0.12), (659, 0.12), (784, 0.12), (1047, 0.5)]
    out = np.zeros(int(SR * 1.1)); pos = 0
    for f, dd in seq:
        seg = (tone(f, dd, "square") * 0.45 + tone(f * 2, dd, "sine") * 0.2) * np.exp(-t(dd) / (dd * 0.95))
        end = min(len(out), pos + len(seg)); out[pos:end] += seg[:end - pos]; pos += int(SR * dd * 0.9)
    save_wav("clear", out, 0.65)
    # missile / buff / shield
    d = 0.35; tt = t(d); ms = np.sin(2 * np.pi * np.cumsum(900 - 500 * tt / d) / SR) * np.exp(-tt / 0.15) * 0.5 + fftfilt(noise(len(tt)), 3000, True) * np.exp(-tt / 0.05) * 0.4
    save_wav("missile", ms, 0.55)
    d = 0.45; tt = t(d); bf = sum(tone(f, d, "sine", vib=4, vibf=7) * np.exp(-tt / 0.2) * a for f, a in ((440, .4), (660, .35), (880, .3)))
    save_wav("buff", bf, 0.55)
    d = 0.5; tt = t(d); sh = sum(tone(f, d, "tri") * np.exp(-tt / 0.2) * a for f, a in ((294, .4), (440, .3), (587, .25)))
    save_wav("shield", sh, 0.55)

# ---------------- BGM ----------------
NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
def hz(n, octv=4): return 440.0 * 2 ** ((NOTE[n] + (octv - 4) * 12 - 9) / 12.0)

def synth_note(buf, pos, freq, dur, shape="square", vol=0.2, attack=0.01, decay=0.0, vib=0.0, octv_shift=0):
    n = int(SR * dur)
    if pos + n > len(buf): n = len(buf) - pos
    if n <= 0: return
    tt = np.arange(n) / SR
    ph = 2 * np.pi * freq * (1 + octv_shift) * tt
    if vib: ph = ph + vib * np.sin(2 * np.pi * 5.5 * tt)
    if shape == "square": w = np.sign(np.sin(ph)) * 0.55 + np.sin(ph) * 0.45
    elif shape == "saw": w = (2 * ((ph / (2 * np.pi)) % 1.0) - 1) * 0.6 + np.sin(ph) * 0.4
    elif shape == "tri": w = 2 / np.pi * np.arcsin(np.sin(ph)) * 0.8
    else: w = np.sin(ph)
    env = np.minimum(1.0, tt / max(attack, 0.001))
    if decay > 0: env *= np.exp(-tt / decay)
    else: env *= np.minimum(1.0, (dur - tt) / 0.02)
    buf[pos:pos + n] += w[:n] * env[:n] * vol

def synth_drum(buf, pos, kind="kick", vol=0.5):
    if kind == "kick":
        d = 0.16; tt = np.arange(int(SR * d)) / SR
        w = np.sin(2 * np.pi * (150 * np.exp(-tt / 0.03) + 45) * tt) * np.exp(-tt / 0.07)
    elif kind == "snare":
        d = 0.14; tt = np.arange(int(SR * d)) / SR
        w = (fftfilt(noise(len(tt)), 1200, True) * np.exp(-tt / 0.05) + np.sin(2 * np.pi * 190 * tt) * np.exp(-tt / 0.04) * 0.5)
    elif kind == "hat":
        d = 0.05; tt = np.arange(int(SR * d)) / SR
        w = fftfilt(noise(len(tt)), 6000, True) * np.exp(-tt / 0.02)
    else:  # tom
        d = 0.25; tt = np.arange(int(SR * d)) / SR
        w = np.sin(2 * np.pi * (110 * np.exp(-tt / 0.08) + 55) * tt) * np.exp(-tt / 0.1)
    n = min(len(w), len(buf) - pos)
    buf[pos:pos + n] += w[:n] * vol

def compose(name, bpm, chords, melody, bars, lead="square", vibe="field", vol=0.8):
    """chords: list of (root, [(note, octave), ...]) one per bar; melody: list of (bar_frac, note, dur_beats) for 4 bars pattern × bars // 4"""
    beat = 60.0 / bpm
    bar_d = beat * 4
    total = bar_d * bars
    buf = np.zeros(int(SR * total) + SR // 2)
    # chord pad/arp + bass + drums
    for b in range(bars):
        root, ch = chords[b % len(chords)]
        t0 = b * bar_d
        # bass: 8th notes
        for i in range(8):
            f = hz(root, 2)
            synth_note(buf, int((t0 + i * beat * 0.5) * SR), f * (1.0 if i % 2 == 0 else 1.5), beat * 0.45, "tri", 0.30 * vol, 0.005, 0.12 * 0 + 0.0)
        # arp
        for i in range(16):
            n, o = ch[i % len(ch)]
            synth_note(buf, int((t0 + i * beat * 0.25) * SR), hz(n, o), beat * 0.25, "square", 0.055 * vol, 0.003, 0.05)
        # drums
        if vibe in ("field", "boss", "tower", "title"):
            for i in range(4):
                if i in (0, 2): synth_drum(buf, int((t0 + i * beat) * SR), "kick", 0.55 * vol)
                if i in (1, 3): synth_drum(buf, int((t0 + i * beat) * SR), "snare", 0.32 * vol)
                synth_drum(buf, int((t0 + i * beat + beat * 0.5) * SR), "hat", 0.14 * vol)
                synth_drum(buf, int((t0 + i * beat + beat * 0.25) * SR), "hat", 0.08 * vol)
        elif vibe == "village":
            for i in range(4):
                if i in (0, 2): synth_drum(buf, int((t0 + i * beat) * SR), "kick", 0.36 * vol)
                synth_drum(buf, int((t0 + i * beat + beat * 0.5) * SR), "hat", 0.12 * vol)
    # melody
    pos = 0.0
    for bar_frac, note, octv, dur_beats in melody:
        if note:
            n = int(SR * beat * dur_beats * 0.92)
            f = hz(note, octv)
            synth_note(buf, int(pos * SR), f, beat * dur_beats * 0.92, "square" if lead == "square" else "saw", 0.14 * vol, 0.01, 0.0, vib=0.03)
            # echo an octave lower softly
            synth_note(buf, int(pos * SR), f * 0.5, beat * dur_beats * 0.92, "tri", 0.07 * vol, 0.01, 0.0)
        pos += beat * dur_beats
    data = buf[:int(SR * total)]
    # loop seam fade
    fade = int(SR * 0.02)
    data[:fade] *= np.linspace(0, 1, fade); data[-fade:] *= np.linspace(1, 0, fade)
    save_wav(name, data, 0.8)

def bgm():
    # 1) title — 장엄한 영웅 서사 (D minor, 100bpm)
    chords = [("D", [("D", 4), ("F", 4), ("A", 4), ("D", 5)]), ("A#", [("A#", 3), ("D", 4), ("F", 4), ("A#", 4)]),
              ("F", [("F", 4), ("A", 4), ("C", 5), ("F", 5)]), ("C", [("C", 4), ("E", 4), ("G", 4), ("C", 5)]),
              ("D", [("D", 4), ("F", 4), ("A", 4), ("D", 5)]), ("G", [("G", 3), ("B", 4), ("D", 4), ("G", 4)]),
              ("A", [("A", 3), ("C#", 4), ("E", 4), ("A", 4)]), ("D", [("D", 4), ("F", 4), ("A", 4), ("D", 5)])]
    mel = [(0, "D", 5, 1.0), (1, "F", 5, 0.5), (1.5, "A", 5, 1.5), (3, "G", 5, 0.5), (3.5, "F", 5, 0.5),
           (4, "D", 5, 1.0), (5, "F", 5, 0.5), (5.5, "A#", 5, 1.5), (7, "A", 5, 1.0),
           (8, "C", 6, 1.0), (9, "A", 5, 0.5), (9.5, "F", 5, 1.5), (11, "G", 5, 0.5), (11.5, "A", 5, 0.5),
           (12, "G", 5, 1.0), (13, "E", 5, 0.5), (13.5, "C", 5, 1.5), (15, "D", 5, 1.0),
           (16, "D", 5, 1.0), (17, "F", 5, 0.5), (17.5, "A", 5, 1.0), (18.5, "D", 6, 1.0), (19.5, "C", 6, 0.5),
           (20, "B", 5, 1.0), (21, "D", 6, 0.5), (21.5, "G", 5, 1.5), (23, "A", 5, 0.75),
           (24, "E", 5, 1.0), (25, "G", 5, 0.5), (25.5, "A", 5, 1.0), (26.5, "C#", 6, 1.5),
           (28, "D", 6, 1.5), (29.5, "A", 5, 1.0), (30.5, "D", 6, 1.5)]
    compose("bgm_title", 100, chords, mel, 8, "square", "title", 0.95)
    # 2) village — 밝고 아기자기 (F major, 112bpm)
    chords = [("F", [("F", 4), ("A", 4), ("C", 5), ("F", 5)]), ("C", [("C", 4), ("E", 4), ("G", 4), ("C", 5)]),
              ("D", [("D", 4), ("F", 4), ("A", 4), ("D", 5)]), ("A#", [("A#", 3), ("D", 4), ("F", 4), ("A#", 4)]),
              ("F", [("F", 4), ("A", 4), ("C", 5), ("F", 5)]), ("C", [("C", 4), ("E", 4), ("G", 4), ("C", 5)]),
              ("G", [("G", 3), ("B", 4), ("D", 4), ("G", 4)]), ("C", [("C", 4), ("E", 4), ("G", 4), ("C", 5)])]
    mel = [(0, "A", 5, 0.5), (0.5, "C", 6, 0.5), (1, "F", 5, 1.0), (2, "G", 5, 0.5), (2.5, "A", 5, 1.5),
           (4, "G", 5, 0.5), (4.5, "E", 5, 0.5), (5, "C", 5, 1.0), (6, "D", 5, 0.5), (6.5, "E", 5, 1.5),
           (8, "F", 5, 0.5), (8.5, "A", 5, 0.5), (9, "D", 6, 1.0), (10, "C", 6, 0.5), (10.5, "A", 5, 1.5),
           (12, "A#", 5, 0.5), (12.5, "A", 5, 0.5), (13, "G", 5, 1.0), (14, "F", 5, 1.5), (15.5, "A", 5, 0.5),
           (16, "C", 6, 0.5), (16.5, "A", 5, 0.5), (17, "F", 5, 1.0), (18, "A", 5, 0.5), (18.5, "C", 6, 1.5),
           (20, "E", 6, 0.5), (20.5, "D", 6, 0.5), (21, "C", 6, 1.0), (22, "G", 5, 1.0), (23, "E", 5, 1.0),
           (24, "D", 5, 0.5), (24.5, "G", 5, 0.5), (25, "B", 5, 1.0), (26, "A", 5, 0.5), (26.5, "G", 5, 1.5),
           (28, "C", 5, 0.5), (28.5, "E", 5, 0.5), (29, "G", 5, 1.0), (30, "C", 6, 1.5), (31.5, None, 0, 0.5)]
    compose("bgm_village", 112, chords, mel, 8, "square", "village", 0.8)
    # 3) field — 모험 (E minor, 136bpm)
    chords = [("E", [("E", 4), ("G", 4), ("B", 4), ("E", 5)]), ("C", [("C", 4), ("E", 4), ("G", 4), ("C", 5)]),
              ("G", [("G", 3), ("B", 4), ("D", 4), ("G", 4)]), ("D", [("D", 4), ("F#", 4), ("A", 4), ("D", 5)]),
              ("E", [("E", 4), ("G", 4), ("B", 4), ("E", 5)]), ("A", [("A", 3), ("C", 4), ("E", 4), ("A", 4)]),
              ("C", [("C", 4), ("E", 4), ("G", 4), ("C", 5)]), ("D", [("D", 4), ("F#", 4), ("A", 4), ("D", 5)])]
    mel = [(0, "B", 5, 0.5), (0.5, "E", 5, 0.5), (1, "G", 5, 0.5), (1.5, "B", 5, 0.5), (2, "A", 5, 0.5), (2.5, "G", 5, 0.5), (3, "E", 5, 1.0),
           (4, "G", 5, 0.5), (4.5, "C", 6, 0.5), (5, "B", 5, 0.5), (5.5, "G", 5, 0.5), (6, "E", 5, 1.0), (7, "G", 5, 1.0),
           (8, "D", 6, 0.5), (8.5, "B", 5, 0.5), (9, "G", 5, 0.5), (9.5, "B", 5, 0.5), (10, "A", 5, 0.5), (10.5, "G", 5, 0.5), (11, "B", 5, 1.0),
           (12, "A", 5, 0.5), (12.5, "F#", 5, 0.5), (13, "D", 5, 0.5), (13.5, "F#", 5, 0.5), (14, "A", 5, 1.0), (15, "D", 6, 1.0),
           (16, "E", 6, 0.5), (16.5, "D", 6, 0.5), (17, "B", 5, 0.5), (17.5, "G", 5, 0.5), (18, "B", 5, 0.5), (18.5, "E", 6, 1.5),
           (20, "C", 6, 0.5), (20.5, "B", 5, 0.5), (21, "A", 5, 0.5), (21.5, "E", 5, 0.5), (22, "A", 5, 1.0), (23, "C", 6, 1.0),
           (24, "G", 5, 0.5), (24.5, "E", 5, 0.5), (25, "G", 5, 0.5), (25.5, "C", 6, 0.5), (26, "B", 5, 0.5), (26.5, "G", 5, 0.5), (27, "E", 5, 1.0),
           (28, "F#", 5, 0.5), (28.5, "A", 5, 0.5), (29, "D", 6, 0.5), (29.5, "C", 6, 0.5), (30, "A", 5, 1.0), (31, "F#", 5, 1.0)]
    compose("bgm_field", 136, chords, mel, 8, "square", "field", 0.9)
    # 4) boss — 격전 (C minor, 156bpm)
    chords = [("C", [("C", 4), ("D#", 4), ("G", 4), ("C", 5)]), ("G#", [("G#", 3), ("C", 4), ("D#", 4), ("G#", 4)]),
              ("A#", [("A#", 3), ("D", 4), ("F", 4), ("A#", 4)]), ("G", [("G", 3), ("B", 4), ("D", 4), ("G", 4)]),
              ("C", [("C", 4), ("D#", 4), ("G", 4), ("C", 5)]), ("F", [("F", 3), ("A", 4), ("C", 4), ("F", 4)]),
              ("G#", [("G#", 3), ("C", 4), ("D#", 4), ("G#", 4)]), ("G", [("G", 3), ("B", 4), ("D", 4), ("G", 4)])]
    mel = [(0, "G", 5, 0.5), (0.5, "G", 5, 0.25), (0.75, "C", 6, 0.25), (1, "D#", 6, 0.5), (1.5, "C", 6, 0.5), (2, "G", 5, 0.5), (2.5, "A#", 5, 0.5), (3, "C", 6, 1.0),
           (4, "G#", 5, 0.5), (4.5, "G#", 5, 0.25), (4.75, "C", 6, 0.25), (5, "D#", 6, 0.5), (5.5, "C", 6, 0.5), (6, "A#", 5, 0.5), (6.5, "G#", 5, 0.5), (7, "G", 5, 1.0),
           (8, "F", 5, 0.5), (8.5, "A#", 5, 0.5), (9, "D", 6, 0.5), (9.5, "C", 6, 0.5), (10, "A#", 5, 0.5), (10.5, "A", 5, 0.5), (11, "F", 5, 1.0),
           (12, "G", 5, 0.5), (12.5, "B", 5, 0.5), (13, "D", 6, 1.0), (14, "C", 6, 0.5), (14.5, "B", 5, 0.5), (15, "D", 6, 1.0),
           (16, "D#", 6, 0.5), (16.5, "D", 6, 0.5), (17, "C", 6, 0.5), (17.5, "G", 5, 0.5), (18, "D#", 6, 0.5), (18.5, "D", 6, 0.5), (19, "C", 6, 1.0),
           (20, "A", 5, 0.5), (20.5, "C", 6, 0.5), (21, "F", 6, 0.5), (21.5, "D#", 6, 0.5), (22, "C", 6, 0.5), (22.5, "A", 5, 0.5), (23, "F", 5, 1.0),
           (24, "G#", 5, 0.5), (24.5, "C", 6, 0.5), (25, "D#", 6, 0.5), (25.5, "G", 6, 0.5), (26, "F", 6, 0.5), (26.5, "D#", 6, 0.5), (27, "C", 6, 1.0),
           (28, "B", 5, 0.5), (28.5, "D", 6, 0.5), (29, "G", 6, 0.5), (29.5, "F", 6, 0.5), (30, "D", 6, 0.5), (30.5, "B", 5, 0.5), (31, "G", 5, 1.0)]
    compose("bgm_boss", 156, chords, mel, 8, "saw", "boss", 1.0)
    # 5) tower — 신비 (A minor, 132bpm)
    chords = [("A", [("A", 3), ("C", 4), ("E", 4), ("A", 4)]), ("F", [("F", 3), ("A", 4), ("C", 4), ("F", 4)]),
              ("C", [("C", 4), ("E", 4), ("G", 4), ("C", 5)]), ("G", [("G", 3), ("B", 4), ("D", 4), ("G", 4)]),
              ("A", [("A", 3), ("C", 4), ("E", 4), ("A", 4)]), ("D", [("D", 4), ("F", 4), ("A", 4), ("D", 5)]),
              ("F", [("F", 3), ("A", 4), ("C", 4), ("F", 4)]), ("E", [("E", 3), ("G#", 4), ("B", 4), ("E", 4)])]
    mel = [(0, "E", 5, 0.5), (0.5, "A", 5, 0.5), (1, "C", 6, 0.5), (1.5, "B", 5, 0.5), (2, "A", 5, 1.0), (3, "E", 5, 1.0),
           (4, "F", 5, 0.5), (4.5, "A", 5, 0.5), (5, "C", 6, 1.0), (6, "A", 5, 0.5), (6.5, "G", 5, 0.5), (7, "F", 5, 1.0),
           (8, "G", 5, 0.5), (8.5, "C", 6, 0.5), (9, "E", 6, 0.5), (9.5, "D", 6, 0.5), (10, "C", 6, 1.0), (11, "G", 5, 1.0),
           (12, "D", 6, 0.5), (12.5, "B", 5, 0.5), (13, "G", 5, 1.0), (14, "A", 5, 0.5), (14.5, "B", 5, 0.5), (15, "D", 6, 1.0),
           (16, "C", 6, 0.5), (16.5, "B", 5, 0.5), (17, "A", 5, 0.5), (17.5, "E", 5, 0.5), (18, "A", 5, 1.0), (19, "C", 6, 1.0),
           (20, "D", 6, 0.5), (20.5, "A", 5, 0.5), (21, "F", 5, 0.5), (21.5, "A", 5, 0.5), (22, "D", 6, 1.0), (23, "F", 6, 1.0),
           (24, "E", 6, 0.5), (24.5, "C", 6, 0.5), (25, "A", 5, 0.5), (25.5, "F", 5, 0.5), (26, "C", 6, 1.0), (27, "A", 5, 1.0),
           (28, "G#", 5, 0.5), (28.5, "B", 5, 0.5), (29, "E", 6, 1.0), (30, "B", 5, 0.5), (30.5, "G#", 5, 0.5), (31, "E", 5, 1.0)]
    compose("bgm_tower", 132, chords, mel, 8, "square", "tower", 0.9)

if __name__ == "__main__":
    import sys
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("all", "sfx"): sfx(); print("sfx done")
    if what in ("all", "bgm"): bgm(); print("bgm done")
    print("AUDIO_DONE")
