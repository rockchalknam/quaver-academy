"""Build Quaver: Heron Edition Academy maps.

Each map gets original synth music at an exact BPM, with a pluck on every
chart note so taps match what students hear. Output per map:
  out/songs/<folder>/  (audio.mp3, bg.jpg, map.qua)  -> drop in the Songs folder
  out/qp/<folder>.qp                                  -> drag onto the game window
"""
import os, subprocess, zipfile, shutil, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
rng = np.random.default_rng(7)

# ---------------------------------------------------------------- synth
def env(n, a=0.005, d=0.2, sus=0.0, rel=0.05):
    t = np.arange(n) / SR
    e = np.minimum(1, t / max(a, 1e-4)) * (sus + (1 - sus) * np.exp(-t / max(d, 1e-4)))
    r = int(rel * SR)
    if r and n > r:
        e[-r:] *= np.linspace(1, 0, r)
    return e

def midi_hz(m): return 440 * 2 ** ((m - 69) / 12)

def kick():
    n = int(.3 * SR); t = np.arange(n) / SR
    f = 45 + 90 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * .9

def snare():
    n = int(.18 * SR); t = np.arange(n) / SR
    nz = rng.standard_normal(n); nz = nz - np.convolve(nz, np.ones(4) / 4, "same")
    return (nz * .5 + np.sin(2 * np.pi * 190 * t) * .4) * np.exp(-t * 22) * .55

def hat(open_=False):
    n = int((.12 if open_ else .04) * SR); t = np.arange(n) / SR
    nz = rng.standard_normal(n); nz = np.diff(nz, prepend=0)
    return nz * np.exp(-t * (25 if open_ else 90)) * .12

def stick():
    n = int(.05 * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * 1800 * t) + .5 * np.sin(2 * np.pi * 2700 * t)) * np.exp(-t * 80) * .35

def tone(freq, dur, kind="saw", a=.005, d=.3, sus=0.0, rel=.04, vol=.2):
    n = max(1, int(dur * SR)); t = np.arange(n) / SR
    ph = (freq * t) % 1
    if kind == "saw": w = 2 * ph - 1
    elif kind == "sq": w = np.where(ph < .5, 1., -1.)
    elif kind == "tri": w = 4 * np.abs(ph - .5) - 1
    else: w = np.sin(2 * np.pi * freq * t)
    return w * env(n, a, d, sus, rel) * vol

def lowpass(x, k=6):
    return np.convolve(x, np.ones(k) / k, "same")

def pluck(freq, dur=.35):
    a = tone(freq, dur, "tri", d=.18, vol=.32) + tone(freq * 2, dur, "sine", d=.08, vol=.12)
    return a

def hold(freq, dur):
    return lowpass(tone(freq, dur + .05, "saw", a=.01, d=.5, sus=.55, rel=.06, vol=.16), 5) \
        + tone(freq, dur + .05, "sine", a=.01, d=.6, sus=.6, rel=.06, vol=.12)

def put(buf, t, sig):
    i = int(t * SR)
    if i >= len(buf): return
    j = min(len(buf), i + len(sig)); buf[i:j] += sig[:j - i]

# ---------------------------------------------------------------- chart parsing
def parse(bars):
    """bars: list of strings with 8 eighth-note tokens. token = lanes ('.' rest),
    optional '~N' = long note lasting N eighths. Returns notes (eighth, lane, len)."""
    notes = []
    for b, bar in enumerate(bars):
        toks = bar.split()
        assert len(toks) == 8, (b, bar)
        for s, tok in enumerate(toks):
            if tok == ".": continue
            lanes, _, ln = tok.partition("~")
            for ch in lanes:
                notes.append((b * 8 + s, int(ch), int(ln) if ln else 0))
    # A long note can't end on the same moment the next note in its lane starts.
    # Release one eighth early in that case so there's a clean gap.
    fixed = []
    for s8, lane, ln in notes:
        if ln:
            nxt = [t for t, l, _ in notes if l == lane and t > s8]
            if nxt and s8 + ln >= min(nxt):
                ln = min(nxt) - s8 - 1
                assert ln >= 1, (s8, lane)
        fixed.append((s8, lane, ln))
    return fixed

