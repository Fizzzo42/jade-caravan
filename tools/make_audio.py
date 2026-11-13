# Jade Caravan audio: every sound synthesised here from scratch with numpy (no samples, no third-party audio).
# Music: 3 generative pieces on a pentatonic scale (plucked zither via Karplus-Strong, bowed two-string fiddle
# voice, bamboo-flute-like sine lead, frame drum) rendered to ogg. SFX: short one-shots. Ambience: wind loop.
import numpy as np, wave, os, subprocess
R = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'project', 'audio'); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1307)
def t_(d): return np.arange(int(d * R)) / R
def norm(x, p=0.9): m = np.max(np.abs(x)) or 1; return x / m * p
def lowpass(x, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R); return np.fft.irfft(X / (1 + (f / hi) ** 4), len(x))
def bandpass(x, lo, hi):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R); g = 1 / (1 + (f / hi) ** 4) / (1 + (lo / np.maximum(f, 1)) ** 4); return np.fft.irfft(X * g, len(x))
def wav(name, x):
    x = np.clip(x, -1, 1); d = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(d.tobytes())
def ogg(name, x, stereo=None):
    tmp = os.path.join(OUT, '_tmp.wav')
    if stereo is not None:
        st = np.clip(np.stack([x, stereo], 1), -1, 1); d = (st * 32767).astype(np.int16)
        with wave.open(tmp, 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes(d.tobytes())
    else: wav('_tmp.wav', x)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '4', os.path.join(OUT, name)], check=True); os.remove(tmp)
def pluck(f, d, bright=0.5, decay=0.996):
    n = int(d * R); p = max(2, int(R / f)); buf = rng.uniform(-1, 1, p) * 0.8
    buf = lowpass(np.concatenate([buf, buf]), 2000 + bright * 6000)[:p]
    out = np.zeros(n)
    for i in range(n):
        j = i % p; out[i] = buf[j]; buf[j] = decay * 0.5 * (buf[j] + buf[(j + 1) % p])
    return out
def bowed(f, d, vib=5.2):
    t = t_(d); ph = 2 * np.pi * np.cumsum(f * (1 + 0.006 * np.sin(2 * np.pi * vib * t) * np.minimum(1, t / 0.6))) / R
    x = sum(np.sin(k * ph) / k ** 1.15 for k in range(1, 9))
    e = np.minimum(1, t / 0.35) * np.minimum(1, (d - t) / 0.4); return x * e * 0.35
def flute(f, d):
    t = t_(d); ph = 2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 4.8 * t))) / R
    x = np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.05 * lowpass(rng.normal(0, 1, len(t)), 3000)
    e = np.minimum(1, t / 0.12) * np.minimum(1, (d - t) / 0.25); return x * e * 0.3
def drum(d=0.5, f=90):
    t = t_(d); return np.sin(2 * np.pi * f * t * (1 + 0.6 * np.exp(-t * 30))) * np.exp(-t * 9) * 0.6 + lowpass(rng.normal(0, 1, len(t)), 1200) * np.exp(-t * 40) * 0.25
