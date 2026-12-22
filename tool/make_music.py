"""Synthesizes Astrospore's original music loops (no samples, all generated).

Run: python3 tool/make_music.py   (needs numpy and ffmpeg with libvorbis)
Writes assets/audio/menu.ogg and assets/audio/game.ogg, both seamless loops.
"""
import os
import subprocess
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rng = np.random.default_rng(7)


def hz(n):  # MIDI note -> Hz
    return 440.0 * 2 ** ((n - 69) / 12)


def env(n, a, d, s, r, hold):
    """ADSR envelope of total length n samples; hold = samples before release."""
    t = np.arange(n) / SR
    e = np.zeros(n)
    hs = hold / SR
    e = np.where(t < a, t / max(a, 1e-4), e)
    m = (t >= a) & (t < a + d)
    e = np.where(m, 1 - (1 - s) * (t - a) / max(d, 1e-4), e)
    e = np.where((t >= a + d) & (t < hs), s, e)
    rel = t >= hs
    e = np.where(rel, s * np.exp(-(t - hs) / max(r, 1e-4) * 4), e)
    return e


def osc(kind, f, n, detune=0.0):
    t = np.arange(n) / SR
    ph = (f * (1 + detune)) * t
    if kind == 'sine':
        return np.sin(2 * np.pi * ph)
    if kind == 'tri':
        return 2 * np.abs(2 * (ph % 1) - 1) - 1
    if kind == 'square':
        return np.where((ph % 1) < 0.5, 1.0, -1.0) * 0.6
    if kind == 'saw':
        return 2 * (ph % 1) - 1
    raise ValueError(kind)


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


class Track:
    def __init__(self, seconds):
        self.n = int(seconds * SR)
        self.buf = np.zeros(self.n + SR * 4)  # tail wraps to the start

    def add(self, start_s, sig, gain=1.0):
        i = int(start_s * SR)
        self.buf[i:i + len(sig)] += sig[: len(self.buf) - i] * gain

    def render(self, name):
        y = self.buf[: self.n].copy()
        y[: len(self.buf) - self.n] += self.buf[self.n:]
        # simple feedback delay for space, wrapped too
        d = int(0.375 * SR)
        wet = np.zeros_like(y)
        for k in range(1, 5):
            wet += np.roll(y, d * k) * (0.32 ** k)
        y = y + wet
        y /= np.max(np.abs(y)) / 0.85
        pcm = (y * 32767).astype(np.int16)
        os.makedirs(OUT, exist_ok=True)
        wav = os.path.join(OUT, name + '.wav')
        with wave.open(wav, 'wb') as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav,
                        '-c:a', 'libvorbis', '-q:a', '4',
                        os.path.join(OUT, name + '.ogg')], check=True)
        os.remove(wav)


def note(kind, n, dur, a=0.01, d=0.1, s=0.6, r=0.2, detune=0.0, cutoff=None):
    length = int((dur + r * 2) * SR)
    sig = osc(kind, hz(n), length, detune)
    if detune:
        sig = (sig + osc(kind, hz(n), length, -detune)) / 2
    if cutoff:
        sig = lowpass(sig, cutoff)
    return sig * env(length, a, d, s, r, int(dur * SR))


def kick():
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    f = 50 + 110 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)


def hat():
    n = int(0.06 * SR)
    x = rng.uniform(-1, 1, n)
    x = x - lowpass(x, 6000)
    return x * np.exp(-np.arange(n) / SR * 60)


def snare():
    n = int(0.2 * SR)
    t = np.arange(n) / SR
    x = rng.uniform(-1, 1, n) * np.exp(-t * 18)
    return lowpass(x, 5000) * 0.8 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25) * 0.5


# chord roots (MIDI) and minor/major flavour, per bar
PROG_MENU = [(57, 'm'), (53, 'M'), (60, 'M'), (55, 'M'),
             (57, 'm'), (52, 'm'), (53, 'M'), (55, 'M')]
PROG_GAME = [(57, 'm'), (57, 'm'), (53, 'M'), (55, 'M'),
             (57, 'm'), (60, 'M'), (55, 'M'), (52, 'm')]


def triad(root, q):
    return [root, root + (3 if q == 'm' else 4), root + 7]


def menu():
    bpm = 76
    beat = 60 / bpm
    bars = len(PROG_MENU) * 2
    tr = Track(bars * 4 * beat)
    for b in range(bars):
        root, q = PROG_MENU[b % len(PROG_MENU)]
        t0 = b * 4 * beat
        for nn in triad(root, q):  # soft pad
            tr.add(t0, note('saw', nn - 12, 4 * beat, a=1.2, d=0.5, s=0.8, r=1.2,
                            detune=0.004, cutoff=900), 0.10)
        tr.add(t0, note('sine', root - 24, 4 * beat, a=0.3, s=0.9, r=0.8), 0.35)
        arp = triad(root, q) + [root + 12]
        for i in range(8):  # bell arpeggio in eighths
            nn = arp[[0, 1, 2, 3, 2, 1, 2, 3][i]] + 12
            tr.add(t0 + i * beat / 2, note('tri', nn, beat / 2, a=0.005, d=0.3, s=0.1, r=0.4), 0.16)
    tr.render('menu')


def game():
    bpm = 124
    beat = 60 / bpm
    bars = len(PROG_GAME) * 2
    tr = Track(bars * 4 * beat)
    scale = [0, 3, 5, 7, 10, 12, 15]  # minor pentatonic + octave
    motif = [rng.integers(0, len(scale)) for _ in range(16)]
    rests = rng.random(16) < 0.3
    for b in range(bars):
        root, q = PROG_GAME[b % len(PROG_GAME)]
        t0 = b * 4 * beat
        for i in range(8):  # driving bass in eighths
            nn = root - 24 + (12 if i % 2 else 0)
            tr.add(t0 + i * beat / 2, note('saw', nn, beat / 2 * 0.8, a=0.003, d=0.08, s=0.5,
                                           r=0.05, cutoff=700), 0.30)
        ch = triad(root, q)
        for i in range(16):  # arpeggio in sixteenths
            nn = ch[i % 3] + 12 * (1 + (i // 3) % 2)
            tr.add(t0 + i * beat / 4, note('square', nn, beat / 4 * 0.6, a=0.002, d=0.05, s=0.3,
                                           r=0.04, cutoff=3000), 0.06)
        for k in range(4):  # drums
            tr.add(t0 + k * beat, kick(), 0.55)
            if k % 2:
                tr.add(t0 + k * beat, snare(), 0.25)
            tr.add(t0 + k * beat + beat / 2, hat(), 0.12)
        if b >= len(PROG_GAME):  # lead melody on the second half
            for i in range(8):
                j = (b * 8 + i) % 16
                if rests[j]:
                    continue
                nn = 57 + 12 + scale[motif[j]]
                tr.add(t0 + i * beat / 2, note('tri', nn, beat / 2 * 0.9, a=0.01, d=0.1, s=0.6,
                                               r=0.1, detune=0.003), 0.14)
    tr.render('game')


if __name__ == '__main__':
    menu()
    game()
    print('ok')
