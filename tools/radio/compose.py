"""Rebuild all of Scrap Town's radio songs offline with numpy and soundfile.

Every song is written to audio/radio. One that already sounds exactly the same is left alone.
"""
from pathlib import Path

from frontier_songs import porch_light_left_on, washing_on_the_line
from mix import Mix, save
from orbit_songs import empty_platform, greenhouse_window


DIR = Path(__file__).resolve().parents[2] / "audio" / "radio"
SONGS = {
    "frontier_2_washing_on_the_line": washing_on_the_line,
    "frontier_3_porch_light_left_on": porch_light_left_on,
    "orbit_2_greenhouse_window": greenhouse_window,
    "orbit_3_empty_platform": empty_platform,
}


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
    mix.render(DIR / "frontier.ogg", .24, .24)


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
    mix.render(DIR / "orbit.ogg", .73, .45)


def new_songs():
    for name, write in SONGS.items():
        song, decay, wet = write()
        song.render(DIR / (name + ".ogg"), decay, wet, save)


if __name__ == "__main__":
    frontier()
    orbit()
    new_songs()
