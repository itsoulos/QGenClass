#!/usr/bin/env bash
exec python3 - "$@" <<'PY'
import argparse,csv,math,re,statistics,time,sys
from pathlib import Path
p=argparse.ArgumentParser(description='Compare QGenClass Z-score and raw runs')
p.add_argument('dataset'); p.add_argument('--folds',type=int,default=10); p.add_argument('--runs',type=int,default=10); p.add_argument('--generations',type=int,default=2000); p.add_argument('--interval',type=float,default=5); p.add_argument('--once',action='store_true'); p.add_argument('--zscore-dir'); p.add_argument('--raw-dir'); p.add_argument('--no-color',action='store_true'); a=p.parse_args()
if min(a.folds,a.runs,a.generations,a.interval)<=0: p.error('Positive counts and interval required')
import os
color = sys.stdout.isatty() and not a.no_color and os.environ.get('TERM') != 'dumb' and 'NO_COLOR' not in os.environ
def paint(text, code):
    return f'\033[{code}m{text}\033[0m' if color else text
keys=['class_error_percent','accuracy_percent','precision','recall','f1score']; total=a.folds*a.runs
folders=[Path(a.raw_dir or f'NO_ZSCORE_RESULTS/{a.dataset}'),Path(a.zscore_dir or f'ZSCORE_RESULTS/{a.dataset}')]
def read(folder):
    files=list(folder.glob(a.dataset+'_*_summary_*.tsv'))
    if not files:return {},0,None,''
    f=max(files,key=lambda x:x.name.rsplit('_summary_',1)[-1]); rows={}; invalid=0
    try:
        with f.open() as stream:
            for r in csv.DictReader(stream,delimiter='\t'):
                try:
                    if not r['logfile']: continue
                    k=(int(r['fold']),int(r['run']),int(r['seed'])); v=[float(r[x]) for x in keys]
                    if not all(math.isfinite(x) for x in v) or not all(0<=x<=100 for x in v[:2]) or not all(0<=x<=1 for x in v[2:]) or abs(v[0]+v[1]-100)>0.001: raise ValueError()
                    rows[k]=v
                except (ValueError,TypeError,KeyError): invalid+=1
    except OSError: pass
    # Only logs belonging to the selected experiment prefix and timestamp or later.
    prefix,stamp=f.stem.rsplit('_summary_',1)
    logs=[x for x in folder.glob(prefix+'_fold*_seed*.log') if x.stem[-15:]>=stamp]
    status=''
    if logs:
        log=max(logs,key=lambda x:x.stat().st_mtime_ns)
        try:
            with log.open('rb') as s:
                s.seek(max(0,log.stat().st_size-65536)); tail=s.read().decode(errors='replace')
            g=re.findall(r'GENERATION\s*=\s*(\d+)\s+FITNESS\s*=\s*([^\s]+)',tail)
            m=re.search(r'_fold(\d+)_seed(\d+)_',log.name)
            status=(f'fold {m[1]} seed {m[2]} | ' if m else '')+('final metrics logged' if 'CLASS_ERROR:' in tail else f'gen {g[-1][0]}/{a.generations} fitness {g[-1][1]}' if g else 'waiting for progress')
        except OSError: pass
    return rows,invalid,f,status

def fmt(rows,i):
    v=[x[i] for x in rows.values()]
    return '—' if not v else f'{statistics.mean(v):.5f} ± {statistics.stdev(v):.5f}' if len(v)>1 else f'{v[0]:.5f} (n=1)'
try:
    while True:
        data=[read(f) for f in folders]; raw,z=[d[0] for d in data]; common=raw.keys()&z.keys()
        if sys.stdout.isatty() and not a.once: print('\033[2J\033[H',end='')
        print(paint(f'QGenClass | {a.dataset} | Z-score comparison | {time.strftime("%H:%M:%S")}', '1;96'))
        print(paint('═'*87, '36'))
        print('Mean ± sample SD across completed runs; latest summary per directory')
        for name,(rows,bad,f,status) in zip(['NONE','ZSCORE'],data):
            n=len(rows); filled=min(24,int(24*n/total)); bar=paint('█'*filled, '92' if name=='ZSCORE' else '94')+paint('░'*(24-filled),'90')
            state='COMPLETE' if n>=total else 'PARTIAL' if n else 'WAITING'
            print('\n'+paint(f'{name:7}', '1;92' if name=='ZSCORE' else '1;94')+f' [{bar}] '+paint(f'{n}/{total} ({100*n/total:.1f}%)', '1;97')+' | '+paint(state,'92' if n>=total else '93')+' | '+paint(f'invalid rows: {bad}', '91' if bad else '90'))
            print(paint(f'  {f or "Waiting for summary"}', '90')); print(paint('  '+status, '96') if status else '')
        print('\n'+paint(f'{"Metric":23} {"NONE":23} {"ZSCORE":23} {"Delta (paired)":>15}', '1;96'))
        print(paint('─'*87,'36'))
        for i,k in enumerate(keys):
            delta=statistics.mean(z[j][i]-raw[j][i] for j in common) if common else None
            ds='—' if delta is None else f'{delta:+.5f}'
            ds=paint(f'{ds:>15}', '1;92' if (delta<0 if i==0 else delta>0) else '1;91') if delta else paint(f'{ds:>15}', '90')
            print(f'{k:23} '+paint(f'{fmt(raw,i):23}', '94')+' '+paint(f'{fmt(z,i):23}', '92')+' '+ds)
        print(paint('─'*87,'36'))
        print(paint(f'Matched fold/run/seed: {len(common)} | Delta = Z-score minus NONE','93'))
        print('Ctrl+C stops monitor only.',flush=True)
        if a.once:break
        time.sleep(a.interval)
except KeyboardInterrupt: print('\nMonitor stopped.')
PY