def sections(*parts):
    out = []
    for pats, reps in parts:
        for _ in range(reps): out += pats
    return out

# ---------------------------------------------------------------- maps
Q1 = "3 . 3 . 3 . 3 ."
MAPS = [
 dict(code="1K-1", name="First Taps", bpm=90, key=60, prog=[0, 7, 9, 5], pass_="1K",
      desc="1K drill. Every note is on the beat. Lane K only.",
      bars=sections(([Q1], 20), (["3 . . . . . . ."], 1))),
 dict(code="1K-2", name="Breathe", bpm=95, key=62, prog=[0, 5, 9, 7], pass_="1K",
      desc="1K drill. Rests are part of the rhythm. Lane K only.",
      bars=sections((["3 . 3 . 3 . . .", "3 . 3 . 3 . . .", "3 . . . 3 . . .", "3 . . . 3 . . ."], 1),
                    (["3 . 3 . 3 . . .", "3 . 3 . . . 3 ."], 2),
                    (["3 3 3 . 3 . . .", "3 . 3 3 3 . . ."], 3),
                    (["3 . 3 . . . 3 .", "3 3 3 . 3 . . ."], 2),
                    (["3 . . . . . . ."], 1))),
 dict(code="1K-3", name="Hold It", bpm=85, key=57, prog=[0, 8, 3, 10], pass_="1K",
      desc="1K drill. Long notes: press, hold, release. Lane K only.",
      # Every hold ends on a beat with a rest after it: quarter (~2), half (~4), whole (~8).
      bars=sections((["3~4 . . . . . 3 .", "3~4 . . . . . . ."], 2),
                    (["3~4 . . . . . 3 .", "3~4 . . . . . . .", "3 . 3 . 3~4 . . .", ". . 3 . 3 . . ."], 2),
                    (["3~8 . . . . . . .", ". . 3 . 3 . . ."], 2),
                    (["3~2 . . . 3~2 . . .", "3~4 . . . . . . ."], 2),
                    ([". . . . . . . .", "3 . 3 . 3~4 . . .", ". . 3 . 3 . . .", "3~8 . . . . . . .", ". . 3 . 3 . . ."], 1),
                    (["3~8 . . . . . . ."], 1))),
 dict(code="2K-1", name="Ping Pong", bpm=100, key=64, prog=[0, 7, 9, 5], pass_="2K",
      desc="2K drill. Alternate hands on S and K.",
      bars=sections((["2 . 3 . 2 . 3 ."], 6),
                    (["2 . 3 . 2 . . .", "3 . 2 . 3 . . ."], 3),
                    (["2 3 2 . 3 . 2 .", "3 2 3 . 2 . 3 ."], 3),
                    (["2 . 3 . 2 3 2 .", "3 . 2 . 3 2 3 ."], 2),
                    (["23 . . . . . . ."], 1))),
 dict(code="2K-2", name="Double Up", bpm=105, key=65, prog=[0, 5, 7, 0], pass_="2K",
      desc="2K drill. Jumps (both keys) and jacks (same key twice).",
      bars=sections((["23 . 2 . 3 . 2 .", "23 . 3 . 2 . 3 ."], 3),
                    (["2 . 2 . 3 . 3 .", "2 . 2 . 3 . 23 ."], 3),
                    (["23 . . . 23 . . .", "2 . 2 . 3 . 3 ."], 2),
                    (["23 . 2 . 2 . 3 .", "3 . 23 . 2 . 23 ."], 3),
                    (["23 . . . . . . ."], 1))),
 dict(code="2K-3", name="Faster Feathers", bpm=125, key=67, prog=[0, 9, 5, 7], pass_="2K",
      desc="2K bonus. Ping Pong and Double Up, but faster.",
      bars=sections((["2 . 3 . 2 . 3 .", "23 . 2 . 3 . 2 ."], 4),
                    (["2 3 2 . 3 . 2 .", "3 2 3 . 23 . . ."], 4),
                    (["2 2 3 3 2 . 23 .", "3 3 2 2 3 . 23 ."], 3),
                    (["2 3 2 3 2 . 3 .", "23 . 23 . 2 3 2 ."], 3),
                    (["23 . . . . . . ."], 1))),
 dict(code="3K-1", name="Right Hand Roll", bpm=100, key=62, prog=[0, 7, 5, 7], pass_="3K",
      desc="3K drill. Lanes S K L. Right hand trills on K and L.",
      bars=sections((["2 . 3 . 4 . 3 .", "2 . 4 . 3 . 4 ."], 4),
                    (["2 . 3 4 3 . 2 .", "2 . 4 3 4 . 2 ."], 3),
                    (["2 . 3 4 3 4 3 .", "2 . 4 3 4 3 4 ."], 3),
                    (["3 4 3 4 3 . 2 .", "4 3 4 3 4 . 2 ."], 2),
                    (["2 . . . . . . ."], 1))),
 dict(code="3K-2", name="Stairway", bpm=110, key=60, prog=[0, 5, 9, 7], pass_="3K",
      desc="3K drill. Stairs up and down across S K L.",
      bars=sections((["2 . 3 . 4 . . .", "4 . 3 . 2 . . ."], 4),
                    (["2 . 3 . 4 . 3 .", "2 . 3 . 4 . 3 ."], 2),
                    (["2 3 4 . 4 3 2 .", "2 3 4 . . . . ."], 3),
                    (["2 3 4 3 2 . . .", "4 3 2 . 2 3 4 ."], 3),
                    (["2 . . . . . . ."], 1))),
 dict(code="3K-3", name="Chord Stack", bpm=115, key=65, prog=[0, 8, 10, 7], pass_="3K",
      desc="3K bonus. Chords of two and three notes.",
      bars=sections((["234 . 2 . 3 . 4 .", "23 . 4 . 34 . 2 ."], 3),
                    (["24 . 3 . 24 . 3 .", "234 . . . 234 . . ."], 3),
                    (["2 3 4 . 234 . . .", "4 3 2 . 234 . . ."], 3),
                    (["23 . 4 . 2 3 4 .", "34 . 2 . 4 3 2 ."], 3),
                    (["234 . . . . . . ."], 1))),
 dict(code="4K-1", name="Full Flock", bpm=95, key=64, prog=[0, 7, 9, 5], pass_="4K",
      desc="4K drill. All four lanes, A S K L, nothing tricky.",
      bars=sections((["1 . 2 . 3 . 4 .", "4 . 3 . 2 . 1 ."], 4),
                    (["1 . 4 . 2 . 3 .", "4 . 1 . 3 . 2 ."], 3),
                    (["1~4 . . . 4 . 3 .", "4~4 . . . 1 . 2 ."], 2),
                    (["14 . 2 . 3 . 23 .", "1 . 2 3 4 . . ."], 3),
                    (["14 . . . . . . ."], 1))),
 dict(code="4K-2", name="Heron Steps", bpm=110, key=62, prog=[0, 9, 5, 7], pass_="4K",
      desc="4K drill. Four-lane stairs and jumps.",
      bars=sections((["1 2 3 4 . . . .", "4 3 2 1 . . . ."], 4),
                    (["1 . 2 3 4 . 3 .", "4 . 3 2 1 . 2 ."], 3),
                    (["14 . 23 . 14 . 23 .", "1 2 3 4 3 2 1 ."], 3),
                    (["14 . 2 3 4 . 23 .", "4 3 2 1 2 3 4 ."], 3),
                    (["14 . . . . . . ."], 1))),
 # Revenge Run: four 8-bar phases (ki, sho, ten, ketsu). Sits between Heron Steps and Advanced.
 dict(code="4K-3", name="Revenge Run", bpm=120, key=59, prog=[0, 5, 9, 7], pass_="4K",
      desc="4K bonus. Stairs, jumps, holds and jacks in four parts.",
      bars=sections(
          (["1 2 3 4 . . 4 3", "2 1 . . 1 2 3 4", "4 3 2 1 2 3 4 .", "1 2 3 4 3 2 1 ."], 2),
          (["14 . 2 3 14 . . .", "1 4 1 4 23 . . .", "23 . 1 4 23 . . .", "2 3 2 3 14 . 14 ."], 2),
          (["1~4 . 3 . 4 . 3 .", "4~4 . 2 . 1 . 2 .", "12 . 34 . 12 . 34 .", "1 1 4 4 23 . . .",
            "2~4 . 4 . 3 . 4 .", "3~4 . 1 . 2 . 1 .", "14 . 23 . 14 . 23 .", "1 2 3 4 14 . . ."], 1),
          (["14 . 2 3 4 3 2 1", "23 . 3 2 1 2 3 4", "1 2 3 4 14 . 23 .", "4 3 2 1 14 . 23 .",
            "12 . 34 . 1 2 3 4", "13 . 24 . 4 3 2 1", "1 2 3 4 4 3 2 1", "14 . 23 . 14 . . ."], 1),
          (["14~4 . . . . . . ."], 1))),
 # Advanced tier. Same four phases, no rest bars.
 dict(code="4K-4", name="Revenge Run Advanced", bpm=140, key=57, prog=[0, 8, 3, 10], pass_="4K",
      desc="4K advanced. Nonstop streams, trills under holds, jacks and hands.",
      bars=sections(
          # ki: nonstop stairs
          (["1 2 3 4 3 2 1 2", "3 4 3 2 1 2 3 .", "4 3 2 1 2 3 4 3", "2 1 2 3 4 3 2 ."], 2),
          # sho: jumps and trills join in
          (["14 . 2 3 14 . 3 2", "1 4 1 4 23 . 23 .", "23 . 1 4 23 . 4 1", "2 3 2 3 14 . 14 ."], 2),
          # ten: the twist. One hand holds while the other trills, then jacks and hands
          (["1~6 3 4 3 4 3 . 2", "4~6 2 1 2 1 2 . 3", "12 . 34 . 12 34 12 .", "1 1 4 4 2 2 3 3",
            "2~6 4 3 4 3 4 . 1", "3~6 1 2 1 2 1 . 4", "123 . 234 . 123 . 234 .", "1 2 3 4 1 2 3 4"], 1),
          # ketsu: everything at once
          (["14 2 3 4 3 2 1 2", "23 4 3 2 1 2 3 4", "14 3 2 1 23 1 2 3", "4 3 2 1 14 . 23 .",
            "12 3 4 3 34 2 1 2", "13 . 24 . 13 24 13 .", "1 2 3 4 4 3 2 1", "14 23 14 23 1234 . . ."], 1),
          (["14~6 . . . . . . ."], 1))),
]