# --- music: three pieces, each built from random motifs on a pentatonic scale
SCALES = {"dune": [0, 2, 4, 7, 9], "lantern": [0, 3, 5, 7, 10], "caravan": [0, 2, 5, 7, 9]}
def piece(name, root, bpm, bars, seed, drums=True):
    lr = np.random.default_rng(seed); sc = SCALES[name]; beat = 60 / bpm; L = bars * 4 * beat + 9
    mix = np.zeros(int(L * R) + R); mixR = np.zeros_like(mix)
    def note(deg, octv): return root * 2 ** ((sc[deg % 5] + 12 * (octv + deg // 5)) / 12)
    def add(x, at, pan=0.0):
        i = max(0, int(at * R)); n = max(0, min(len(x), len(mix) - i)); mix[i:i + n] += x[:n] * (1 - pan) ; mixR[i:i + n] += x[:n] * (1 + pan)
    motifs = [[lr.integers(0, 8) for _ in range(lr.integers(3, 6))] for _ in range(4)]
    drone_deg = [0, 3, 4, 0]
    for b in range(bars):
        sect = (b // 8) % 4; t0 = b * 4 * beat
        if b % 2 == 0: add(bowed(note(drone_deg[sect], -1), 8 * beat + 0.5) * 0.55, t0, -0.3)
        m = motifs[(b + sect) % 4]
        if sect != 3 or b % 4 < 2:
            for k, dg in enumerate(m):
                at = t0 + k * beat * (4 / len(m)) + lr.uniform(-0.01, 0.01)
                add(pluck(note(dg, 0), 2.5, 0.4 + 0.3 * lr.random()) * 0.5, at, 0.25)
        if sect in (1, 2) and b % 2 == 1:
            phrase = [lr.integers(2, 9) for _ in range(3)]
            for k, dg in enumerate(phrase): add(flute(note(dg, 1), beat * 1.3), t0 + k * beat * 1.3, -0.1)
        if drums and sect in (1, 2):
            for k in range(4):
                if k == 0 or lr.random() < 0.4: add(drum(0.5, 85 if k == 0 else 120) * (0.7 if k == 0 else 0.35), t0 + k * beat, 0.0)
    # simple echo
    for arr in (mix, mixR):
        d = int(beat * 0.75 * R); arr[d:] += arr[:-d] * 0.25
    n = len(mix); fade = int(3 * R); mix[-fade:] *= np.linspace(1, 0, fade); mixR[-fade:] *= np.linspace(1, 0, fade)
    m = max(np.max(np.abs(mix)), np.max(np.abs(mixR))); ogg(f"music_{name}.ogg", mix / m * 0.8, mixR / m * 0.8)
piece("dune", 196.0, 64, 32, 11)
piece("lantern", 174.6, 58, 32, 22, drums=False)
piece("caravan", 220.0, 72, 32, 33)
# --- ambience: wind over the plain (seamless 30 s loop)
n = 30 * R; w = rng.normal(0, 1, n); w = bandpass(w, 150, 900); t = t_(30)
gust = 0.6 + 0.4 * np.sin(2 * np.pi * t / 30 * 3) * np.sin(2 * np.pi * t / 30 * 2 + 1)
ogg("ambience.ogg", norm(w * gust, 0.5))
# --- sfx
def sfx(name, x): wav(name + ".wav", norm(x, 0.85))
t = t_(0.25); sfx("hit", lowpass(rng.normal(0, 1, len(t)), 2500) * np.exp(-t * 28) + np.sin(2 * np.pi * 140 * t) * np.exp(-t * 20))
t = t_(0.4); sfx("crit", lowpass(rng.normal(0, 1, len(t)), 4000) * np.exp(-t * 18) + np.sin(2 * np.pi * 90 * t) * np.exp(-t * 10) + 0.4 * np.sin(2 * np.pi * 1200 * t) * np.exp(-t * 25))
t = t_(0.3); sfx("swing", bandpass(rng.normal(0, 1, len(t)), 500, 3000) * np.sin(np.pi * t / 0.3) ** 2)
t = t_(0.25); sfx("whiff", bandpass(rng.normal(0, 1, len(t)), 800, 4000) * np.sin(np.pi * t / 0.25) ** 3 * 0.6)
t = t_(0.35); sfx("bow", np.sin(2 * np.pi * 180 * t * (1 - 0.3 * t)) * np.exp(-t * 14) + bandpass(rng.normal(0, 1, len(t)), 1500, 6000) * np.exp(-t * 20) * 0.5)
t = t_(0.3); sfx("hurt", lowpass(rng.normal(0, 1, len(t)), 900) * np.exp(-t * 15) + np.sin(2 * np.pi * 110 * t) * np.exp(-t * 12))
t = t_(0.3); sfx("bite", lowpass(rng.normal(0, 1, len(t)), 1500) * np.exp(-t * 25) * 0.8)
t = t_(0.6); sfx("skill", bandpass(rng.normal(0, 1, len(t)), 300, 5000) * np.sin(np.pi * t / 0.6) ** 2 + 0.5 * np.sin(2 * np.pi * 220 * t * (1 + t)) * np.exp(-t * 6))
t = t_(1.2); sfx("buff", sum(np.sin(2 * np.pi * f * t) * np.exp(-t * 3) / (k + 1) for k, f in enumerate([523, 659, 784, 1046])))
t = t_(0.8); sfx("fire", bandpass(rng.normal(0, 1, len(t)), 200, 2500) * np.exp(-t * 4) * (0.6 + 0.4 * np.sin(2 * np.pi * 13 * t)))
t = t_(0.8); sfx("aoe", lowpass(rng.normal(0, 1, len(t)), 1800) * np.exp(-t * 5) + np.sin(2 * np.pi * 70 * t) * np.exp(-t * 6))
t = t_(1.0); sfx("slam", lowpass(rng.normal(0, 1, len(t)), 600) * np.exp(-t * 4) + np.sin(2 * np.pi * 45 * t) * np.exp(-t * 3))
t = t_(0.5); sfx("kill", np.sin(2 * np.pi * 330 * t) * np.exp(-t * 8) * 0.4 + lowpass(rng.normal(0, 1, len(t)), 1000) * np.exp(-t * 12) * 0.5)
sfx("level", np.concatenate([pluck(f, 0.22, 0.8) for f in [392, 440, 523, 587, 659]] + [pluck(784, 1.4, 0.9)]))
t = t_(0.35); sfx("coin", np.sin(2 * np.pi * 1800 * t) * np.exp(-t * 14) + 0.6 * np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 18) * (t > 0.06))
sfx("pickup", pluck(660, 0.4, 0.7) + pluck(990, 0.4, 0.7) * 0.5)
t = t_(0.5); sfx("potion", np.sin(2 * np.pi * (400 + 500 * t) * t) * np.exp(-t * 5) * (0.5 + 0.5 * np.sin(2 * np.pi * 18 * t)))
t = t_(1.5); sfx("die", bowed(196, 1.5, 3) + bowed(185, 1.5, 3) * 0.7)
t = t_(1.2); sfx("teleport", sum(np.sin(2 * np.pi * f * t * (1 + 0.5 * t)) * np.exp(-t * 2.5) for f in [440, 660, 880]))
t = t_(0.08); sfx("ui", np.sin(2 * np.pi * 900 * t) * np.exp(-t * 60))
t = t_(0.2); sfx("error", np.sin(2 * np.pi * 160 * t) * np.exp(-t * 12) * np.sign(np.sin(2 * np.pi * 40 * t)))
t = t_(0.25); sfx("equip", lowpass(rng.normal(0, 1, len(t)), 3000) * np.exp(-t * 30) + np.sin(2 * np.pi * 700 * t) * np.exp(-t * 25) * 0.5)
t = t_(1.0); sfx("heal", sum(np.sin(2 * np.pi * f * t) * np.exp(-t * 3) for f in [587, 740, 880]) * np.minimum(1, t / 0.1))
print("audio done", sorted(os.listdir(OUT)))
