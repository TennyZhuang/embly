"""Run inside art/. Pass another capture directory to draw a new run."""
from pathlib import Path
import json,sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from summarize import load
Path('data.json').write_text(json.dumps(load(Path(sys.argv[1] if len(sys.argv)>1 else '../results')),indent=2)+'\n')
