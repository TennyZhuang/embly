from fontTools.ttLib import TTFont
from pathlib import Path
out=Path('font')
out.mkdir(exist_ok=True)
for nm in ('inter-tight','ibm-plex-mono'):
    for path in Path('node_modules/@fontsource/'+nm+'/files').glob(nm+'-latin-[456789]00-*.woff2'):
        font=TTFont(path)
        font.flavor=None
        font.save(out/(path.stem+'.ttf'))
