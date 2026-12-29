#!/usr/bin/env python3
"""드리프트 테일즈의 음악과 효과음을 코드로 합성한다. 모든 가락은 이 게임을 위해 새로 썼다.

실행: python tools/make_audio.py            (전부)
      python tools/make_audio.py coast boing (이름을 골라서)
필요: numpy, scipy, soundfile  (pip install numpy scipy soundfile)
결과: assets/audio/music/*.ogg, assets/audio/sfx/*.wav
"""
import sys
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
ROOT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(7)

# --- 음 이름 ----------------------------------------------------------------

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name: str) -> float:
    """'F#5' → 주파수"""
    step = STEPS[name[0]]
    rest = name[1:]
    if rest[0] in "#b":
        step += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return 440.0 * 2 ** ((step + 12 * (int(rest) + 1) - 69) / 12)


CHORDS = {
    "": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "sus4": (0, 5, 7),
}


def chord(name: str, octave: int) -> list[float]:
    """'F#m' → 화음을 이루는 주파수들 (octave 옥타브의 밑음부터)"""
    root = name[:2] if len(name) > 1 and name[1] in "#b" else name[:1]
    base = hz(f"{root}{octave}")
    return [base * 2 ** (s / 12) for s in CHORDS[name[len(root):]]]


# --- 필터와 엔벨로프 -----------------------------------------------------------

def filt(x, kind, freq, order=2):
    return sosfilt(butter(order, np.array(freq) / (SR / 2), kind, output="sos"), x)


def times(dur):
    return np.arange(int(dur * SR)) / SR


def adsr(n, attack, release, sustain=1.0, decay=0.08):
    """앞은 attack, 끝은 release 로 부드럽게 여닫는다"""
    t = np.arange(n) / SR
    env = np.minimum(t / max(attack, 1e-4), 1.0)
    env *= sustain + (1 - sustain) * np.exp(-np.maximum(t - attack, 0) / decay)
    tail = np.arange(n)[::-1] / SR
    return env * np.minimum(tail / max(release, 1e-4), 1.0)


def noise(n):
    return rng.standard_normal(n)


# --- 악기: (주파수, 길이 초, 세기) → 모노 파형 --------------------------------------

def additive(f, t, partials):
    """partials: (배수, 크기, 감쇠) 목록. 들리지 않는 높은 배음은 건너뛴다."""
    out = np.zeros_like(t)
    for ratio, amp, decay in partials:
        if f * ratio < 15000:
            out += amp * np.sin(2 * np.pi * f * ratio * t) * np.exp(-decay * t)
    return out


def ukulele(f, dur, vel=1.0):
    t = times(max(dur, 0.5) + 0.35)
    partials = [(n * (1 + 0.0004 * n * n), abs(np.sin(n * np.pi * 0.28)) / n ** 1.15, 2.4 + 1.1 * n) for n in range(1, 11)]
    x = additive(f, t, partials)
    k = min(len(t), int(0.012 * SR))
    x[:k] += filt(noise(k), "band", [1200, 5000]) * np.linspace(0.5, 0, k)
    return x * vel * 0.6 * np.minimum(np.arange(len(t))[::-1] / (0.05 * SR), 1)


def pizz(f, dur, vel=1.0):
    t = times(0.55)
    return additive(f, t, [(n, 1.0 / n ** 1.4, 7 + 3.2 * n) for n in range(1, 9)]) * vel * 0.8


def marimba(f, dur, vel=1.0):
    t = times(0.9)
    x = additive(f, t, [(1, 1.0, 5.5), (3.93, 0.28, 16), (9.2, 0.10, 40)])
    return x * vel * 0.8


def bells(f, dur, vel=1.0):
    t = times(1.6)
    return additive(f, t, [(1, 1.0, 3.2), (2.0, 0.35, 5), (3.01, 0.22, 8), (4.2, 0.12, 14), (6.8, 0.06, 24)]) * vel * 0.6


def vibrato(t, rate=5.6, depth=0.0055, after=0.16):
    ramp = np.clip((t - after) / 0.2, 0, 1)
    return np.cumsum(1 + depth * ramp * np.sin(2 * np.pi * rate * t)) / SR


def whistle(f, dur, vel=1.0):
    t = times(dur + 0.06)
    phase = 2 * np.pi * f * vibrato(t)
    x = np.sin(phase) + 0.16 * np.sin(2 * phase) + 0.05 * np.sin(3 * phase)
    breath = filt(noise(len(t)), "band", [min(f * 1.5, 9000), min(f * 4, 15000)]) * 0.05
    return (x + breath) * adsr(len(t), 0.035, 0.07, 0.85) * vel * 0.55


def fiddle(f, dur, vel=1.0):
    t = times(dur + 0.05)
    phase = 2 * np.pi * f * vibrato(t, 5.9, 0.006, 0.1)
    x = sum(np.sin(n * phase + 0.3 * n) / n ** 1.05 * np.exp(-((n * f - 1400) / 5200) ** 2) for n in range(1, 16) if n * f < 14000)
    return x * adsr(len(t), 0.03, 0.05, 0.8) * vel * 0.42


def synth_lead(f, dur, vel=1.0):
    t = times(dur + 0.05)
    x = np.zeros_like(t)
    for cents in (-6, 6):
        phase = 2 * np.pi * f * 2 ** (cents / 1200) * vibrato(t, 5.2, 0.004, 0.2)
        for n in range(1, 18, 2):
            if n * f < 14000:
                x += np.sin(n * phase) / n * np.exp(-t * 0.6 * (n - 1))
    return x * adsr(len(t), 0.008, 0.05, 0.7, 0.12) * vel * 0.34


def brass(f, dur, vel=1.0):
    t = times(dur + 0.06)
    phase = 2 * np.pi * f * vibrato(t, 5.0, 0.004, 0.25)
    x = np.zeros_like(t)
    for n in range(1, 13):
        if n * f < 12000:
            opening = 1 - np.exp(-t * 60 / n) # 높은 배음일수록 늦게 열려서 '빠-' 하고 들린다
            x += np.sin(n * phase) / n ** 1.1 * opening
    return x * adsr(len(t), 0.02, 0.06, 0.8, 0.1) * vel * 0.38


def bass(f, dur, vel=1.0):
    t = times(dur * 0.92 + 0.04)
    x = np.sin(2 * np.pi * f * t) + 0.42 * np.sin(4 * np.pi * f * t) + 0.2 * np.sin(6 * np.pi * f * t) + 0.08 * np.sin(10 * np.pi * f * t)
    return x * adsr(len(t), 0.006, 0.04, 0.65, 0.15) * vel * 0.7


