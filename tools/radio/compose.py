"""Rebuild Scrap Town's two original radio loops offline with numpy and soundfile."""
from pathlib import Path

import numpy as np
import soundfile as sf


RATE = 24000
LENGTH = 80 * RATE
DIR = Path(__file__).resolve().parents[2] / "audio" / "radio"
TAU = np.pi * 2
sin = np.sin


class Mix:
    def __init__(self, bpm):
        self.beat = 60 / bpm
        self.rng = np.random.default_rng(bpm)
        self.track = np.zeros(LENGTH)

    def note(self, when, voice, key, gain, beats=1, bend=0):
        start = round((when * self.beat + self.rng.uniform(-.009, .009)) * RATE) % LENGTH
        t = np.arange(round(beats * self.beat * RATE)) / RATE
        hz = 440 * 2 ** ((key - 69 + self.rng.normal(0, .018)) / 12)
        phase = TAU * hz * t
        if voice == "guitar":
            # The higher modes die away quickly after the pick hits the string.
            x = np.zeros_like(t)
            for h in range(1, 10):
                mode = sin(phase * h * (1 + .000017 * h**2))
                x += mode * sin(h * .77) / h * np.exp(-t * (1.7 + .28 * h**1.5))
            x += .12 * self.rng.normal(size=len(t)) * np.exp(-190*t)
            x *= 1 - np.exp(-600*t)
        elif voice == "steel":
            phase += TAU * hz * .11 * (2 ** (bend/12) - 1) * (1-np.exp(-t/.11))
            phase += .27 * sin(TAU*4.9*t) * np.minimum(1, t*2)
            x = (sin(phase) + .36*sin(phase*2) + .15*sin(phase*3))
            x *= (1-np.exp(-t*18)) * np.exp(-1.08*t)
        elif voice == "bass":
            x = sin(phase) + .43*sin(2*phase) + .14*sin(3*phase)
            x *= (1-np.exp(-t*95)) * np.exp(-1.6*t)
        elif voice == "brush":
            noise = self.rng.normal(size=len(t))
            x = np.convolve(noise, [.25, .5, .25], mode="same")
            x = (x - np.roll(x, 3)) * np.exp(-key*t) * (1-np.exp(-350*t))
        elif voice == "kick":
            x = sin(phase + 7*(1-np.exp(-90*t))) * np.exp(-17*t)
        elif voice == "keys":
            x = sin(phase + .58*sin(2*phase)*np.exp(-3.2*t))
            x += .19 * sin(phase*2.997) * np.exp(-1.8*t)
            x += .23 * sin(phase*1.003)
            x *= (1-np.exp(-100*t)) * np.exp(-1.12*t)
        elif voice == "pad":
            x = sin(phase) + .6*sin(phase*.997) + .28*sin(phase*2.003)
            x *= np.sin(np.pi*t/t[-1])**2
        else:
            raise ValueError(voice)
        x *= gain * self.rng.uniform(.91, 1.06) * np.minimum(1, (t[-1]-t)*19)
        # Wrap every note tail across the seam, including humanized early attacks.
        n = min(len(t), LENGTH-start)
        self.track[start:start+n] += x[:n]
        self.track[:len(t)-n] += x[n:]

    def render(self, name, decay, wet):
        # Circular convolution retains reflections at the start of the loop.
        time = np.arange(LENGTH)/RATE
        room = self.rng.normal(size=LENGTH) * np.exp(-time/decay)
        room[time < .027] = 0
        room /= np.linalg.norm(room)
        freq = np.fft.rfftfreq(LENGTH, 1/RATE)
        eq = (1 - 1/(1+(freq/42)**4)) / (1 + (freq/6800)**4)
        mix = np.fft.irfft(np.fft.rfft(self.track) * (1+wet*np.fft.rfft(room)) * eq)
        mix = np.tanh(mix * .22 / np.std(mix))
        mix *= min(.84/np.max(abs(mix)), .168/np.std(mix))
        path = DIR / (name + ".ogg")
        DIR.mkdir(exist_ok=True, parents=True)
        # Feed the Vorbis encoder in small blocks even for a long broadcast.
        with sf.SoundFile(path, "w", RATE, 1, subtype="VORBIS", compression_level=.53) as out:
            for start in range(0, LENGTH, 4096):
                out.write(mix[start:start+4096])
        check, rate = sf.read(path)
        assert check.shape == (LENGTH,) and rate == RATE and np.max(abs(check)) < 1
        print(name, "peak", np.max(abs(check)), "RMS", np.std(check),
              "seam delta", abs(check[-1]-check[0]), "bytes", path.stat().st_size)


