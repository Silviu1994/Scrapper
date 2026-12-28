"""The radio's instruments, and the 80-second loop they were first built for."""
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
import soundfile as sf


RATE = 24000
LENGTH = 80 * RATE
TAU = np.pi * 2
RMS = .168
PEAK = .84
sin = np.sin


def equalise(spectrum, freq):
    """Cuts the rumble below the bass and softens the highs."""
    return spectrum * (1 - 1/(1+(freq/42)**4)) / (1 + (freq/6800)**4)


def save(path, mix):
    """Writes an ogg, leaving a file that already sounds exactly the same alone."""
    path.parent.mkdir(exist_ok=True, parents=True)
    with TemporaryDirectory(dir=path.parent) as tmp:
        new = Path(tmp) / path.name
        # Feed the Vorbis encoder in small blocks even for a long broadcast.
        with sf.SoundFile(new, "w", RATE, 1, subtype="VORBIS", compression_level=.53) as out:
            for start in range(0, len(mix), 4096):
                out.write(mix[start:start+4096])
        check, rate = sf.read(new)
        assert check.shape == mix.shape and rate == RATE and np.max(abs(check)) < 1
        same = path.exists() and np.array_equal(sf.read(path)[0], check)
        if not same:
            new.replace(path)
    print(path.name, "unchanged" if same else "written", "seconds", len(mix)/RATE,
          "peak", np.max(abs(check)), "RMS", np.std(check), "bytes", path.stat().st_size)


class Mix:
    """A loop: every tail and reflection wraps around to the start."""

    def __init__(self, bpm):
        self.beat = 60 / bpm
        self.rng = np.random.default_rng(bpm)
        self.track = np.zeros(LENGTH)

    def tone(self, voice, key, gain, beats, bend):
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
        return x

    def note(self, when, voice, key, gain, beats=1, bend=0):
        start = round((when * self.beat + self.rng.uniform(-.009, .009)) * RATE) % LENGTH
        x = self.tone(voice, key, gain, beats, bend)
        # Wrap every note tail across the seam, including humanized early attacks.
        n = min(len(x), LENGTH-start)
        self.track[start:start+n] += x[:n]
        self.track[:len(x)-n] += x[n:]

    def render(self, path, decay, wet):
        # Circular convolution retains reflections at the start of the loop.
        time = np.arange(LENGTH)/RATE
        room = self.rng.normal(size=LENGTH) * np.exp(-time/decay)
        room[time < .027] = 0
        room /= np.linalg.norm(room)
        freq = np.fft.rfftfreq(LENGTH, 1/RATE)
        mix = np.fft.irfft(equalise(np.fft.rfft(self.track) * (1+wet*np.fft.rfft(room)), freq))
        mix = np.tanh(mix * .22 / np.std(mix))
        mix *= min(PEAK/np.max(abs(mix)), RMS/np.std(mix))
        save(path, mix)