def synth_bass(f, dur, vel=1.0):
    t = times(dur * 0.85 + 0.03)
    x = sum(np.sin(2 * np.pi * f * n * t) / n * np.exp(-t * (2.0 + 2.6 * n)) for n in range(1, 14))
    return x * adsr(len(t), 0.004, 0.03) * vel * 0.8


def pad(f, dur, vel=1.0):
    t = times(dur + 0.3)
    x = np.zeros_like(t)
    for cents in (-9, 0, 8):
        g = f * 2 ** (cents / 1200)
        x += sum(np.sin(2 * np.pi * g * n * t + n * cents) / n ** 1.7 for n in range(1, 8) if g * n < 9000)
    return x * adsr(len(t), min(0.25, dur * 0.4), 0.3) * vel * 0.16


# --- 타악기 ------------------------------------------------------------------

def kick():
    t = times(0.32)
    f = 48 + 95 * np.exp(-t * 32)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 11)
    x[:200] += noise(200) * np.linspace(0.25, 0, 200)
    return x


def snare():
    t = times(0.24)
    return filt(noise(len(t)), "band", [900, 7000]) * np.exp(-t * 21) * 0.7 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 26) * 0.5


def hat(length=0.05):
    t = times(length * 2.5)
    return filt(noise(len(t)), "high", 7500) * np.exp(-t / length * 2.2) * 0.8


def shaker():
    t = times(0.11)
    return filt(noise(len(t)), "band", [4500, 10500]) * np.sin(np.pi * np.minimum(t / 0.1, 1)) ** 1.5 * 0.75


def clap():
    t = times(0.2)
    env = sum(np.exp(-np.maximum(t - d, 0) * 70) * (t >= d) for d in (0.0, 0.011, 0.022)) * 0.4 + np.exp(-t * 26) * 0.4
    return filt(noise(len(t)), "band", [900, 5200]) * env * 0.7


def woodblock(f=880):
    t = times(0.1)
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.52 * t)) * np.exp(-t * 55) * 0.6


def frame_drum(f=92, decay=11):
    t = times(0.4)
    sweep = f * (1 + 0.35 * np.exp(-t * 40))
    return np.sin(2 * np.pi * np.cumsum(sweep) / SR) * np.exp(-t * decay) * 0.9 + filt(noise(len(t)), "low", 900) * np.exp(-t * 45) * 0.35


def tambourine():
    t = times(0.16)
    ring = sum(np.sin(2 * np.pi * f * t + f) for f in (6100, 7350, 8420, 9900)) * 0.1
    return (filt(noise(len(t)), "high", 6500) * 0.35 + ring) * np.exp(-t * 24) * 1.5


def sleigh():
    t = times(0.2)
    ring = sum(np.sin(2 * np.pi * f * t + f) for f in (4200, 5300, 6450, 7700, 8900)) * 0.12
    shake = 0.6 + 0.4 * np.sin(2 * np.pi * 38 * t)
    return (ring + filt(noise(len(t)), "high", 7000) * 0.12) * shake * np.exp(-t * 17) * 1.5


# --- 시퀀서 ------------------------------------------------------------------

class Song:
    """박자 단위로 음을 얹고, 마지막에 이음매 없이 도는 스테레오 음악으로 굽는다."""

    def __init__(self, bpm: float, bars: int, beats_per_bar: int, swing=0.0):
        self.beat = 60.0 / bpm
        self.bars = bars
        self.bar_beats = beats_per_bar
        self.swing = swing
        self.length = int(round(bars * beats_per_bar * self.beat * SR))
        self.dry = np.zeros((self.length + SR * 5, 2))
        self.wet = np.zeros_like(self.dry)

    def at(self, beat: float) -> int:
        whole = np.floor(beat)
        frac = beat - whole
        if self.swing and 0.45 < frac < 0.55: # 뒷박을 조금 늦춰 통통 튀게
            beat = whole + 0.5 + self.swing
        return int(round(beat * self.beat * SR))

    def put(self, x, beat, gain=1.0, pan=0.0, send=0.15):
        i = self.at(beat)
        n = min(len(x), len(self.dry) - i)
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        for c, side in enumerate((left, right)):
            self.dry[i:i + n, c] += x[:n] * gain * side
            self.wet[i:i + n, c] += x[:n] * gain * side * send

    def melody(self, voice, bars: str, start_bar=0, gain=0.3, pan=0.0, send=0.25, shift=1.0, gate=0.94):
        """'C5:1 E5:.5 -:.5 | ...' 한 마디씩 | 로 나눈다. 길이가 안 맞으면 바로 알려 준다."""
        for b, bar in enumerate(bars.replace("\n", " ").strip().strip("|").split("|")):
            beat = (start_bar + b) * self.bar_beats
            total = 0.0
            for token in bar.split():
                name, length = token.split(":")
                length = float(length)
                if name != "-":
                    accent = 1.0 if total % 2 == 0 else 0.9
                    self.put(voice(hz(name) * shift, length * self.beat * gate, accent), beat + total, gain, pan, send)
                total += length
            assert abs(total - self.bar_beats) < 1e-6, f"{b + 1}번째 마디 길이가 {total}박: {bar}"

    def chords(self, names: str, start_bar=0):
        """'C G | Am' → (마디 시작 박, 길이, 화음 이름)"""
        for b, bar in enumerate(names.strip().strip("|").split("|")):
            parts = bar.split()
            span = self.bar_beats / len(parts)
            for i, name in enumerate(parts):
                yield (start_bar + b) * self.bar_beats + i * span, span, name

    def drum(self, make, pattern: str, bars, gain=0.4, pan=0.0, send=0.08):
        """'x..x' 한 마디를 똑같이 나눈 자리. x 는 세게, o 는 약하게."""
        step = self.bar_beats / len(pattern)
        for bar in bars:
            for i, c in enumerate(pattern):
                if c in "xo":
                    self.put(make(), bar * self.bar_beats + i * step, gain * (1.0 if c == "x" else 0.55), pan, send)

    def render(self, loudness=-18.0, room=1.1, loop=True):
        t = times(room * 1.6)
        ir = np.stack([filt(noise(len(t)) * np.exp(-t * 4.2 / room), "band", [250, 6500]) for _ in range(2)], axis=1)
        ir /= np.sqrt((ir ** 2).sum(axis=0))
        wet = np.stack([fftconvolve(self.wet[:, c], ir[:, c])[:len(self.dry)] for c in range(2)], axis=1)
        mix = self.dry + wet
        if loop: # 끝을 넘어간 울림을 앞머리에 되돌려 이음매를 없앤다
            out = mix[:self.length].copy()
            tail = mix[self.length:]
            out[:len(tail)] += tail[:len(out)]
        else:
            out = mix
        return master(out, loudness)


