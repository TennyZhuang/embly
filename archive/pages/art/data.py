from pathlib import Path
import json,sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import summarize
raw = summarize.load(Path('../results'))
rows = {r['task']:r for r in summarize.summary(raw) if r['input']=='full'}
print(json.dumps(rows,indent=2))
