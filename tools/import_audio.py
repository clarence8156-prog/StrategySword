"""Prepare the local Tiny-Swords audio for the Godot demo, leaving source files intact."""
import argparse
import shutil
import subprocess
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
# Trim leading silence for contact timing and give each cue a short, clean tail.
# name, source in art/, start, duration, gain in dB, fade-out duration
CLIPS = [
    ("sword_a", "sfx/Sword AttackA.wav", .060, .42, 0, .035),
    ("sword_b", "sfx/Sword AttackB.wav", .030, .46, 0, .035),
    ("sword_c", "sfx/Sword AttackC.wav", .025, .46, 0, .035),
    ("arrow_a", "sfx/GnomeAttackA.wav", .165, .36, -4, .05),
    ("arrow_b", "sfx/GnomeAttackB.wav", .140, .36, -4, .05),
    ("magic", "sfx/MagicSoundA.mp3", .024, .60, 8, .08),
    ("warning", "sfx/MagicSoundB.wav", .22, 1.50, 11, .24),
    ("impact", "sfx/MagicSoundC.wav", 0, .89, 7, .10),
    ("heal", "sfx/healSound.wav", .08, 1.36, -3, .24),
    ("fall", "sfx/deathSound1.wav", 0, 1.38, 0, .17),
    ("click", "sfx/Dirt Run.wav", 0, .14, 3, .06),
    ("victory", "music/music1.mp3", 221.55, 7.8, -3, 1.7),
    ("defeat", "music/death1.mp3", 0, 8.0, -3, 2.2),
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("art", type=Path, help="Tiny-Swords/art folder containing music and sfx")
    art = parser.parse_args().art
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for song in ("music1.mp3", "music2.mp3"):
        shutil.copyfile(art / "music" / song, OUTPUT / song)
    for name, file, start, duration, gain, fade in CLIPS:
        filters = (f"volume={gain}dB,afade=t=in:d=0.003,"
                   f"afade=t=out:st={duration - fade:.3f}:d={fade}")
        subprocess.run([
            "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", str(start),
            "-t", str(duration), "-i", str(art / file), "-vn", "-af", filters,
            "-ar", "44100", "-ac", "2", "-c:a", "libvorbis", "-q:a", "6",
            str(OUTPUT / (name + ".ogg")),
        ], check=True)
    print(f"Prepared {len(CLIPS) + 2} audio files in {OUTPUT}")


if __name__ == "__main__":
    main()
