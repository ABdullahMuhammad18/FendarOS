#!/usr/bin/env python3
"""FendarOS system sounds: original sounds in a calm, Mac-like style (soft
chimes and glassy pings), synthesised here from sine waves and filtered noise.
No recordings or Apple sounds are used.

Writes a freedesktop sound theme to fendaros/files/usr/share/sounds/fendaros.
Needs numpy and ffmpeg (with libvorbis).   python3 art/sounds.py
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "fendaros", "files", "usr", "share", "sounds", "fendaros")
RATE = 48000
rng = np.random.default_rng(7)


def t_of(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def note(freq, seconds, attack=0.005, decay=1.0, partials=((1, 1.0),), detune=0.0):
    """A soft bell-like tone: sine partials with a quick fade-in and an exponential fade-out."""
    t = t_of(seconds)
    out = np.zeros_like(t)
    for mult, amp in partials:
        for d in ((0.0,) if not detune else (-detune, detune)):
            out += amp * np.sin(2 * np.pi * freq * mult * (1 + d) * t)
    env = np.minimum(1, t / attack) * np.exp(-t / decay)
    return out * env


def place(buf, sound, at):
    i = int(at * RATE)
    end = min(len(buf), i + len(sound))
    buf[i:end] += sound[: end - i]


def lowpass(x, cutoff):
    # one-pole low-pass, run twice for a gentler slope
    a = np.exp(-2 * np.pi * cutoff / RATE)
    for _ in range(2):
        y = np.zeros_like(x)
        prev = 0.0
        for i, v in enumerate(x):
            prev = (1 - a) * v + a * prev
            y[i] = prev
        x = y
    return x


def reverb(x, seconds=0.9, mix=0.18):
    """A light room: a few decaying echoes, so sounds feel soft rather than dry."""
    out = np.concatenate([x, np.zeros(int(RATE * seconds))])
    for delay, gain in ((0.031, 0.5), (0.047, 0.42), (0.071, 0.33), (0.113, 0.25), (0.163, 0.17), (0.241, 0.1)):
        d = int(delay * RATE)
        out[d:d + len(x)] += mix * gain * x
    return out


def finish(x, peak=0.7):
    x = x - np.mean(x)
    fade = int(0.01 * RATE)
    x[-fade:] *= np.linspace(1, 0, fade)
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def write(name, x, stereo_spread=0.0):
    os.makedirs(os.path.join(OUT, "stereo"), exist_ok=True)
    left = x
    right = np.roll(x, int(stereo_spread * RATE)) if stereo_spread else x
    data = np.stack([left, right], axis=1)
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    dest = os.path.join(OUT, "stereo", name + ".oga")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "5",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", dest], check=True)
    os.unlink(path)
    print(f"  {name}.oga  {os.path.getsize(dest) // 1024} KB")


BELL = ((1, 1.0), (2.0, 0.28), (3.01, 0.12), (4.2, 0.05))
GLASS = ((1, 1.0), (2.76, 0.35), (5.4, 0.12))


def startup():
    # A warm, slow-blooming major chord (C major with an added 9th) over a soft low octave.
    buf = np.zeros(int(RATE * 4.2))
    for f, amp, at in ((65.41, 0.45, 0.0), (130.81, 0.55, 0.0), (196.00, 0.42, 0.012),
                       (261.63, 0.38, 0.02), (329.63, 0.3, 0.028), (392.00, 0.24, 0.034), (587.33, 0.1, 0.05)):
        place(buf, amp * note(f, 4.1, attack=0.06, decay=1.6, partials=((1, 1.0), (2, 0.18), (3, 0.06)), detune=0.0015), at)
    return finish(reverb(lowpass(buf, 4200), 1.2, 0.22), 0.75)


def notification():
    # A clear glass tap with a softer echo note a fifth below.
    buf = np.zeros(int(RATE * 1.3))
    place(buf, note(1567.98, 1.2, attack=0.002, decay=0.32, partials=GLASS), 0.0)
    place(buf, 0.45 * note(1046.50, 1.0, attack=0.002, decay=0.28, partials=GLASS), 0.085)
    return finish(reverb(buf, 0.6, 0.15), 0.6)


def power_plug():
    # Plugged in: two quick rising notes.
    buf = np.zeros(int(RATE * 0.7))
    place(buf, note(880.0, 0.5, attack=0.004, decay=0.12, partials=BELL), 0.0)
    place(buf, note(1318.51, 0.6, attack=0.004, decay=0.16, partials=BELL), 0.09)
    return finish(reverb(buf, 0.4, 0.12), 0.55)


def power_unplug():
    buf = np.zeros(int(RATE * 0.6))
    place(buf, note(1046.50, 0.5, attack=0.004, decay=0.11, partials=BELL), 0.0)
    place(buf, 0.8 * note(783.99, 0.5, attack=0.004, decay=0.14, partials=BELL), 0.08)
    return finish(reverb(buf, 0.4, 0.12), 0.45)


def battery_low():
    buf = np.zeros(int(RATE * 1.0))
    for i, f in enumerate((987.77, 783.99, 659.26)):
        place(buf, note(f, 0.5, attack=0.004, decay=0.13, partials=BELL), i * 0.14)
    return finish(reverb(buf, 0.4, 0.12), 0.55)


def pop():
    # Volume change: a tiny soft "pop".
    t = t_of(0.07)
    f = 600 * np.exp(-t * 18) + 380
    x = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.018)
    return finish(x, 0.5)


def shutter():
    # Screenshot: a short, filtered two-part click.
    buf = np.zeros(int(RATE * 0.25))
    for at, dur, cut in ((0.0, 0.03, 5000), (0.07, 0.05, 3000)):
        n = rng.standard_normal(int(RATE * dur)) * np.exp(-t_of(dur) / (dur / 4))
        place(buf, lowpass(n, cut), at)
    return finish(buf, 0.45)


def trash():
    # Emptying the bin: a soft rustle.
    dur = 0.55
    n = rng.standard_normal(int(RATE * dur))
    env = np.sin(np.pi * t_of(dur) / dur) ** 2 * (1 + 0.5 * np.sin(2 * np.pi * 23 * t_of(dur)))
    return finish(lowpass(n * env, 2500), 0.4)


def blip(up=True):
    buf = np.zeros(int(RATE * 0.45))
    a, b = (659.26, 987.77) if up else (987.77, 659.26)
    place(buf, note(a, 0.3, attack=0.003, decay=0.07, partials=BELL), 0.0)
    place(buf, note(b, 0.35, attack=0.003, decay=0.09, partials=BELL), 0.07)
    return finish(reverb(buf, 0.3, 0.1), 0.45)


def warning():
    buf = np.zeros(int(RATE * 0.8))
    place(buf, note(587.33, 0.7, attack=0.004, decay=0.18, partials=BELL), 0.0)
    place(buf, 0.7 * note(587.33, 0.6, attack=0.004, decay=0.15, partials=BELL), 0.16)
    return finish(reverb(buf, 0.4, 0.12), 0.5)


def logout():
    buf = np.zeros(int(RATE * 2.0))
    for i, f in enumerate((392.00, 329.63, 261.63)):
        place(buf, (0.5 - i * 0.08) * note(f, 1.8, attack=0.03, decay=0.6, partials=((1, 1.0), (2, 0.15))), i * 0.12)
    return finish(reverb(lowpass(buf, 4000), 0.8, 0.2), 0.5)


def birthday_song():
    """The birthday tune ("Good Morning to All", Mildred and Patty Hill, 1893;
    public domain) as a music box over soft chords, for FendarOS's birthday
    celebration."""
    bpm = 108
    beat = 60 / bpm
    G4, A4, B4, C5, D5, E5, F5, G5 = 392.00, 440.00, 493.88, 523.25, 587.33, 659.25, 698.46, 783.99
    tune = [(G4, .75), (G4, .25), (A4, 1), (G4, 1), (C5, 1), (B4, 2),
            (G4, .75), (G4, .25), (A4, 1), (G4, 1), (D5, 1), (C5, 2),
            (G4, .75), (G4, .25), (G5, 1), (E5, 1), (C5, 1), (B4, 1), (A4, 2),
            (F5, .75), (F5, .25), (E5, 1), (C5, 1), (D5, 1), (C5, 3)]
    total = sum(d for _, d in tune) * beat + 3.0
    buf = np.zeros(int(RATE * total))
    box = ((1, 1.0), (2, 0.32), (3, 0.12), (4.2, 0.05))   # music-box tine
    at = 0.25
    starts = []
    for f, d in tune:
        place(buf, 0.55 * note(f, d * beat + 1.4, attack=0.003, decay=0.55, partials=box), at)
        starts.append(at)
        at += d * beat
    # soft chords under the tune, one per bar (3 beats; the first bar is the pick-up)
    C3, F3, G3 = 130.81, 174.61, 196.00
    chords = [(C3, (1, 1.25, 1.5)), (G3, (1, 1.26, 1.5)), (G3, (1, 1.26, 1.5)), (C3, (1, 1.25, 1.5)),
              (C3, (1, 1.25, 1.5)), (F3, (1, 1.26, 1.5)), (C3, (1, 1.25, 1.5)), (C3, (1, 1.25, 1.5))]
    bar0 = 0.25 + 1.0 * beat
    for i, (root, ratios) in enumerate(chords):
        for r in ratios:
            place(buf, 0.12 * note(root * r * 2, 3 * beat + 1.2, attack=0.08, decay=1.2,
                                   partials=((1, 1.0), (2, 0.15))), bar0 + i * 3 * beat)
    return finish(reverb(lowpass(buf, 6000), 1.1, 0.2), 0.72)


def main(only=()):
    print("FendarOS sounds ->", OUT)
    if only:
        extra = {"birthday-song": birthday_song}
        for name in only:
            write(name, extra[name]())
        return
    sounds = {
        "desktop-login": startup(),
        "desktop-logout": logout(),
        "message-new-instant": notification(),
        "power-plug": power_plug(),
        "power-unplug": power_unplug(),
        "battery-low": battery_low(),
        "battery-caution": battery_low(),
        "audio-volume-change": pop(),
        "screen-capture": shutter(),
        "trash-empty": trash(),
        "device-added": blip(True),
        "device-removed": blip(False),
        "dialog-warning": warning(),
        "complete": power_plug(),
        "birthday-song": birthday_song(),
    }
    for name, x in sounds.items():
        write(name, x, stereo_spread=0.0004 if name == "desktop-login" else 0.0)
    # The same glass tap for every kind of message.
    for alias in ("message-new-email", "message", "dialog-information"):
        os.symlink("message-new-instant.oga", os.path.join(OUT, "stereo", alias + ".oga"))
    with open(os.path.join(OUT, "index.theme"), "w") as f:
        f.write("[Sound Theme]\nName=FendarOS\nComment=Calm FendarOS sounds\n"
                "Inherits=ocean,freedesktop\nDirectories=stereo\n\n[stereo]\nOutputProfile=stereo\n")


if __name__ == "__main__":
    import sys
    main(tuple(sys.argv[1:]))   # names given: make only those (e.g. birthday-song)
