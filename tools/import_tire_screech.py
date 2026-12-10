"""Decode the supplied recording without synthesizing or modifying its sound."""
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'assets/audio/sources/tire_screech.mp3'
OUTPUT = ROOT / 'assets/audio/tire_squeal.wav'

if __name__ == '__main__':
    if len(sys.argv) > 1:
        SOURCE.parent.mkdir(parents=True, exist_ok=True)
        candidate = Path(sys.argv[1]).resolve()
        if candidate != SOURCE.resolve():
            shutil.copyfile(candidate, SOURCE)
    subprocess.run([
        'ffmpeg', '-hide_banner', '-loglevel', 'error', '-y',
        '-i', str(SOURCE), '-map', '0:a:0', '-vn', '-map_metadata', '-1',
        '-c:a', 'pcm_s16le', str(OUTPUT),
    ], check=True)
    print('Imported supplied tire screech:', OUTPUT.relative_to(ROOT))
