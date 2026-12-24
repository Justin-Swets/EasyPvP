"""Downloads the game tables and the game's font that the tests use: python tests/get_tables.py data/db"""
import os, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
BUILD, FONT = '1.60.1.71542', 615960
TABLES = '''AreaPOI AreaPOIState Holidays Item ItemExtendedCost ItemSparse ItemSubClass ManifestInterfaceData UiTextureAtlas
 UiTextureAtlasElement UiTextureAtlasMember'''.split()
db = sys.argv[1]
art = os.path.join(os.path.dirname(os.path.abspath(db)), 'art')
os.makedirs(db, exist_ok=True); os.makedirs(art, exist_ok=True)


def get(job):
    url, path = job
    request = urllib.request.Request('https://wago.tools/' + url, headers={'User-Agent': 'addon-tests'})
    with urllib.request.urlopen(request, timeout=90) as r, open(path, 'wb') as f:
        f.write(r.read())
    return os.path.basename(path)


jobs = [(f'db2/{t}/csv?build={BUILD}', os.path.join(db, t + '.csv')) for t in TABLES]
jobs.append((f'api/casc/{FONT}?download&version={BUILD}', os.path.join(art, 'friz.ttf')))
with ThreadPoolExecutor(4) as pool:
    print('saved', ', '.join(pool.map(get, jobs)))