REST = ". . . . . . . ."
# Studio maps: backing music only, plus one starter note (Quaver won't load a
# map with zero notes). Students build the rest in the editor.
STUDIO = [
 dict(code="Studio 1K", name="Your First Notes", bpm=90, key=60, prog=[0, 7, 9, 5], pass_="1K",
      desc="1K Studio. Place notes on K, right on the beat lines.", studio=True,
      bars=["3 . . . . . . ."] + [REST] * 15),
 dict(code="Studio 2K", name="Your Ping Pong", bpm=100, key=64, prog=[0, 7, 9, 5], pass_="2K",
      desc="2K Studio. Build Ping Pong on S and K, with one jump.", studio=True,
      bars=["2 . . . . . . ."] + [REST] * 15),
 dict(code="Studio 3K", name="Your Stairway", bpm=110, key=60, prog=[0, 5, 9, 7], pass_="3K",
      desc="3K Studio. Build one stair up and one stair down on S K L.", studio=True,
      bars=["2 . . . . . . ."] + [REST] * 15),
]

LEAD_BARS = 2  # bar 0: count-in sticks, bar 1: music, notes start bar 2
START_MS = 1000

def chord(key, deg):
    root = key + deg
    minor = deg in (9, 2, 4)
    return [root, root + (3 if minor else 4), root + 7]

