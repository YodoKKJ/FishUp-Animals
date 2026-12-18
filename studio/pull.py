"""Pull scripts' .Source from Studio into ../src.  usage: python pull.py ../src/<path>.lua [...]"""
import os, sys, subprocess, re
ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.normpath(os.path.join(ROOT, '..', 'src'))
paths = [os.path.normpath(os.path.abspath(p)) for p in sys.argv[1:]]
items = []
for p in paths:
    rel = os.path.relpath(p, SRC).replace('\\', '/')
    m = re.match(r'(.+)\.(Script|LocalScript|ModuleScript)\.lua$', rel)
    parts = m.group(1).split('/')
    items.append((p, parts))
lua = ['return function(log)']
for i, (p, parts) in enumerate(items):
    chain = 'game:GetService("%s")' % parts[0]
    for n in parts[1:]:
        chain = '(%s and %s:FindFirstChild("%s"))' % (chain, chain, n) if False else chain + ':FindFirstChild("%s")' % n
    lua.append('do local ok, s = pcall(function() return %s end)' % chain)
    lua.append(' log("@@BEGIN %d") log(ok and s and s.Source or "@@MISSING") log("@@END %d") end' % (i, i))
lua.append(' return "ok" end')
tag = 'jobs_pull_%d_%d' % (os.getpid(), int(__import__('time').time() * 1000) % 100000)
job = os.path.join(ROOT, tag + '.lua')
open(job, 'w', encoding='utf-8').write('\n'.join(lua))
subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'run.py'), job, '90'], capture_output=True)
res = sorted(f for f in os.listdir(os.path.join(ROOT, 'results')) if f.endswith(tag + '.txt'))[-1]
os.remove(job)
out = open(os.path.join(ROOT, 'results', res), encoding='utf-8', errors='replace').read().replace('\r\n', '\n')
for i, (p, parts) in enumerate(items):
    m = re.search(r'@@BEGIN %d\n(.*?)\n@@END %d' % (i, i), out, re.S)
    if not m or m.group(1).strip() == '@@MISSING':
        print('FAIL', p); continue
    open(p, 'w', encoding='utf-8', newline='').write(m.group(1))
    print('pulled', os.path.relpath(p, SRC), len(m.group(1)))
