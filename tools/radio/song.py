"""A whole song with a beginning and an end, written out bar by bar."""
import numpy as np

from mix import PEAK, RATE, RMS, Mix, equalise


LEAD_IN = .35
QUIET_END = 1.0
FADE = 1.6
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(name):
    """"F#5" or "Bb4" as a MIDI key; C4 is 60."""
    accidental = {"#": 1, "b": -1}.get(name[1], 0)
    return NAMES[name[0]] + accidental + 12 * (int(name[-1]) + 1)


def bars(text, meter):
    """"G4:1 -:1 D5:2 | ..." as one list of (beat in the bar, key, beats) per bar."""
    out = []
    for bar in text.split("|"):
        beat, notes = 0, []
        for token in bar.split():
            name, length = token.split(":")
            if name != "-":
                notes.append((beat, pitch(name), float(length)))
            beat += float(length)
        if abs(beat - meter) > 1e-6:
            raise ValueError(f"bar holds {beat} beats, not {meter}: {bar}")
        out.append(notes)
    return out


class Song(Mix):
    """Unlike the loop, nothing wraps, and the last bars slow down."""

    def __init__(self, bpm, seed, meter, total_bars, swing=.5, slowing=3, slow=.035):
        self.beat = 60 / bpm
        self.rng = np.random.default_rng(seed)
        self.meter = meter
        self.swing = swing
        self.slow_from = (total_bars - slowing) * meter
        self.slow = slow
        self.notes = []
        self.chart = []  # (bar, chord name, chord keys, melody), for checking by eye or script

    def seconds(self, when):
        whole, part = divmod(when, 1)
        if abs(part - .5) < 1e-6:
            when = whole + self.swing
        late = max(0, when - self.slow_from)
        return LEAD_IN + self.beat * (when + self.slow * late**2 / 2)

    def note(self, when, voice, key, gain, beats=1, bend=0):
        at = self.seconds(when) + self.rng.uniform(-.009, .009)
        self.notes.append((round(max(0, at) * RATE), self.tone(voice, key, gain, beats, bend)))

    def line(self, start, notes, voice, gain, shift=0, late=0):
        """One bar of melody, leaning into the downbeat and easing off between beats."""
        for beat, key, beats in notes:
            weight = 1.1 if beat == 0 else 1.0 if beat % 1 == 0 else .86
            hold = beats + (.7 if voice != "steel" else .25)
            bend = -1.4 if voice == "steel" and beat == 0 else 0
            self.note(start + beat + late, voice, key + shift, gain * weight, hold, bend)

    def render(self, path, decay, wet, save):
        length = max(start + len(x) for start, x in self.notes) + round((decay + QUIET_END) * RATE)
        track = np.zeros(length)
        for start, x in self.notes:
            track[start:start+len(x)] += x
        time = np.arange(6 * RATE) / RATE
        room = self.rng.normal(size=len(time)) * np.exp(-time/decay)
        room[time < .027] = 0
        room /= np.linalg.norm(room)
        size = length + len(room)
        freq = np.fft.rfftfreq(size, 1/RATE)
        spectrum = np.fft.rfft(track, size) * (1 + wet*np.fft.rfft(room, size))
        mix = np.fft.irfft(equalise(spectrum, freq), size)[:length]
        # The room dies into real silence before the next song starts.
        quiet, fade = round(QUIET_END * RATE), round(FADE * RATE)
        mix[-quiet-fade:-quiet] *= np.cos(np.linspace(0, np.pi/2, fade))**2
        mix[-quiet:] = 0
        onset = round(.05 * RATE)
        mix[:onset] *= np.linspace(0, 1, onset)
        mix = np.tanh(mix * .22 / playing_rms(mix))
        mix *= min(PEAK/np.max(abs(mix)), RMS/playing_rms(mix))
        save(path, mix)


def playing_rms(mix):
    """RMS of the seconds that are playing, so a long ending does not make the rest louder."""
    blocks = mix[:len(mix)//RATE*RATE].reshape(-1, RATE)
    loud = np.sqrt(np.mean(blocks**2, axis=1))
    return np.sqrt(np.mean(blocks[loud > .35*np.median(loud)]**2))