def frontier():
    # "Dust on the Sills" in G, swung eighths. The steel answers the guitar.
    mix = Mix(96)
    play = mix.note
    chords = {
        "G": (43, 50, 55, 59, 62, 67),
        "C": (36, 48, 52, 55, 60, 64),
        "D": (38, 50, 54, 57, 62, 66),
        "e": (40, 47, 52, 55, 59, 64),
        "a": (45, 48, 52, 57, 60, 64),
    }
    changes = "GCeDGCDGGCeDGCDGeCGeaCDDGCeDGCDG"
    melody = [
        [71, 74, 76, 74, 71], [67, 69, 72, 71, 67], [64, 67, 71, 74], [69],
        [62, 67, 69, 71, 74], [76, 74, 72, 71, 67], [69, 66, 62, 66], [67],
        [76, 79, 83, 81, 79], [76, 72, 67, 69], [71, 69, 67, 62], [64],
        [69, 72, 76, 74, 72], [67, 72, 76, 79], [78, 76, 74, 69], [66, 69, 72],
    ]
    for i, chord in enumerate(changes):
        t = i*4
        root, *strings = chords[chord]
        for j, index in enumerate([0, 2, 4, 2, 1, 3, 4, 2]):
            offset = j//2 + .59*(j%2)
            play(t+offset, "guitar", strings[index], .34 if j%2 else .5, 1.6)
            if i >= 4:
                play(t+offset, "brush", 48, .045 if j%2 else .065, .4)
        play(t, "bass", root, .29, 1.8)
        play(t+2, "bass", root + (7 if root <= 40 else -5), .24, 1.6)
        if i >= 4:
            for k in (0, 2):
                play(t+k, "kick", 35, .29, .65)
                play(t+k+1, "brush", 14, .19, .8)
                for j, key in enumerate(strings[1:]):
                    play(t+k+1+j*.029, "guitar", key, .13, .57)
        phrase = melody[i-8 if 16 <= i < 24 else i%8]
        if i == 30:
            phrase = [74, 72, 69, 66]
        for n, key in enumerate(phrase):
            offset = [0, .59, 1.59, 2, 3][n]
            duration = [1, 1, .6, 1, 1][n] if len(phrase) > 1 else 3.5
            steel = i in range(8, 16) or i >= 24 or len(phrase) == 1
            play(t+offset, "steel" if steel else "guitar", key,
                 .31 if steel else .66, duration, -1.6 if n == 0 else 0)
        if i in (3, 7, 11, 15, 23, 27):
            for n, key in enumerate(strings[1:]):
                play(t+2+n*.5, "guitar", key+12, .39, 1.3)
    mix.render("frontier", .24, .24)


def orbit():
    # "Night Shift" in F sharp minor. Soft keys over long suspended chords.
    mix = Mix(72)
    play = mix.note
    chords = [
        (42, 52, 57, 61, 68), (38, 54, 57, 61, 64),
        (45, 52, 56, 59, 61), (40, 52, 57, 59, 66),
        (35, 50, 54, 57, 61), (38, 52, 57, 61, 66),
        (45, 52, 56, 61, 64), (40, 52, 56, 59, 66),
    ]
    lead = [
        [73, 76, 80], [78, 76, 73], [71, 73], [69, 66, 64],
        [66, 69, 73], [76, 78, 81], [80, 76, 73], [71],
    ]
    for i in range(24):
        t = i*4
        index = i%8
        bass, *keys = chords[index]
        play(t-.85, "pad", bass, .38, 6)
        play(t, "keys", bass, .28, 4)
        for j, key in enumerate(keys):
            play(t-.92+j*.097, "pad", key, .138, 5.8)
            play(t+[0, .5, 1.5, 2.5][j], "keys", key, .22, 3.2)
        for k, key in enumerate(lead[index]):
            offset = ([.5, 2, 3.5] if i < 8 else [0, 1.5, 2.5])[k]
            play(t+offset, "keys", key, .38, 3)
            if i >= 8:
                play(t+offset+.75, "keys", key, .102, 2.5)
        if 8 <= i < 20:
            for k in [0, 2.5]:
                play(t+k, "kick", 34, .25, 1)
            for k in [.5, 1.5, 2.5, 3.5]:
                play(t+k, "brush", 21, .051, .47)
        if i >= 16:
            play(t+1, "pad", keys[-1]+12, .068, 4.5)
    mix.render("orbit", .73, .45)


if __name__ == "__main__":
    frontier()
    orbit()
