"""Frontier FM's other songs: guitar, steel, bass and brushes."""
from song import Song, bars


CHORDS = {
    "D": (38, 50, 54, 57, 62, 66), "G": (43, 50, 55, 59, 62, 67),
    "A": (45, 52, 57, 61, 64, 69), "b": (47, 50, 54, 59, 62, 66),
    "f#": (42, 49, 54, 57, 61, 66), "e": (40, 47, 52, 55, 59, 64),
    "C": (36, 48, 52, 55, 60, 64), "a": (45, 48, 52, 57, 60, 64),
    "B7": (35, 47, 51, 57, 59, 66),
}


def washing_on_the_line():
    """Bright, in D: a walking two-beat with the tune passed between guitar and steel."""
    theme = bars(
        "A4:.5 D5:.5 F#5:1.5 E5:.5 D5:1 | B4:2 -:.5 D5:.5 E5:.5 D5:.5 |"
        "F#5:1 A5:1 F#5:.5 E5:.5 D5:1 | E5:3 -:1 |"
        "F#5:.5 F#5:.5 D5:1 B4:.5 D5:.5 F#5:1 | G5:1.5 F#5:.5 E5:1 D5:1 |"
        "C#5:1 E5:1 A5:1 G5:1 | F#5:1 D5:2.5 -:.5", 4)
    close = bars("E5:1 A5:1 G5:1 E5:1 | D5:3 -:1", 4)
    middle = bars(
        "D5:2 B4:1 D5:1 | E5:2 C#5:2 | A5:2 F#5:1 E5:1 | F#5:3 -:1 |"
        "G5:2 B5:1 G5:1 | E5:2 G5:2 | A5:1.5 G5:.5 E5:2 | C#5:2 -:.5 A4:.5 B4:.5 C#5:.5", 4)
    ending = bars("B4:1 D5:1 G5:2 | E5:1 A4:1 C#5:2 | -:.5 A4:.5 D5:1 F#5:2 | D5:4", 4)

    theme_chords = "D G D A b G A D".split()
    middle_chords = "G A f# b G e A A".split()
    # (section, chords, melody per bar)
    form = [
        ("intro", "D G D A".split(), [[]]*4),
        ("theme", theme_chords, theme),
        ("answer", theme_chords, theme[:6] + close),
        ("middle", middle_chords, middle),
        ("turn", theme_chords, theme),
        ("middle2", middle_chords, middle),
        ("home", theme_chords, theme[:6] + close),
        ("ending", "G A D D".split(), ending),
    ]
    total = sum(len(chords) for _, chords, _ in form)
    song = Song(108, 1101, 4, total, swing=.58, slowing=4)
    play = song.note
    bar = 0
    for section, chords, melody in form:
        soft = {"intro": .7, "middle": .85, "turn": .95, "ending": .9}.get(section, 1)
        for i, name in enumerate(chords):
            t = bar * 4
            root, *strings = CHORDS[name]
            song.chart.append((bar, name, CHORDS[name], melody[i]))
            last = bar == total - 1
            if last:
                play(t, "bass", root, .3, 6)
                for j, key in enumerate(strings):
                    play(t + j*.07, "guitar", key, .3, 6)
                song.line(t, melody[i], "steel", .26)
                bar += 1
                continue
            # Two-beat bass with a walk up into every fourth bar.
            play(t, "bass", root, .42*soft, 1.8)
            play(t+2, "bass", root + (7 if root <= 40 else -5), .34*soft, 1.5)
            if bar % 4 == 3 and section not in ("intro", "ending"):
                play(t+3, "bass", root+2, .17, .9)
                play(t+3.5, "bass", root+4, .15, .7)
            if section.startswith("middle"):
                # Rolling arpeggios leave room for the long steel notes.
                for j, index in enumerate([0, 1, 2, 3, 4, 3, 2, 1]):
                    play(t + j*.5, "guitar", strings[index], (.46 if j % 2 == 0 else .32)*soft, 1.7)
            else:
                for beat in (0, 2):
                    play(t+beat, "guitar", strings[0 if beat == 0 else 1], .56*soft, 1.5)
                    for j, key in enumerate(strings[2:]):
                        play(t+beat+1+j*.025, "guitar", key, .2*soft, .9)
                    if bar % 2 == 1 or section == "intro":
                        play(t+beat+1.5, "guitar", strings[3], .19*soft, .8)
            if section != "intro" and section != "ending":
                for k in (0, 2):
                    play(t+k, "kick", 35, .24*soft, .65)
                    play(t+k+1, "brush", 15, .17*soft, .8)
                for k in range(4):
                    play(t+k+.5, "brush", 48, .04, .4)
            elif bar >= 2:
                play(t+1, "brush", 15, .09, .8)
                play(t+3, "brush", 15, .09, .8)
            if section in ("theme", "home"):
                song.line(t, melody[i], "guitar", .52)
                if section == "home" or i >= 4:
                    # The steel holds a chord note underneath.
                    play(t+.03, "steel", strings[3]+12 if strings[3] < 62 else strings[3], .09, 3.6)
            elif section in ("answer", "middle", "middle2"):
                song.line(t, melody[i], "steel", .24*soft)
                if section == "middle2" and i % 4 == 3:
                    for n, key in enumerate(strings[1:]):
                        play(t+2+n*.5, "guitar", key+12, .28, 1.3)
            elif section == "turn":
                # The tune an octave down on the guitar, with the steel answering each pause.
                song.line(t, melody[i], "guitar", .55, shift=-12)
                if i % 2 == 1:
                    for n, key in enumerate([strings[4], strings[3], strings[2]+12]):
                        play(t+2+n*.5, "steel", key, .13, 1.2 + (n == 2))
            elif section == "ending":
                song.line(t, melody[i], "steel", .28)
            bar += 1
    return song, .26, .24