def equalize(x, low=0.5, high=2.6):
    """작은 스피커에서도 또렷하도록 저음을 줄이고 고음을 살린다"""
    out = []
    for c in range(x.shape[1]):
        y = filt(x[:, c], "high", 38)
        out.append(y - (1 - low) * filt(y, "low", 150, 1) + (high - 1) * filt(y, "high", 2400, 1))
    return np.stack(out, axis=1)


def master(x, loudness):
    x = equalize(np.concatenate([x[-SR:], x]))[SR:] # 필터가 자리 잡도록 앞에 끝부분을 이어 붙였다 뗀다
    x = x - x.mean(axis=0)
    rms = np.sqrt((x ** 2).mean())
    x = x * (10 ** (loudness / 20) / max(rms, 1e-9))
    x = np.tanh(x * 1.1) / 1.1
    return x * min(1.0, 0.89 / np.abs(x).max())


# --- 음악 --------------------------------------------------------------------

def strum(song, names, bars, pattern="x.xo.oxo", octave=4, gain=0.16, pan=-0.35, voice=ukulele):
    """우쿨렐레 스트로크. 줄마다 아주 조금씩 늦게 울린다."""
    step = song.bar_beats / len(pattern)
    for start, span, name in song.chords(names, bars):
        notes = chord(name, octave)
        notes.append(notes[0] * 2)
        for i, c in enumerate(pattern):
            beat = i * step
            if c == "." or beat >= song.bar_beats:
                continue
            where = (start // song.bar_beats) * song.bar_beats + beat
            if not start <= where < start + span:
                continue
            order = notes if c == "x" else notes[::-1]
            for j, f in enumerate(order):
                song.put(voice(f, step * song.beat, 1.0 if c == "x" else 0.7), where + j * 0.012 / song.beat, gain, pan, 0.12)


def bass_line(song, names, bars, pattern, octave=2, gain=0.42, voice=bass):
    """pattern: (박, 길이, 화음의 몇 번째 음). 화음이 반 마디씩 바뀌어도 알아서 맞춘다."""
    for start, span, name in song.chords(names, bars):
        notes = chord(name, octave)
        for beat, length, degree in pattern:
            if beat < span:
                f = notes[degree % len(notes)] * (2 if degree >= len(notes) else 1)
                song.put(voice(f, length * song.beat), start + beat, gain, 0.0, 0.04)


def coast():
    """등대 해안: 우쿨렐레와 마림바, 휘파람이 어울리는 햇살 가득한 곡"""
    s = Song(132, 32, 4, swing=0.06)
    a = "C | C | F | G | C | Am | F G | C"
    b = "F | G | Em | Am | Dm | G | C | G"
    tune = """G4:.5 C5:.5 E5:1 D5:.5 C5:.5 E5:1 | G5:1.5 E5:.5 C5:1 -:1 | A4:.5 C5:.5 F5:1 E5:.5 F5:.5 A5:1 | G5:1.5 F5:.5 D5:1 -:1 |
        E5:.5 G5:.5 C6:1 B5:.5 A5:.5 G5:1 | A5:1 E5:.5 C5:.5 D5:.5 E5:.5 -:1 | F5:.5 E5:.5 D5:.5 C5:.5 D5:.5 E5:.5 F5:.5 D5:.5 | C5:1.5 G4:.5 C5:1 -:1"""
    bridge = """C6:1.5 A5:.5 F5:1 A5:1 | B5:1.5 G5:.5 D5:1 G5:1 | G5:1.5 E5:.5 B4:1 E5:1 | A5:2 -:.5 C5:.5 D5:.5 E5:.5 |
        F5:1 D5:.5 F5:.5 A5:1 G5:.5 F5:.5 | E5:1 D5:.5 E5:.5 G5:1 F5:.5 D5:.5 | E5:.5 D5:.5 C5:1 G4:1 C5:1 | D5:1 E5:1 G5:2"""
    answer = """-:2 C5:.5 F5:.5 A5:1 | -:2 D5:.5 G5:.5 B5:1 | -:2 B4:.5 E5:.5 G5:1 | -:2 C5:.5 E5:.5 A5:1 |
        -:2 A4:.5 D5:.5 F5:1 | -:2 B4:.5 D5:.5 G5:1 | -:2 C5:.5 E5:.5 G5:1 | -:1 B4:.5 D5:.5 G5:1 -:1"""
    for i, names in enumerate((a, a, b, a)):
        strum(s, names, i * 8)
        bass_line(s, names, i * 8, [(0, 0.9, 0), (1.5, 0.45, 2), (2, 0.9, 0), (3, 0.45, 2), (3.5, 0.45, 1)])
    s.melody(marimba, tune, 0, 0.34, 0.2)
    s.melody(whistle, tune, 8, 0.27, 0.0)
    s.melody(marimba, tune, 8, 0.14, 0.35, shift=0.5)
    s.melody(whistle, bridge, 16, 0.27, 0.0)
    s.melody(marimba, answer, 16, 0.2, 0.4)
    s.melody(whistle, tune, 24, 0.24, -0.1)
    s.melody(marimba, tune, 24, 0.24, 0.25)
    everything, rest = range(32), range(4, 32)
    s.drum(kick, "x...x...", everything, 0.42)
    s.drum(shaker, "xoxoxoxo", everything, 0.22, 0.5)
    s.drum(snare, "..x...x.", rest, 0.16)
    s.drum(clap, "..x...x.", range(16, 32), 0.16, -0.2)
    s.drum(woodblock, "...x..x.", range(8, 16), 0.12, -0.5)
    s.drum(hat, "x.x.x.x.", range(16, 24), 0.18, 0.4)
    return s.render()


def maple():
    """단풍 협곡: 8분의 6박자 숲속 춤곡. 바이올린과 통기타, 손북"""
    s = Song(120 * 3, 64, 6) # 박 단위 = 8분음표
    a = "G | G | C | D | G | Em | C D | G"
    b = "Em | Em | D | D | C | G | Am D | G"
    c = "C | G | Am | Em | C | G | D | D"
    tune = """B4:2 D5:1 G5:2 D5:1 | B4:1 C5:1 D5:1 B4:2 G4:1 | C5:2 E5:1 G5:2 E5:1 | A4:1 B4:1 C5:1 A4:2 D5:1 |
        B4:2 D5:1 G5:2 A5:1 | B5:1 A5:1 G5:1 E5:2 G5:1 | E5:1 D5:1 C5:1 A4:1 B4:1 C5:1 | B4:2 A4:1 G4:3"""
    turn = """E5:2 G5:1 B5:2 G5:1 | E5:1 F#5:1 G5:1 F#5:2 E5:1 | D5:2 F#5:1 A5:2 F#5:1 | D5:1 E5:1 F#5:1 E5:2 D5:1 |
        C5:2 E5:1 G5:2 E5:1 | B4:2 D5:1 G5:2 D5:1 | C5:1 B4:1 A4:1 D5:1 C5:1 A4:1 | G4:3 G4:2 -:1"""
    calm = """E5:4 G5:2 | D5:4 B4:2 | C5:4 E5:2 | B4:4 G4:2 | E5:4 G5:2 | B5:4 G5:2 | A5:3 F#5:3 | D5:4 -:2"""
    order = [a, a, b, b, a, a, c, c]
    for i, names in enumerate(order):
        quiet = names is c
        for start, span, name in s.chords(names, i * 8):
            notes = chord(name, 3)
            for beat in np.arange(0, span, 3): # 쿵-짝 쿵-짝
                s.put(bass(chord(name, 2)[0 if beat % 6 == 0 else 2], 1.6 * s.beat), start + beat, 0.4, 0, 0.04)
                for j, f in enumerate(notes):
                    s.put(ukulele(f, 1.0 * s.beat, 0.8), start + beat + 2 + j * 0.03, 0.15, -0.35, 0.12)
            if quiet:
                for f in chord(name, 4):
                    s.put(pad(f, span * s.beat), start, 0.5, 0.2, 0.4)
    s.melody(fiddle, tune, 0, 0.3, 0.1)
    s.melody(fiddle, tune, 8, 0.3, 0.1)
    s.melody(whistle, tune, 8, 0.13, -0.25, shift=2.0)
    s.melody(fiddle, turn, 16, 0.3, 0.1)
    s.melody(fiddle, turn, 24, 0.27, 0.15)
    s.melody(whistle, turn, 24, 0.17, -0.25)
    s.melody(whistle, tune, 32, 0.28, -0.05)
    s.melody(pizz, tune, 32, 0.2, 0.4)
    s.melody(fiddle, tune, 40, 0.3, 0.1)
    s.melody(whistle, tune, 40, 0.13, -0.25, shift=2.0)
    s.melody(whistle, calm, 48, 0.3, 0.0, send=0.4)
    s.melody(fiddle, calm, 56, 0.24, 0.1, send=0.35)
    s.melody(whistle, calm, 56, 0.16, -0.2, send=0.4)
    lively = [b for b in range(64) if b < 48]
    s.drum(frame_drum, "x..o.o", range(64), 0.4)
    s.drum(shaker, "xooxoo", lively, 0.2, 0.45)
    s.drum(tambourine, "...x..", range(8, 48), 0.24, -0.4)
    s.drum(clap, "...x..", list(range(24, 32)) + list(range(40, 48)), 0.16, 0.2)
    s.drum(woodblock, "x.....", range(48, 64), 0.1, 0.4)
    return s.render()


def neon():
    """네온 고가: 반짝이는 신시사이저와 쿵쿵 네 박. 저녁이지만 신나게"""
    s = Song(126, 32, 4)
    a = "F | G | Am | C | F | G | Em | Am"
    b = "Dm | Am | G | C | Dm | Am | F | G"
    tune = """A4:.5 C5:.5 F5:.75 E5:.25 -:.5 C5:.5 A4:1 | B4:.5 D5:.5 G5:.75 F5:.25 -:.5 D5:.5 B4:1 | C5:.5 E5:.5 A5:.75 G5:.25 -:.5 E5:.5 C5:1 | G5:1.5 E5:.5 D5:.5 E5:.5 G5:1 |
        A5:1 G5:.5 F5:.5 -:.5 C5:.5 F5:1 | G5:1 F5:.5 D5:.5 -:.5 B4:.5 D5:1 | E5:.75 G5:.75 B5:.5 A5:.5 G5:.5 E5:1 | A5:2 -:1 E5:.5 G5:.5"""
    bridge = """F5:1.5 E5:.5 D5:1 A4:1 | E5:1.5 D5:.5 C5:1 A4:1 | D5:1 B4:.5 D5:.5 G5:1 D5:1 | E5:3 -:1 |
        F5:1.5 E5:.5 D5:1 F5:1 | A5:1.5 G5:.5 E5:1 C5:1 | F5:1 A5:1 C6:1 A5:1 | B5:2 G5:1 D5:1"""
    for i, names in enumerate((a, a, b, a)):
        for start, span, name in s.chords(names, i * 8):
            for f in chord(name, 4):
                for beat in range(4): # 북이 칠 때마다 숨을 쉬는 화음
                    s.put(pad(f, 0.8 * s.beat), start + beat + 0.25, 0.42, 0.0, 0.3)
            notes = chord(name, 5)
            notes = [notes[0], notes[1], notes[2], notes[0] * 2]
            for k in range(16): # 반짝이는 분산화음
                f = notes[(k * 3) % 4] if i % 2 else notes[[0, 1, 2, 3, 2, 1, 2, 1][k % 8]]
                s.put(pizz(f, 0.2, 0.9 if k % 4 == 0 else 0.6), start + k * 0.25, 0.13, 0.55 if k % 2 else -0.55, 0.35)
            low = chord(name, 2)[0]
            for k in range(8):
                s.put(synth_bass(low * (2 if k % 4 == 3 else 1), 0.42 * s.beat), start + k * 0.5, 0.34, 0.0, 0.03)
    s.melody(synth_lead, tune, 0, 0.26, 0.0, send=0.35)
    s.melody(synth_lead, tune, 8, 0.26, -0.1, send=0.35)
    s.melody(bells, tune, 8, 0.14, 0.3, shift=2.0)
    s.melody(bells, bridge, 16, 0.32, 0.0, send=0.4)
    s.melody(synth_lead, bridge, 20 - 4, 0.12, -0.2, send=0.4, shift=0.5)
    s.melody(synth_lead, tune, 24, 0.27, 0.0, send=0.35)
    s.melody(synth_lead, tune, 24, 0.12, 0.35, shift=2.0)
    s.drum(kick, "x.x.x.x.", [b for b in range(32) if b not in (16, 17)], 0.5)
    s.drum(clap, "..x...x.", range(32), 0.26)
    s.drum(hat, ".x.x.x.x", range(32), 0.28, 0.3)
    s.drum(hat, "oooooooooooooooo", range(8, 32), 0.12, -0.35)
    s.drum(snare, "............o.ox", [7, 15, 23, 31], 0.2)
    return s.render()


def snow():
    """설산 호수: 종소리와 뜯는 현, 썰매 방울이 울리는 상쾌한 행진곡"""
    s = Song(140, 32, 4)
    a = "D | A | Bm | G | D | G | A | D"
    b = "G | D | Em | A | G | D | Em A | D"
    tune = """F#5:.5 A5:.5 D6:1 A5:.5 F#5:.5 A5:1 | E5:.5 A5:.5 C#6:1 A5:.5 E5:.5 A5:1 | D5:.5 F#5:.5 B5:1 A5:.5 F#5:.5 D5:1 | G5:1 B5:.5 A5:.5 G5:1 D5:1 |
        F#5:.5 A5:.5 D6:1 C#6:.5 B5:.5 A5:1 | B5:1 A5:.5 G5:.5 B5:1 D6:1 | C#6:.5 B5:.5 A5:.5 G5:.5 F#5:.5 E5:.5 C#5:1 | D5:1 A5:1 D6:1 -:1"""
    bridge = """B5:1.5 A5:.5 G5:1 B5:1 | A5:1.5 G5:.5 F#5:1 A5:1 | G5:1.5 F#5:.5 E5:1 G5:1 | E5:1 C#5:.5 E5:.5 A5:2 |
        B5:1 D6:1 B5:.5 A5:.5 G5:1 | F#5:1 A5:1 D6:2 | E5:.5 G5:.5 B5:1 A5:.5 G5:.5 E5:1 | D5:1 F#5:.5 A5:.5 D6:1 -:1"""
    for i, names in enumerate((a, a, b, a)):
        bass_line(s, names, i * 8, [(0, 0.8, 0), (1, 0.4, 2), (2, 0.8, 0), (3, 0.4, 2)], gain=0.4)
        for start, span, name in s.chords(names, i * 8):
            notes = chord(name, 4)
            for beat in np.arange(0.5, span, 1.0):
                for f in notes:
                    s.put(pizz(f, 0.3, 0.8), start + beat, 0.16, -0.3, 0.2)
            if i >= 1:
                for f in notes:
                    s.put(pad(f, span * s.beat), start, 0.4, 0.15, 0.4)
    s.melody(bells, tune, 0, 0.32, 0.05, send=0.4)
    s.melody(bells, tune, 8, 0.28, 0.1, send=0.4)
    s.melody(whistle, tune, 8, 0.16, -0.2, shift=0.5)
    s.melody(whistle, bridge, 16, 0.27, 0.0, send=0.35)
    s.melody(bells, bridge, 16, 0.13, 0.4, send=0.4)
    s.melody(bells, tune, 24, 0.28, 0.1, send=0.4)
    s.melody(brass, tune, 24, 0.14, -0.15, shift=0.5)
    s.drum(kick, "x...x...", range(32), 0.4)
    s.drum(sleigh, "xoxoxoxo", range(32), 0.42, 0.35)
    s.drum(snare, "..o...ox", range(8, 32), 0.15)
    s.drum(woodblock, "x..x..x.", range(16, 24), 0.1, -0.45)
    return s.render()


def menu():
    """메뉴: 느긋하게 흔들리는 곡"""
    s = Song(104, 24, 4, swing=0.1)
    a = "F | Dm | Bb | C | F | Dm | Gm C | F"
    b = "Bb | F | Gm | C | Bb | F | G7 | C"
    tune = """A4:1 C5:.5 A4:.5 F5:1.5 C5:.5 | D5:1 F5:.5 D5:.5 A4:2 | Bb4:1 D5:.5 Bb4:.5 F5:1.5 D5:.5 | E5:1 D5:.5 C5:.5 G4:2 |
        A4:1 C5:.5 A4:.5 F5:1.5 G5:.5 | A5:1 F5:.5 D5:.5 F5:2 | G5:.5 F5:.5 D5:1 E5:.5 D5:.5 C5:1 | F5:2 -:2"""
    bridge = """D5:1.5 F5:.5 Bb5:1 A5:1 | C5:1.5 F5:.5 A5:2 | Bb4:1.5 D5:.5 G5:1 F5:1 | E5:3 -:1 |
        D5:1.5 F5:.5 Bb5:1 C6:1 | A5:1 F5:1 C5:2 | B4:1 D5:1 F5:1 D5:1 | E5:1 F5:1 G5:2"""
    for i, names in enumerate((a, b, a)):
        strum(s, names, i * 8, "x..ox.xo", gain=0.15)
        bass_line(s, names, i * 8, [(0, 1.4, 0), (2, 0.9, 2), (3, 0.9, 1)], gain=0.4)
    s.melody(marimba, tune, 0, 0.34, 0.1)
    s.melody(whistle, bridge, 8, 0.26, 0.0)
    s.melody(bells, bridge, 8, 0.1, 0.4, shift=2.0)
    s.melody(marimba, tune, 16, 0.26, 0.2)
    s.melody(whistle, tune, 16, 0.19, -0.1)
    s.drum(kick, "x...x...", range(24), 0.34)
    s.drum(shaker, "xoxoxoxo", range(24), 0.18, 0.45)
    s.drum(woodblock, "..x...x.", range(24), 0.14, -0.4)
    return s.render(-19.5)


def podium():
    """시상대: 모두를 축하하는 나팔 소리"""
    s = Song(120, 16, 4)
    names = "C | F | G | C | Am | F | G | C"
    tune = """G4:.5 G4:.25 G4:.25 C5:1 E5:1 G5:1 | A5:1.5 G5:.5 F5:1 A5:1 | G5:1.5 F5:.5 D5:1 G5:1 | E5:1 C5:1 G5:2 |
        C6:1.5 B5:.5 A5:1 E5:1 | F5:1 A5:1 C6:2 | B5:.5 A5:.5 G5:1 D5:.5 E5:.5 F5:1 | E5:1 C5:1 C6:1 -:1"""
    under = """E4:.5 E4:.25 E4:.25 G4:1 C5:1 E5:1 | F5:1.5 E5:.5 C5:1 F5:1 | D5:1.5 D5:.5 B4:1 D5:1 | C5:1 G4:1 E5:2 |
        E5:1.5 E5:.5 C5:1 C5:1 | C5:1 F5:1 A5:2 | G5:.5 F5:.5 D5:1 B4:.5 C5:.5 D5:1 | C5:1 G4:1 E5:1 -:1"""
    for i in range(2):
        strum(s, names, i * 8, "x.xox.xo", gain=0.13)
        bass_line(s, names, i * 8, [(0, 0.9, 0), (1, 0.9, 2), (2, 0.9, 0), (3, 0.9, 1)], gain=0.42)
        s.melody(brass, tune, i * 8, 0.3, 0.1)
        s.melody(brass, under, i * 8, 0.18, -0.25)
    s.melody(bells, tune, 8, 0.2, 0.35, shift=2.0)
    s.drum(kick, "x...x...", range(16), 0.45)
    s.drum(snare, "..x...x.", range(16), 0.22)
    s.drum(snare, "............oooo", [7, 15], 0.18)
    s.drum(tambourine, "xoxoxoxo", range(16), 0.22, 0.4)
    s.drum(clap, "..x...x.", range(8, 16), 0.2, -0.2)
    return s.render()


# --- 효과음 ------------------------------------------------------------------

def fade(x, attack=0.004, release=0.02):
    n = len(x)
    x = x.copy()
    a, r = min(int(attack * SR), n), min(int(release * SR), n)
    x[:a] *= np.linspace(0, 1, a)
    x[-r:] *= np.linspace(1, 0, r)
    return x


def sweep(f0, f1, dur, curve=1.0):
    t = times(dur)
    f = f0 + (f1 - f0) * (t / dur) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def whoosh(dur, low, high, peak=0.35):
    """바람 소리: 잡음의 밝기가 올라갔다 내려온다"""
    n = int(dur * SR)
    t = np.linspace(0, 1, n)
    env = np.interp(t, [0, peak, 1], [0, 1, 0]) ** 1.6
    x = noise(n)
    dark, bright = filt(x, "band", [low * 0.6, low * 1.8]), filt(x, "band", [high * 0.6, min(high * 1.6, 18000)])
    return (dark * (1 - env) + bright * env) * env


def layer(*parts):
    """(시작 초, 파형) 들을 겹친다"""
    n = max(int(at * SR) + len(x) for at, x in parts)
    out = np.zeros(n)
    for at, x in parts:
        i = int(at * SR)
        out[i:i + len(x)] += x
    return out


def loopable(x, blend=0.12):
    """앞뒤를 겹쳐 끊김 없이 도는 소리로 만든다"""
    k = int(blend * SR)
    out = x[k:].copy()
    ramp = np.linspace(0, 1, k)
    out[-k:] = x[-k:] * np.sqrt(1 - ramp) + x[:k] * np.sqrt(ramp)
    return out


def sfx_engine():
    # 도는 길이 안에 주기가 딱 맞아떨어지게 해서 이음매를 없앤다
    n = SR
    t = np.arange(n) / SR
    x = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(40, 0.35, 0), (80, 1.0, 0.4), (120, 0.55, 1.1), (160, 0.5, 0.2), (240, 0.32, 0.9), (320, 0.2, 2.0), (480, 0.1, 0.3), (640, 0.06, 1.0)])
    putter = 1 + 0.35 * np.sin(2 * np.pi * 20 * t) + 0.15 * np.sin(2 * np.pi * 10 * t)
    return x * putter, 0.45


