"""Orbit AM's other songs: soft keys over long pads."""
from song import Song, bars


# Bass, then the four keys of the voicing.
CHORDS = {
    "Ebmaj7": (39, 55, 58, 62, 65), "Cm7": (36, 55, 58, 63, 67), "Abmaj7": (44, 55, 60, 63, 67),
    "Bbsus": (34, 56, 60, 63, 65), "Gm7": (43, 53, 58, 62, 65), "Fm7": (41, 56, 60, 63, 67),
    "Cm9": (36, 51, 55, 58, 62), "Gsus": (43, 53, 55, 60, 62), "G7": (43, 53, 55, 59, 62),
    "Dbmaj7": (37, 53, 56, 60, 65), "Bb": (34, 53, 58, 62, 65),
}


def greenhouse_window():
    """Brighter, in E flat: a rocking keys figure and a light beat."""
    theme = bars(
        "G4:.5 Bb4:.5 D5:1.5 C5:.5 Bb4:1 | G5:2 Eb5:1 -:1 | C5:.5 Eb5:.5 G5:1.5 F5:.5 Eb5:1 | F5:3 -:1 |"
        "G5:.5 Bb5:.5 G5:1.5 F5:.5 D5:1 | F5:2 D5:1 Bb4:1 | C5:1 Eb5:1 Ab5:1 G5:1 | F5:2.5 -:1.5", 4)
    middle = bars(
        "C5:2 Eb5:2 | D5:3 -:1 | Ab4:1 C5:1 F5:2 | Bb4:3 -:1 |"
        "C5:1 Eb5:1 G5:2 | F5:2 D5:2 | Eb5:1.5 F5:.5 Ab5:2 | Bb5:2 F5:1 -:1", 4)
    ending = bars("C5:1 Eb5:1 G5:2 | F5:2 Eb5:2 | -:.5 Bb4:.5 D5:1 G5:2 | -:4", 4)

    theme_chords = "Ebmaj7 Cm7 Abmaj7 Bbsus Ebmaj7 Gm7 Fm7 Bbsus".split()
    form = [
        ("intro", "Ebmaj7 Abmaj7 Ebmaj7 Bbsus".split(), [[]]*4),
        ("theme", theme_chords, theme),
        ("answer", theme_chords, theme),
        ("middle", "Abmaj7 Gm7 Fm7 Ebmaj7 Abmaj7 Gm7 Fm7 Bbsus".split(), middle),
        ("return", theme_chords, theme),
        ("ending", "Abmaj7 Bbsus Ebmaj7 Ebmaj7".split(), ending),
    ]
    total = sum(len(chords) for _, chords, _ in form)
    song = Song(84, 1201, 4, total, swing=.56, slowing=3)
    play = song.note
    bar = 0
    for section, chords, melody in form:
        for i, name in enumerate(chords):
            t = bar * 4
            bass, *keys = CHORDS[name]
            song.chart.append((bar, name, CHORDS[name], melody[i]))
            if bar >= total - 2:
                if bar == total - 2:
                    play(t, "keys", bass, .28, 7)
                    for j, key in enumerate(keys):
                        play(t + j*.11, "keys", key, .2, 7)
                        play(t, "pad", key, .11, 8)
                    song.line(t, melody[i], "keys", .34)
                bar += 1
                continue
            play(t - .5, "pad", bass, .3, 5)
            play(t, "keys", bass, .4, 3)
            if section != "intro":
                play(t+2.5, "keys", bass + (7 if bass < 41 else -5), .27, 1.8)
            for j, key in enumerate(keys):
                play(t - .5 + j*.06, "pad", key, .1, 5.2)
            if section == "middle":
                # Held chords, rolled once a bar.
                for j, key in enumerate(keys):
                    play(t + 1 + j*.12, "keys", key, .19, 3.2)
            else:
                for beat, index, gain in ((0, 0, .2), (1, 2, .16), (1.5, 1, .12), (2.5, 3, .17), (3, 1, .13)):
                    play(t+beat, "keys", keys[index], gain, 2)
            if section in ("theme", "answer", "middle", "return"):
                light = .6 if section == "middle" else 1
                for k in (0, 2):
                    play(t+k, "kick", 34, .21*light, 1)
                    play(t+k+1, "brush", 18, .075*light, .55)
                for k in range(4):
                    play(t+k+.5, "brush", 30, .032*light, .4)
            if section in ("theme", "middle"):
                song.line(t, melody[i], "keys", .31)
            elif section == "answer":
                song.line(t, melody[i], "keys", .29)
                song.line(t, melody[i], "keys", .07, late=.75)
            elif section == "return":
                song.line(t, melody[i], "keys", .3)
                song.line(t, melody[i], "keys", .11, shift=-12, late=.04)
                if i % 4 == 3:
                    for n, key in enumerate(keys[1:]):
                        play(t+2.5+n*.5, "keys", key+12, .15, 2)
            elif section == "ending":
                song.line(t, melody[i], "keys", .36)
            bar += 1
    return song, .55, .36