def porch_light_left_on():
    """Slow and lonely, a waltz in E minor with a lot of air in it."""
    theme = bars(
        "B4:1.5 E5:.5 G5:1 | G5:2 E5:1 | D5:1.5 E5:.5 D5:1 | A4:3 |"
        "B4:1.5 E5:.5 G5:1 | A5:2 E5:1 | F#5:1 D#5:1 F#5:1 | E5:2.5 -:.5", 3)
    again = bars(
        "B4:1 D5:.5 E5:.5 G5:1 | G5:1.5 F#5:.5 E5:1 | D5:1.5 E5:.5 B4:1 | A4:2 -:1 |"
        "B4:1 D5:.5 E5:.5 G5:1 | A5:1.5 G5:.5 E5:1 | F#5:2 D#5:1 | E5:3", 3)
    middle = bars(
        "E5:2 G5:1 | D5:3 | C5:1 E5:1 A5:1 | G5:2 -:1 |"
        "E5:2 G5:1 | B5:2 G5:1 | A5:1.5 G5:.5 E5:1 | D#5:2 -:1", 3)
    ending = bars("E5:2 C5:1 | D#5:3 | E5:3 | -:3", 3)

    theme_chords = "e C G D e a B7 e".split()
    form = [
        ("intro", "e C a B7".split(), [[]]*4),
        ("theme", theme_chords, theme),
        ("answer", theme_chords, again),
        ("middle", "C G a e C G a B7".split(), middle),
        ("alone", "e C a B7".split(), [[]]*4),
        ("return", theme_chords, theme),
        ("last", theme_chords, again),
        ("ending", "a B7 e e".split(), ending),
    ]
    total = sum(len(chords) for _, chords, _ in form)
    song = Song(76, 1102, 3, total, swing=.54, slowing=5, slow=.045)
    play = song.note
    bar = 0
    for section, chords, melody in form:
        for i, name in enumerate(chords):
            t = bar * 3
            root, *strings = CHORDS[name]
            song.chart.append((bar, name, CHORDS[name], melody[i]))
            if bar >= total - 2:
                if bar == total - 2:
                    play(t, "bass", root, .27, 6)
                    for j, key in enumerate(strings):
                        play(t + j*.16, "guitar", key, .33, 6)
                    song.line(t, melody[i], "steel", .25)
                bar += 1
                continue
            play(t, "bass", root, .42, 2.8)
            if section in ("intro", "alone", "answer"):
                for j, index in enumerate([0, 2, 3, 4, 3, 2]):
                    play(t + j*.5, "guitar", strings[index], .52 if j == 0 else .36, 2.0)
            else:
                play(t, "guitar", strings[0], .5, 2.6)
                play(t, "guitar", strings[1], .26, 2.4)
                for beat in (1, 2):
                    for j, key in enumerate(strings[2:]):
                        play(t+beat+j*.04, "guitar", key, .19 if beat == 1 else .15, 1.3)
            if section in ("middle", "return"):
                play(t+1, "brush", 12, .1, 1)
                play(t+2, "brush", 14, .08, 1)
            if section == "theme":
                song.line(t, melody[i], "guitar", .5)
            elif section in ("answer", "middle"):
                song.line(t, melody[i], "steel", .21)
            elif section == "alone":
                # Two far notes from the steel, as if someone else were playing.
                if i % 2 == 1:
                    play(t+1, "steel", strings[3]+12, .12, 3.5, -1.2)
            elif section == "return":
                song.line(t, melody[i], "steel", .21)
                if i % 4 == 3:
                    for n, key in enumerate(strings[2:]):
                        play(t+1.5+n*.5, "guitar", key+12, .25, 1.4)
            elif section == "last":
                song.line(t, melody[i], "guitar", .47)
                play(t+.04, "steel", strings[3], .08, 2.8)
            elif section == "ending":
                song.line(t, melody[i], "steel", .27)
            bar += 1
    return song, .34, .3