def sfx_drift():
    x = filt(noise(int(1.3 * SR)), "band", [1300, 3400])
    t = np.arange(len(x)) / SR
    return loopable(x * (0.8 + 0.2 * np.sin(2 * np.pi * 11 * t)), 0.2), 0.3


def sfx_charge():
    return fade(bells(hz("A5"), 0.2)[:int(0.45 * SR)], 0.002, 0.2), 0.5


def sfx_boost():
    return fade(layer((0, whoosh(0.75, 500, 4200, 0.25) * 1.2), (0, sweep(260, 880, 0.4, 0.7) * np.linspace(0.5, 0, int(0.4 * SR)) ** 1.2))), 0.7


def sfx_chili():
    t = times(1.3)
    crackle = filt(noise(len(t)) * (rng.random(len(t)) > 0.985), "band", [600, 6000]) * 7 * np.exp(-t * 1.6)
    roar = filt(noise(len(t)), "low", 700) * np.exp(-t * 2.2) * 1.4
    return fade(layer((0, whoosh(0.9, 400, 3200, 0.2) * 1.2), (0, roar * np.minimum(t / 0.05, 1)), (0, crackle), (0, sweep(180, 620, 0.5) * np.linspace(0.45, 0, int(0.5 * SR))))), 0.75


def sfx_orb():
    x = layer((0, bells(hz("E6"), 0.2) * 0.8), (0.045, bells(hz("B6"), 0.2) * 0.6), (0, whoosh(0.16, 1800, 7000, 0.3) * 0.25))
    return fade(x[:int(0.5 * SR)], 0.002, 0.25), 0.5


