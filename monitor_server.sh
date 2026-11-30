#!/usr/bin/env python3
import csv, os, sys, time, statistics, re, math
from pathlib import Path
if len(sys.argv)!=2: sys.exit('Usage: ./monitor_server.sh DATASET')
base=Path(os.environ.get('RESULTS_DIR','results_competitive_server'))/sys.argv[1]
modes='sequential competitive competitive_f1 full_competitive full_competitive_f1'.split()
fields='class_error_percent accuracy_percent precision recall f1score'.split()
try:
 while True:
  lines=[f'QGenClass | {sys.argv[1]} | 2000 generations | 500 runs', 'Mean ± sample SD (completed runs only)']; total=0
  for mode in modes:
   d=base/mode; rows=[]
   try:
    with (d/'summary.tsv').open() as f:
     for r in csv.DictReader(f,delimiter='\t'):
      try:
       if all(math.isfinite(float(r[k])) for k in fields): rows.append(r)
      except (ValueError,TypeError,KeyError): pass
   except OSError: pass
   n=len(rows); total+=n
   lines.append(f'\n{mode}: {n}/100 '+('COMPLETE' if n==100 else 'PARTIAL' if n else 'WAITING'))
   if n:
    for k in fields:
     v=[float(r[k]) for r in rows]; lines.append(f'  {k:20} {statistics.mean(v):.5f} ± {statistics.stdev(v) if n>1 else 0:.5f}')
   logs=list(d.glob('*_fold*_seed*.log'))
   if logs and n<100:
    p=max(logs,key=lambda x:x.stat().st_mtime); m=re.search(r'_fold(\d+)_seed(\d+)_',p.name)
    with p.open('rb') as f:
     f.seek(max(0,p.stat().st_size-65536)); s=f.read().decode(errors='replace')
    g=[x for x in s.splitlines() if 'GENERATION' in x]; lines.append(f'  Latest fold/seed: {m.groups() if m else "?"} | '+(g[-1] if g else 'No generation yet'))
   if (d/'timing.txt').exists(): lines.append('  '+(d/'timing.txt').read_text().strip().replace('\n',' | '))
  lines.append(f'\nTotal: {total}/500 | Ctrl+C stops monitor only')
  print(('\033[H\033[2J' if sys.stdout.isatty() else '')+'\n'.join(lines),flush=True)
  if total==500 or '--once' in sys.argv: break
  time.sleep(2)
except KeyboardInterrupt: pass
