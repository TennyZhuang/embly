"""Verify the stored measurements offline and optionally package the current edition."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parent


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def verify_manifest():
    manifest = ROOT / 'SHA256SUMS'
    inputs = []
    for line in manifest.read_text().splitlines():
        digest, name = line.split('  ', 1)
        p = ROOT / name
        require(p.is_file() and not p.is_symlink() and p.resolve().is_relative_to(ROOT),
                f'Invalid path {name}')
        require(hashlib.sha256(p.read_bytes()).hexdigest() == digest, f'Changed file {name}')
        inputs.append(name)
    require(len(inputs) == len(set(inputs)), 'Duplicate path in SHA256SUMS')
    print(f'Checked {len(inputs)} file hashes.')
    return inputs


def replay(folder, script, source, table):
    proc = subprocess.run([sys.executable, '-IB', script, source], cwd=folder,
                          check=True, stdout=subprocess.PIPE)
    require(proc.stdout == (folder / table).read_bytes(), f'Mismatch in {folder / table}')


def verify_captures():
    archive = ROOT / 'archive'
    for folder in (ROOT, archive / 'combined', archive / 'pages'):
        second = 'reproduction' if folder.name == 'pages' and folder != ROOT else 'repeat'
        for capture in ('results', second):
            replay(folder, 'summarize.py', capture, capture + '/summary.txt')
        if second == 'repeat':
            for name in ('answers.csv', 'cli.json'):
                require((folder / 'results' / name).read_bytes() == (folder / second / name).read_bytes(),
                        f'Builds disagree on {folder / name}')
    replay(ROOT, 'summarize.py', 'validation/checkout', 'validation/checkout/summary.txt')
    for name in ('answers.csv', 'cli.json'):
        require((ROOT / 'results' / name).read_bytes() == (ROOT / 'validation/checkout' / name).read_bytes(),
                f'Clean checkout disagrees on {name}')
    for capture in ('first', 'repeat'):
        replay(archive / 'scaling', 'report.py', capture + '/times.csv', capture + '/summary.txt')
    replay(archive / 'working-set', 'summarize.py', 'results/samples.csv', 'results/summary.txt')
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(ROOT))
    from summarize import load
    data = load(ROOT / 'results')
    require(data == json.loads((ROOT / 'art/data.json').read_text()), 'Chart data mismatch')
    print('Reproduced ten tables. Answer ledgers, executable identities and chart data agree.')


def package(filename, inputs):
    # Exclude experiments, generated files, and repository-only tools.
    names = [name for name in inputs if not name.startswith(('archive/', 'validation/')) and
             name not in {'.gitignore', 'verify.py', 'README.md'}]
    with zipfile.ZipFile(filename, 'x', zipfile.ZIP_DEFLATED, compresslevel=9) as out:
        lines = []
        for name in names:
            target = 'README.md' if name == 'BENCHMARKS.md' else name
            content = (ROOT / name).read_bytes()
            out.writestr('embly/' + target, content)
            lines.append(f'{hashlib.sha256(content).hexdigest()}  {target}\n')
        out.writestr('embly/SHA256SUMS', ''.join(sorted(lines, key=lambda x: x[66:])))
    print(f'Wrote {filename} with the current materials.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--zip', type=Path, help='new zip file for the current edition')
    args = parser.parse_args()
    checked = verify_manifest()
    verify_captures()
    if args.zip:
        package(args.zip, checked)