def sfx_item():
    notes = ["C5", "E5", "G5", "C6", "E6"]
    return fade(layer(*[(i * 0.065, bells(hz(n), 0.3) * (0.7 + 0.08 * i)) for i, n in enumerate(notes)])[:int(1.3 * SR)], 0.002, 0.5), 0.65


def sfx_shield():
    t = times(0.5)
    wobble = np.sin(2 * np.pi * np.cumsum(420 + 260 * t / 0.5 + 60 * np.sin(2 * np.pi * 13 * t)) / SR) * np.exp(-t * 5)
    return fade(layer((0, wobble), (0.1, sweep(700, 1500, 0.16) * np.linspace(0.6, 0, int(0.16 * SR))), (0.22, sweep(900, 1900, 0.14) * np.linspace(0.5, 0, int(0.14 * SR))))), 0.55


def sfx_drop():
    t = times(0.42)
    glob = np.sin(2 * np.pi * np.cumsum(330 * np.exp(-t * 7) + 90) / SR) * np.exp(-t * 9)
    squish = filt(noise(len(t)), "band", [350, 1500]) * np.exp(-t * 16)
    return fade(layer((0, glob), (0, squish * 0.7), (0.09, sweep(500, 220, 0.12) * np.linspace(0.4, 0, int(0.12 * SR))))), 0.6


