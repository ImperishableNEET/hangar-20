"""Build both editions using the same checked data sections as the browser."""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent / 'docs' / 'build'
IWAD = '6fdf361847b46228cfebd9f3af09cd844282ac75f3edbb61ca4cb27103ce2e7f'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('wad', type=Path)
    parser.add_argument('--edition', choices=['classic', 'max', 'both'], default='both')
    parser.add_argument('--out', type=Path, default=Path('build'))
    args = parser.parse_args()
    if hashlib.sha256(args.wad.read_bytes()).hexdigest() != IWAD:
        parser.error('Expected the supported 12,408,292-byte Ultimate Doom IWAD.')
    args.out.mkdir(exist_ok=True, parents=True)
    targets = ['classic', 'max'] if args.edition == 'both' else [args.edition]
    with tempfile.TemporaryDirectory() as temp:
        work = Path(temp)
        shutil.copyfile(args.wad, work / 'input.wad')
        for name in ('convert.py', 'link.py', 'poses.py', 'text.dat'):
            shutil.copyfile(ROOT / name, work / name)
        subprocess.run([sys.executable, 'convert.py'], cwd=work, check=True)
        for edition in targets:
            for name in ('layout.json', 'generate.py', 'engine.dat'):
                dest = 'engine.bin' if name == 'engine.dat' else name
                shutil.copyfile(ROOT / edition / name, work / dest)
            subprocess.run([sys.executable, 'generate.py'], cwd=work, check=True)
            subprocess.run([sys.executable, '-c', 'import link; link.Path("result.prg").write_bytes(link.link())'],
                           cwd=work, check=True)
            result = args.out / ('Hangar20-' + edition + '.prg')
            shutil.copyfile(work / 'result.prg', result)
            print('Verified', result)


if __name__ == '__main__':
    main()