def empty_platform():
    """Slow and lonely, in C minor: no drums in the theme, long pads, few notes."""
    theme = bars(
        "G4:1 D5:2 C5:1 | C5:3 -:1 | Ab4:1 Eb5:2 C5:1 | D5:3 -:1 |"
        "G4:1 D5:1 Eb5:2 | G5:2.5 F5:.5 D5:1 | F5:2 C5:2 | D5:1 B4:2 -:1", 4)
    middle = bars(
        "Eb5:2 G5:2 | Bb4:3 -:1 | C5:2 Ab5:2 | G5:3 -:1 |"
        "Eb5:2 C5:2 | D5:2 F5:2 | G5:2 D5:2 | B4:3 -:1", 4)
    ending = bars("C5:2 Ab4:2 | B4:4 | -:1 G4:1 D5:2 | -:4", 4)

    theme_chords = "Cm9 Abmaj7 Fm7 Gsus Cm9 Ebmaj7 Dbmaj7 G7".split()
    form = [
        ("intro", "Cm9 Abmaj7 Cm9 Gsus".split(), [[]]*4),
        ("theme", theme_chords, theme),
        ("middle", "Abmaj7 Ebmaj7 Fm7 Cm9 Abmaj7 Bb Gsus G7".split(), middle),
        ("return", theme_chords, theme),
        ("ending", "Fm7 G7 Cm9 Cm9".split(), ending),
    ]
    total = sum(len(chords) for _, chords, _ in form)
    song = Song(58, 1202, 4, total, slowing=3, slow=.04)
    play = song.note
    bar = 0
    for section, chords, melody in form:
        for i, name in enumerate(chords):
            t = bar * 4
            bass, *keys = CHORDS[name]
            song.chart.append((bar, name, CHORDS[name], melody[i]))
            if bar >= total - 2:
                if bar == total - 2:
                    play(t, "keys", bass, .27, 7)
                    for j, key in enumerate(keys):
                        play(t + j*.2, "keys", key, .15, 6)
                        play(t, "pad", key, .11, 8)
                    song.line(t, melody[i], "keys", .36)
                bar += 1
                continue
            play(t - .4, "pad", bass, .27, 5)
            play(t, "keys", bass, .24, 4)
            for j, key in enumerate(keys):
                play(t - .6 + j*.09, "pad", key, .12, 5.4)
            if section == "intro":
                for j, key in enumerate(keys):
                    play(t + [0, 1, 2, 3][j], "keys", key, .2, 3)
            elif section == "middle":
                for j, key in enumerate(keys):
                    play(t + [.5, 1.5, 2.5, 3.5][j], "keys", key, .13, 2.5)
                play(t, "kick", 34, .17, 1)
                play(t+2, "brush", 9, .048, 1)
            else:
                for j, key in enumerate(keys[:3]):
                    play(t + 1 + j*.14, "keys", key, .13, 3.4)
            if section == "theme":
                song.line(t, melody[i], "keys", .41)
            elif section == "middle":
                song.line(t, melody[i], "keys", .4)
                play(t, "pad", keys[-1]+12, .05, 4.6)
            elif section == "return":
                # The same tune, now with its own echo from across the platform.
                song.line(t, melody[i], "keys", .38)
                song.line(t, melody[i], "keys", .12, late=1.5)
            elif section == "ending":
                song.line(t, melody[i], "keys", .36)
            bar += 1
    return song, .95, .52