def render_audio(m, notes, nbars, lead=True):
    spb = 60 / m["bpm"]; e8 = spb / 2; bar = spb * 4
    total_bars = LEAD_BARS + nbars + 1
    t0 = START_MS / 1000
    buf = np.zeros(int((t0 + total_bars * bar + 2) * SR))
    K, S, H, HO, ST = kick(), snare(), hat(), hat(True), stick()
    for b in range(total_bars):
        tb = t0 + b * bar
        if b == 0:
            for q in range(4): put(buf, tb + q * spb, ST)
            continue
        last = b == total_bars - 1
        deg = m["prog"][(b - 1) % len(m["prog"])]
        ch = chord(m["key"], deg)
        # pad + bass
        dur = spb if last else bar
        for n_ in ch: put(buf, tb, lowpass(tone(midi_hz(n_ - 12), dur, "saw", a=.08, d=1.5, sus=.5, rel=.2, vol=.045), 8))
        for q in range(1 if last else 4):
            put(buf, tb + q * spb, lowpass(tone(midi_hz(ch[0] - 24), spb * .9, "sq", d=.25, sus=.3, vol=.12), 10))
        # drums
        put(buf, tb, K)
        if last: put(buf, tb, HO); continue
        put(buf, tb + 2 * spb, K)
        put(buf, tb + spb, S); put(buf, tb + 3 * spb, S)
        for s in range(8): put(buf, tb + s * e8, HO if s == 7 and b % 4 == 0 else H)
    # lead plucks on every chart note (Studio maps skip these)
    if not lead: notes = []
    multi = len({l for _, l, _ in notes}) > 1
    for i, (s8, lane, ln) in enumerate(notes):
        b = LEAD_BARS + s8 // 8
        deg = m["prog"][(b - 1) % len(m["prog"])]
        ch = chord(m["key"], deg) + [chord(m["key"], deg)[0] + 12]
        idx = (lane - 1) if multi else (s8 // 2) % 4
        f = midi_hz(ch[idx] + 12)
        t = t0 + (LEAD_BARS * 8 + s8) * e8
        put(buf, t, hold(f, ln * e8) if ln else pluck(f))
    buf /= max(1e-9, np.abs(buf).max()) / .89
    return buf, t0

def bg(m, path):
    W, H = 1920, 1080
    im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
    for y in range(H):
        k = y / H
        d.line([(0, y), (W, y)], fill=(int(11 + 30 * k), int(20 + 10 * k), int(36 + 40 * k)))
    lanes = {"1K": [3], "2K": [2, 3], "3K": [2, 3, 4], "4K": [1, 2, 3, 4]}[m["pass_"]]
    cols = [(62, 230, 255), (255, 79, 216), (255, 216, 74), (93, 255, 155)]
    x0 = 1240
    for i in range(4):
        on = (i + 1) in lanes
        d.rounded_rectangle([x0 + i * 140, 140, x0 + i * 140 + 110, 940], 18,
                            fill=(26, 44, 75) if on else (18, 30, 52), outline=(44, 74, 117), width=3)
        if on:
            for j in range(3):
                y = 220 + ((i * 170 + j * 260) % 620)
                d.rounded_rectangle([x0 + i * 140 + 8, y, x0 + i * 140 + 102, y + 36], 10, fill=cols[i])
        d.text((x0 + i * 140 + 55, 985), "ASKL"[i], fill=(242, 238, 252) if on else (70, 95, 140),
               font=font(56), anchor="mm")
    d.rounded_rectangle([x0 - 10, 870, x0 + 4 * 140, 884], 7, fill=(242, 238, 252))
    d.text((120, 300), "HERON ACADEMY", fill=(62, 230, 255), font=font(64))
    d.text((120, 390), m["code"], fill=(255, 216, 74), font=font(150 if m.get("studio") else 190))
    nsz = 110  # shrink long names so they stay left of the lanes
    while nsz > 60 and d.textlength(m["name"], font=font(nsz)) > x0 - 180: nsz -= 4
    d.text((120, 620), m["name"], fill=(242, 238, 252), font=font(nsz))
    d.text((120, 790), f"{m['bpm']} BPM  ·  " + ("Build it in the Editor" if m.get("studio") else "Quaver: Heron Edition"), fill=(183, 174, 211), font=font(48))
    im.save(path, quality=88)

_fonts = {}
def font(sz):
    if sz not in _fonts:
        for p in ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                  "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"]:
            if os.path.exists(p): _fonts[sz] = ImageFont.truetype(p, sz); break
        else: _fonts[sz] = ImageFont.load_default()
    return _fonts[sz]