def sfx_throw():
    return fade(layer((0, whoosh(0.45, 900, 5200, 0.3) * 1.1), (0, sweep(620, 1250, 0.3) * np.linspace(0.3, 0, int(0.3 * SR))))), 0.5


def sfx_magnet():
    t = times(1.1)
    hum = np.sin(2 * np.pi * np.cumsum(170 + 130 * t / 1.1 + 26 * np.sin(2 * np.pi * 15 * t)) / SR)
    x = (hum + 0.4 * np.sign(hum) * 0.5) * np.interp(t, [0, 0.08, 0.8, 1.1], [0, 1, 0.8, 0])
    return fade(filt(x, "low", 2600)), 0.5


def sfx_boing():
    t = times(0.65)
    f = 210 + 230 * np.minimum(t / 0.18, 1) + 55 * np.sin(2 * np.pi * 14 * t) * np.exp(-t * 4)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR)
    x = (x + 0.3 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.exp(-t * 4.8)
    return fade(x), 0.65


def sfx_clock():
    parts = []
    for i in range(5):
        parts.append((i * 0.17, woodblock(1250 if i % 2 == 0 else 930) * (1 - 0.12 * i)))
    t = times(0.9)
    slow = np.sin(2 * np.pi * np.cumsum(900 * np.exp(-t * 1.6) + 140) / SR) * np.exp(-t * 2.6) * 0.45
    return fade(layer(*parts, (0.1, slow))), 0.6


def sfx_club():
    """뚝, 딱! 하고 금은보화가 쏟아진다. 두 번째 소리가 방망이가 내려치는 순간(0.34초)에 맞는다"""
    shine = [(0.36 + i * 0.05, bells(hz(n), 0.25) * 0.5) for i, n in enumerate(["C6", "E6", "G6", "C7", "E7"])]
    thump = frame_drum(110, 16) * 0.8
    return fade(layer((0.06, woodblock(620) * 0.9), (0.34, woodblock(930) * 1.2), (0.34, thump), *shine)[:int(1.3 * SR)], 0.002, 0.4), 0.65


def sfx_gong():
    """징: 어긋난 배음이 서로 울렁이며 길게 남는다"""
    t = times(2.4)
    x = np.zeros(len(t))
    for ratio, amp, decay in [(1, 1.0, 1.1), (1.007, 0.7, 1.2), (1.49, 0.5, 1.7), (2.01, 0.55, 1.9), (2.74, 0.4, 2.6), (3.38, 0.32, 3.2), (4.07, 0.22, 4.0), (5.3, 0.16, 5.5)]:
        bend = 1 + 0.02 * np.exp(-t * 6)
        x += amp * np.sin(2 * np.pi * np.cumsum(138 * ratio * bend) / SR + ratio) * np.exp(-t * decay)
    crash = filt(noise(len(t)), "band", [700, 4200]) * np.exp(-t * 9) * 0.5
    return fade(x * np.minimum(t / 0.012, 1) + crash, 0.002, 0.7), 0.7


def sfx_talisman():
    """종이가 파르르 떨리고 휙 사라진다"""
    t = times(0.5)
    flutter = filt(noise(len(t)), "band", [2400, 7000]) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 34 * t))) * np.exp(-t * 9) * 0.6
    zip_ = sweep(380, 2300, 0.26, 1.6) * np.linspace(0.2, 0.8, int(0.26 * SR)) * 0.6
    return fade(layer((0, flutter), (0, whoosh(0.5, 700, 6500, 0.45) * 1.3), (0, fade(zip_)), (0.27, bells(hz("A6"), 0.2) * 0.35))[:int(0.95 * SR)], 0.002, 0.35), 0.6


