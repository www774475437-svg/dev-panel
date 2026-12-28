"""Reads each app's public Firebase client settings from that app's own source and writes
lib/generated/fb_config.g.dart (never committed). One place to change them: the app itself.

Usage: python3 -I tool/gather_config.py <folder holding the repos, or «web» to read them from GitHub> <output file>
"""
import json, pathlib, re, shutil, subprocess, sys, tempfile, urllib.request

SRC = {
    'tibyan': ('smart-mushaf', 'lib/services/cloud.dart'),
    'chroma': ('quran-chroma', 'web/index.html'),
    'muntaqayat': ('muntaqayat', 'lib/services/cloud.dart'),
    'ibnshabira': ('ibn-alshabira', 'lib/services/cloud.dart'),
    'salman': ('alemad', 'lib/services/cloud.dart'),
    'sada': ('sada-app', 'lib/services/fb_config.dart'),
    'alaudi': ('alaudi', 'lib/services/fb_config.dart'),
    'library': ('salafi-library', 'lib/cloud.dart'),
    'ledger': ('smart-ledger', 'lib/services/account.dart'),
    'haramain': ('alharamain-foods', 'firebase-config.js'),
    'sanad': ('sanad', 'firebase/google-services.json'),
    'alhashidi': ('alhashidi', 'lib/services/mail.dart', 'lib/services/push.dart'),
}

# each app's own icon as it stands today; when one cannot be read, the kept copy stays
ICONS = {
    'tibyan': ('smart-mushaf', 'assets/images/logo.png'),
    'chroma': ('quran-chroma', 'ios/QuranChroma/Assets.xcassets/AppIcon.appiconset/icon-1024.png'),
    'muntaqayat': ('muntaqayat', 'tool/launcher/main_icon.png'),
    'ibn': ('ibn-alshabira', 'assets/icon/icon.png'),
    'alemad': ('alemad', 'assets/icon/icon.png'),
    'sada': ('sada-app', 'assets/images/icon.png'),
    'alaudi': ('alaudi', 'assets/images/icon.png'),
    'library': ('salafi-library', 'tool/launcher/main_icon.png'),
    'ledger': ('smart-ledger', 'assets/images/icon.png'),
    'masjid': ('masjid-translate', 'assets/icon.png'),
    'masmou3': ('masmou3', 'assets/images/icon.png'),
    'sathi': ('sathi', 'ios/Sathi/Assets.xcassets/AppIcon.appiconset/icon-1024.png'),
    'bahth': ('bahth-almasader', 'assets/icon.png'),
    'alhashidi': ('alhashidi', 'assets/images/icon.png'),
}


def icons(root):
    out = pathlib.Path(__file__).resolve().parent.parent / 'assets/images'
    for name, (repo, path) in ICONS.items():
        try:
            if root == 'web':
                b = urllib.request.urlopen(f'https://raw.githubusercontent.com/www774475437-svg/{repo}/HEAD/{path}', timeout=60).read()
            else:
                b = (pathlib.Path(root) / repo / path).read_bytes()
            with tempfile.TemporaryDirectory() as d:
                src, dst = pathlib.Path(d) / 'in.png', pathlib.Path(d) / 'out.jpg'
                src.write_bytes(b)
                if shutil.which('sips'):
                    subprocess.run(['sips', '-Z', '360', '-s', 'format', 'jpeg', '-s', 'formatOptions', '88', str(src), '--out', str(dst)], check=True, capture_output=True)
                else:
                    from PIL import Image
                    Image.open(src).convert('RGB').resize((360, 360), Image.LANCZOS).save(dst, quality=88)
                if dst.stat().st_size > 2000:
                    shutil.copyfile(dst, out / f'{name}.jpg')
        except Exception as e:
            print('icon kept as it was:', name, e)


def fetch(root, repo, path):
    if root == 'web':
        return urllib.request.urlopen(f'https://raw.githubusercontent.com/www774475437-svg/{repo}/HEAD/{path}', timeout=60).read().decode('utf-8', 'ignore')
    return (pathlib.Path(root) / repo / path).read_text(encoding='utf-8', errors='ignore')


def read(root, repo, path, more=None):
    s = fetch(root, repo, path)
    if more:
        s += '\n' + fetch(root, repo, more)
    key = re.search(r'AIza[0-9A-Za-z_-]{35}', s)
    pid = (re.search(r'"project_id":\s*"([a-z0-9-]+)"', s) or re.search(r"projectId['\"]?\s*:\s*['\"]([a-z0-9-]+)['\"]", s)
           or re.search(r"_project\s*=\s*'([a-z0-9-]+)'", s))
    ios = re.search(r"[iI]os\w*Client\w*\s*=\s*'([0-9]+-[a-z0-9]+)", s) or re.search(r"_iosClient\w*\s*=\s*\n?\s*'([0-9]+-[a-z0-9]+)", s)
    return key and key.group(0), pid and pid.group(1), ios.group(1) if ios else ''


def main():
    root, out = sys.argv[1], pathlib.Path(sys.argv[2])
    icons(root)
    rows, bad = [], []
    for app, src in SRC.items():
        try:
            k, p, c = read(root, *src)
        except OSError as e:
            k = p = c = ''
            print('missing', app, e)
        if not k or not p:
            bad.append(app)
            continue
        rows.append(f"  '{app}': FbConfig(key: {json.dumps(k)}, project: {json.dumps(p)}, iosClient: {json.dumps(c)}),")
        print(f'{app:12} project={p:20} sign-in client={"yes" if c else "no"}')
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("import '../services/fb_config.dart';\n\nconst kFb = <String, FbConfig>{\n" + '\n'.join(rows) + '\n};\n', encoding='utf-8')
    if bad:
        sys.exit('no settings found for: ' + ', '.join(bad))


main()