def ystr(s): return "'" + str(s).replace("'", "''") + "'"

def write_qua(m, notes, path):
    e8 = 60000 / m["bpm"] / 2
    ms = lambda s8: int(round(START_MS + (LEAD_BARS * 8 + s8) * e8))
    preview = ms(len(m["bars"]) * 8 // 4)
    L = [
     "AudioFile: audio.ogg", f"SongPreviewTime: {preview}", "BackgroundFile: bg.jpg",
     "MapId: -1", "MapSetId: -1", "Mode: Keys4",
     f"Title: {ystr('Academy ' + m['code'] + ': ' + m['name'])}",
     "Artist: Heron Academy", "Source: Quaver Heron Edition Academy",
     f"Tags: {ystr('academy heron vrms ' + m['code'].lower() + ' ' + m['pass_'].lower())}",
     "Creator: Mr. Nam", f"DifficultyName: {ystr(m['code'])}",
     f"Description: {ystr(m['desc'])}",
     "BPMDoesNotAffectScrollVelocity: true", "InitialScrollVelocity: 1",
     "EditorLayers: []", "CustomAudioSamples: []", "SoundEffects: []",
     "TimingPoints:", f"- StartTime: {START_MS}", f"  Bpm: {m['bpm']}",
     "SliderVelocities: []", "HitObjects:",
    ]
    for s8, lane, ln in sorted(notes):
        L.append(f"- StartTime: {ms(s8)}"); L.append(f"  Lane: {lane}")
        if ln: L.append(f"  EndTime: {ms(s8 + ln)}")
        L.append("  KeySounds: []")
    open(path, "w", encoding="utf-8").write("\n".join(L) + "\n")

def main():
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(os.path.join(OUT, "songs")); os.makedirs(os.path.join(OUT, "qp"))
    import sys
    only = sys.argv[1:]  # optional map codes, e.g. `python build_maps.py 4K-3` builds just that one
    for m in MAPS + STUDIO:
        if only and m["code"] not in only: continue
        folder = f"HeronAcademy_{m['code'].replace(' ', '')}_{m['name'].replace(' ', '')}"
        d = os.path.join(OUT, "songs", folder); os.makedirs(d)
        notes = parse(m["bars"])
        buf, _ = render_audio(m, notes, len(m["bars"]), lead=not m.get("studio"))
        wav = os.path.join(d, "a.wav")
        import wave
        pcm = (np.clip(buf, -1, 1) * 32767).astype("<i2")
        with wave.open(wav, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-ac", "2", "-c:a", "libvorbis", "-q:a", "5",
                        os.path.join(d, "audio.ogg")], check=True)
        os.remove(wav)
        bg(m, os.path.join(d, "bg.jpg"))
        qua = f"Academy {m['code']} - {m['name']}.qua"
        write_qua(m, notes, os.path.join(d, qua))
        with zipfile.ZipFile(os.path.join(OUT, "qp", folder + ".qp"), "w", zipfile.ZIP_DEFLATED) as z:
            for f in os.listdir(d): z.write(os.path.join(d, f), f)
        secs = len(buf) / SR
        print(f"{m['code']:5} {m['name']:16} {m['bpm']:3} bpm  {len(notes):3} notes  {secs:4.0f}s  -> {folder}")

if __name__ == "__main__":
    main()