def sfx_gourd():
    """데굴데굴 굴러가기 시작하는 묵직한 통소리"""
    t = times(0.9)
    rumble = filt(noise(len(t)), "low", 420) * (0.55 + 0.45 * np.sin(2 * np.pi * (9 + 7 * t) * t)) * np.interp(t, [0, 0.08, 0.5, 0.9], [0, 1, 0.8, 0]) * 2.2
    knocks = [(i * 0.13, woodblock(300 + 25 * i) * (0.9 - 0.12 * i)) for i in range(5)]
    return fade(layer((0, rumble), *knocks)), 0.6


def sfx_gourd_pop():
    """쩍! 갈라지고 엽전이 짤랑거린다"""
    t = times(0.2)
    crack = filt(noise(len(t)), "band", [500, 4500]) * np.exp(-t * 34) * 1.4 + np.sin(2 * np.pi * np.cumsum(420 * np.exp(-t * 14) + 120) / SR) * np.exp(-t * 18)
    clink = [(0.07 + 0.055 * i + rng.uniform(0, 0.02), bells(hz(n), 0.08) * 0.4) for i, n in enumerate(["B6", "E7", "C#7", "F#7", "B6", "E7"])]
    return fade(layer((0, crack), *clink)[:int(1.0 * SR)], 0.001, 0.35), 0.6


def sfx_magpie():
    """깍깍깍, 푸드덕"""
    parts = []
    for at, f, dur in [(0.0, 1500, 0.1), (0.13, 1560, 0.1), (0.26, 1480, 0.12), (0.62, 1540, 0.1), (0.75, 1450, 0.13)]:
        t = times(dur)
        tone = np.sign(np.sin(2 * np.pi * np.cumsum(f * (1 - 0.25 * t / dur)) / SR))
        rasp = (0.55 + 0.45 * np.sin(2 * np.pi * 95 * t))
        parts.append((at, filt((tone + noise(len(t)) * 0.6) * rasp * np.sin(np.pi * t / dur) ** 0.6, "band", [1100, 4800]) * 0.7))
    t = times(1.1)
    wings = filt(noise(len(t)), "band", [250, 1500]) * np.maximum(np.sin(2 * np.pi * 10 * t), 0) ** 2 * np.interp(t, [0, 0.1, 0.7, 1.1], [0, 1, 0.8, 0]) * 1.4
    return fade(layer((0, wings), *parts)), 0.5


def sfx_cloud():
    """우르릉, 쏴아"""
    t = times(1.6)
    roll = filt(noise(len(t)), "low", 190) * (0.6 + 0.4 * np.sin(2 * np.pi * 7.3 * t + 2 * np.sin(2 * np.pi * 1.7 * t))) * np.exp(-t * 2.2) * 5
    rain = filt(noise(len(t)), "high", 3200) * np.interp(t, [0, 0.35, 1.1, 1.6], [0, 1, 0.8, 0]) * 0.28
    return fade(layer((0, roll * np.minimum(t / 0.05, 1)), (0, rain))), 0.55


def sfx_hit():
    t = times(0.5)
    pop = np.sin(2 * np.pi * np.cumsum(620 * np.exp(-t * 9) + 150) / SR) * np.exp(-t * 8)
    stars = [(0.08 + i * 0.07, bells(hz(n), 0.1) * 0.3) for i, n in enumerate(["G6", "E6", "C6"])]
    return fade(layer((0, pop), *stars)[:int(0.95 * SR)], 0.002, 0.3), 0.6


def sfx_bump():
    t = times(0.26)
    return fade(np.sin(2 * np.pi * np.cumsum(70 + 120 * np.exp(-t * 30)) / SR) * np.exp(-t * 14) + filt(noise(len(t)), "low", 1300) * np.exp(-t * 30) * 0.7), 0.6


def sfx_land():
    t = times(0.24)
    return fade(np.sin(2 * np.pi * np.cumsum(60 + 70 * np.exp(-t * 25)) / SR) * np.exp(-t * 16) + filt(noise(len(t)), "band", [300, 2200]) * np.exp(-t * 26) * 0.35), 0.45


def sfx_count():
    t = times(0.32)
    return fade((np.sin(2 * np.pi * 523.25 * t) + 0.35 * np.sin(2 * np.pi * 1046.5 * t) + 0.12 * np.sin(2 * np.pi * 1569.75 * t)) * np.exp(-t * 7)), 0.6


def sfx_go():
    t = times(0.85)
    x = sum(np.sin(2 * np.pi * hz(n) * t) + 0.3 * np.sin(4 * np.pi * hz(n) * t) for n in ("C6", "E6", "G5"))
    return fade(x * np.exp(-t * 3.6)), 0.7


