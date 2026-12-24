"""Reads each app's public Firebase client settings from that app's own source and writes
lib/generated/fb_config.g.dart (never committed). One place to change them: the app itself.

Usage: python3 -I tool/gather_config.py <folder holding the repos, or «web» to read them from GitHub> <output file>
"""
import json, pathlib, re, sys, urllib.request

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
}


def read(root, repo, path):
    if root == 'web':
        s = urllib.request.urlopen(f'https://raw.githubusercontent.com/www774475437-svg/{repo}/HEAD/{path}', timeout=60).read().decode('utf-8', 'ignore')
    else:
        s = (pathlib.Path(root) / repo / path).read_text(encoding='utf-8', errors='ignore')
    key = re.search(r'AIza[0-9A-Za-z_-]{35}', s)
    pid = (re.search(r'"project_id":\s*"([a-z0-9-]+)"', s) or re.search(r"projectId['\"]?\s*:\s*['\"]([a-z0-9-]+)['\"]", s)
           or re.search(r"_project\s*=\s*'([a-z0-9-]+)'", s))
    ios = re.search(r"[iI]os\w*Client\w*\s*=\s*'([0-9]+-[a-z0-9]+)", s) or re.search(r"_iosClient\w*\s*=\s*\n?\s*'([0-9]+-[a-z0-9]+)", s)
    return key and key.group(0), pid and pid.group(1), ios.group(1) if ios else ''


def main():
    root, out = sys.argv[1], pathlib.Path(sys.argv[2])
    rows, bad = [], []
    for app, (repo, path) in SRC.items():
        try:
            k, p, c = read(root, repo, path)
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
