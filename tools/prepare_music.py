#!/usr/bin/env python3
"""Prepare the Cubism 2 soundtrack loops from CC0 source downloads.

Usage:
    python3 tools/prepare_music.py --source-dir /path/to/downloads

The source directory must contain the original files listed in TRACKS
(downloaded from OpenGameArt; every source is CC0, see sounds/README.md
and sounds/LICENSES.md for authors and page URLs). Long tracks are cut
to a repeating musical section (start/length below were chosen by
spectral self-similarity analysis so the section loops cleanly), the
loop seam is crossfaded, loudness is matched to about -14 LUFS with a
-1 dB true-peak ceiling, and the result is encoded as Ogg Vorbis into
sounds/music/. Existing lobby_music.ogg / match_music.ogg are untouched.
"""

import argparse
import json
import os
import re
import subprocess
import sys

# output name, source file (relative to --source-dir), start s, length s
# (None = whole file), vorbis quality
TRACKS = [
    # Menu / lobby colour
    ("menu_zombie_groove.ogg", "zombie main music.ogg", 17.5, 27.0, 2),
    ("menu_banana_jazz.ogg", "banana_track.ogg", 33.5, 45.0, 2),
    ("menu_swing.ogg", "Swinging Sweet.ogg", None, None, 2),
    ("lobby_wisdom.ogg", "A Brand New Wisdom.ogg", None, None, 2),
    ("lobby_just_saying.ogg", "Just Saying Tho.ogg", None, None, 2),
    # Classic waves (chiptune action)
    ("classic_chip_1.ogg",
     "chiptunes/Juhani Junkala [Retro Game Music Pack] Level 1.wav",
     1.5, 30.5, 1),
    ("classic_chip_2.ogg",
     "chiptunes/Juhani Junkala [Retro Game Music Pack] Level 2.wav",
     14.5, 29.0, 1),
    ("classic_chip_3.ogg",
     "chiptunes/Juhani Junkala [Retro Game Music Pack] Level 3.wav",
     1.5, 29.0, 1),
    # Battle Royale / boss intensity
    ("battle_techno.ogg", "tecnological_messup_v2.ogg", 0.0, 48.0, 2),
    ("battle_cynic.ogg", "cynicbattleloop.ogg", 26.0, 26.5, 2),
    ("boss_epic.ogg",
     "Juhani Junkala - Epic Boss Battle [Seamlessly Looping].wav",
     2.5, 54.5, 2),
    # Match finished
    ("ending_chip.ogg",
     "chiptunes/Juhani Junkala [Retro Game Music Pack] Ending.wav",
     None, None, 1),
]

TARGET_LUFS = -14.0
PEAK_CEILING_DB = -1.5  # headroom for Vorbis overshoot
SEAM_CROSSFADE_S = 0.35
SAMPLE_RATE = 44100


def run(cmd):
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        sys.exit("command failed: %s\n%s" % (" ".join(cmd), proc.stderr[-2000:]))
    return proc


def segment_args(start, length):
    args = []
    if start:
        args += ["-ss", str(start)]
    if length:
        # Grab a little extra past the loop point for the seam crossfade.
        args += ["-t", str(length + SEAM_CROSSFADE_S)]
    return args


def measure_loudness(source, start, length):
    proc = run(["ffmpeg", "-hide_banner"] + segment_args(start, length) +
               ["-i", source, "-vn", "-af", "loudnorm=print_format=json",
                "-f", "null", "-"])
    match = re.findall(r'\{\s*"input_i".*?\}', proc.stderr, re.S)
    if not match:
        sys.exit("loudnorm measurement failed for " + source)
    data = json.loads(match[-1])
    return float(data["input_i"]), float(data["input_tp"])


def build_filter(length, gain_db, limit=False):
    """Gain + seamless-loop seam: the audio just past the loop point is
    faded into the head, so wrapping from end to start is continuous."""
    limiter = ",alimiter=limit=0.841:attack=5:release=50:level=false" if limit else ""
    if not length:
        return "volume=%.2fdB%s" % (gain_db, limiter)
    xf = SEAM_CROSSFADE_S
    # Split into head (first xf), body, and tail (past the loop point).
    # out = (head faded in over tail faded out) + body.
    return (
        "volume={gain:.2f}dB,asplit=3[a][b][c];"
        "[a]atrim=0:{xf},asetpts=PTS-STARTPTS,"
        "afade=t=in:st=0:d={xf}:curve=qsin[head];"
        "[b]atrim={xf}:{length},asetpts=PTS-STARTPTS[body];"
        "[c]atrim={length}:{end},asetpts=PTS-STARTPTS,"
        "afade=t=out:st=0:d={xf}:curve=qsin[tail];"
        "[tail][head]amix=inputs=2:duration=first:normalize=0[seam];"
        "[seam][body]concat=n=2:v=0:a=1{limiter}"
    ).format(gain=gain_db, xf=xf, length=length, end=length + xf,
             limiter=limiter)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", required=True,
                        help="directory with the CC0 source downloads")
    parser.add_argument("--out-dir", default=None,
                        help="default: <repo>/sounds/music")
    args = parser.parse_args()
    repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = args.out_dir or os.path.join(repo, "sounds", "music")
    os.makedirs(out_dir, exist_ok=True)

    for name, source_rel, start, length, quality in TRACKS:
        source = os.path.join(args.source_dir, source_rel)
        if not os.path.exists(source):
            sys.exit("missing source file: " + source)
        integrated, true_peak = measure_loudness(source, start, length)
        # Peaky tracks would stay too quiet under a pure peak ceiling;
        # give those the full loudness gain through a limiter instead.
        gain = TARGET_LUFS - integrated
        limit = gain > PEAK_CEILING_DB - true_peak + 0.5
        if not limit:
            gain = min(gain, PEAK_CEILING_DB - true_peak)
        out_path = os.path.join(out_dir, name)
        run(["ffmpeg", "-hide_banner", "-y"] + segment_args(start, length) +
            ["-i", source, "-vn", "-af", build_filter(length, gain, limit),
             "-ar", str(SAMPLE_RATE), "-ac", "2",
             "-c:a", "libvorbis", "-q:a", str(quality), out_path])
        print("%-24s from %-55s start=%s len=%s gain=%+.1fdB -> %d bytes"
              % (name, source_rel, start, length, gain,
                 os.path.getsize(out_path)))


if __name__ == "__main__":
    main()