def jingle(notes, voice=brass, loud=0.7, extra=()):
    parts = [(at, voice(hz(n), dur) * vol) for n, at, dur, vol in notes]
    x = layer(*parts, *extra)
    t = times(0.9)
    ir = filt(noise(len(t)) * np.exp(-t * 6), "band", [300, 6000])
    ir /= np.sqrt((ir ** 2).sum())
    ring = fftconvolve(x, ir) * 0.22
    ring[:len(x)] += x
    return fade(ring, 0.003, 0.4), loud


def sfx_lap():
    return jingle([("G5", 0, 0.12, 0.7), ("C6", 0.12, 0.12, 0.75), ("E6", 0.24, 0.35, 0.8)], bells, 0.6)


def sfx_final_lap():
    b = 0.13
    line = [("G4", 0, b, 1), ("C5", b, b, 1), ("E5", 2 * b, b, 1), ("G5", 3 * b, b, 1), ("E5", 4 * b, b, 1), ("G5", 5 * b, b * 3.2, 1.1)]
    low = [("C4", 0, b * 2.5, 0.6), ("G4", 5 * b, b * 3, 0.6), ("C5", 5 * b, b * 3, 0.6)]
    return jingle(line + low, brass, 0.7)


def sfx_win():
    b = 0.15
    line = [("C5", 0, b, 1), ("C5", b, b, 0.9), ("C5", 2 * b, b, 0.9), ("E5", 3 * b, b * 2, 1), ("D5", 5 * b, b, 0.9), ("E5", 6 * b, b, 1), ("G5", 7 * b, b * 2, 1), ("C6", 9 * b, b * 6, 1.15)]
    under = [("E4", 0, b * 2.6, 0.55), ("G4", 3 * b, b * 2, 0.55), ("F4", 5 * b, b * 2, 0.55), ("B4", 7 * b, b * 2, 0.55), ("E5", 9 * b, b * 6, 0.7), ("G5", 9 * b, b * 6, 0.6), ("C4", 9 * b, b * 6, 0.7)]
    stars = [(9 * b + i * 0.06, bells(hz(n), 0.2) * 0.35) for i, n in enumerate(["C6", "E6", "G6", "C7"])]
    return jingle(line + under, brass, 0.75, stars)


def sfx_finish():
    b = 0.16
    line = [("G4", 0, b, 1), ("C5", b, b, 1), ("D5", 2 * b, b, 1), ("E5", 3 * b, b * 2, 1), ("C5", 5 * b, b, 0.9), ("G5", 6 * b, b * 5, 1.05)]
    under = [("C4", 0, b * 2.6, 0.5), ("G4", 3 * b, b * 2, 0.5), ("E5", 6 * b, b * 5, 0.6), ("C5", 6 * b, b * 5, 0.6)]
    return jingle(line + under, brass, 0.7)


def sfx_move():
    return fade(marimba(hz("A5"), 0.1)[:int(0.12 * SR)], 0.001, 0.06), 0.35


def sfx_ok():
    return fade(layer((0, marimba(hz("C6"), 0.1) * 0.8), (0.07, marimba(hz("G6"), 0.1)))[:int(0.4 * SR)], 0.001, 0.2), 0.5


def sfx_back():
    return fade(layer((0, marimba(hz("G5"), 0.1) * 0.8), (0.07, marimba(hz("C5"), 0.1)))[:int(0.35 * SR)], 0.001, 0.2), 0.45


def sfx_coin():
    return fade(layer((0, bells(hz("B5"), 0.1) * 0.8), (0.07, bells(hz("E6"), 0.3)))[:int(0.6 * SR)], 0.001, 0.3), 0.5


def sfx_sticker():
    t = times(0.09)
    pop = np.sin(2 * np.pi * np.cumsum(300 + 900 * t / 0.09) / SR) * np.exp(-t * 20)
    shine = [(0.08 + i * 0.05, bells(hz(n), 0.3) * 0.5) for i, n in enumerate(["G5", "B5", "D6", "G6"])]
    return fade(layer((0, pop), *shine)[:int(1.0 * SR)], 0.001, 0.4), 0.6


def sfx_firework():
    t = times(1.1)
    boom = np.sin(2 * np.pi * np.cumsum(55 + 90 * np.exp(-t * 18)) / SR) * np.exp(-t * 6)
    crackle = filt(noise(len(t)) * (rng.random(len(t)) > 0.99), "high", 2500) * 6 * np.exp(-t * 3.2) * (t > 0.08)
    return fade(layer((0, boom), (0, filt(noise(len(t)), "low", 1500) * np.exp(-t * 14) * 0.6), (0, crackle))), 0.5


def sfx_cheer():
    """박수: 손뼉 소리를 수백 번 흩뿌린다. 앞뒤를 이어 계속 돌릴 수 있다."""
    n = int(5.4 * SR)
    out = np.zeros(n + SR)
    for _ in range(620):
        i = rng.integers(0, n)
        length = int(rng.uniform(0.015, 0.035) * SR)
        f = rng.uniform(800, 2200)
        x = filt(noise(length), "band", [f, f * 2.4]) * np.exp(-np.arange(length) / length * 5)
        out[i:i + length] += x * rng.uniform(0.3, 1.0)
    return loopable(out[:n], 0.4), 0.4


MUSIC = {f.__name__: f for f in (coast, maple, neon, snow, menu, podium)}
SFX = {name[4:]: f for name, f in list(globals().items()) if name.startswith("sfx_")}
LOOPS = {"engine", "drift", "cheer"} # 이어서 도는 소리는 앞뒤를 줄이지 않는다


def main():
    import soundfile as sf

    names = sys.argv[1:] or [*MUSIC, *SFX]
    (ROOT / "music").mkdir(parents=True, exist_ok=True)
    (ROOT / "sfx").mkdir(parents=True, exist_ok=True)
    for name in names:
        if name in MUSIC:
            x = MUSIC[name]()
            path = ROOT / "music" / f"{name}.ogg"
            with sf.SoundFile(path, "w", SR, 2, format="OGG", subtype="VORBIS") as f:
                for i in range(0, len(x), SR): # 한꺼번에 쓰면 인코더가 멈추는 경우가 있어 나눠 쓴다
                    f.write(x[i:i + SR])
        else:
            x, level = SFX[name]()
            x = x - x.mean()
            x = x / np.abs(x).max() * level
            path = ROOT / "sfx" / f"{name}.wav"
            sf.write(path, x, SR, subtype="PCM_16")
        print(f"{path.relative_to(ROOT)}  {len(x) / SR:.2f}초  최대 {np.abs(x).max():.2f}  평균 {20 * np.log10(np.sqrt((x ** 2).mean())):.1f} dB")


if __name__ == "__main__":
    main()
