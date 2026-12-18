"""Push local script sources (src/<path>.<Class>.lua) into Studio via FishBridge.
usage: python push.py <file under src> [more files...]"""
import os, sys, subprocess, re
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(os.path.dirname(HERE), 'src')

def lua_long(s):
    n = 0
    while ']' + '=' * n + ']' in s:
        n += 1
    eq = '=' * n
    return '[' + eq + '[\n' + s + ']' + eq + ']'

parts = []
for f in sys.argv[1:]:
    full = os.path.abspath(f if os.path.isabs(f) else os.path.join(os.getcwd(), f))
    rel = os.path.relpath(full, SRC).replace('\\', '/')
    m = re.match(r'(.*)\.(Script|LocalScript|ModuleScript)\.lua$', rel)
    if not m:
        sys.exit('bad name: ' + rel)
    path, cls = m.group(1).split('/'), m.group(2)
    code = open(full, encoding='utf-8').read()
    parts.append('do local path = {%s} local inst = game:GetService(path[1]) for i = 2, #path do inst = inst and inst:FindFirstChild(path[i]) end\n'
                 'if not inst then error("missing " .. table.concat(path, ".")) end\n'
                 'if not inst:IsA("%s") then error("wrong class " .. inst:GetFullName()) end\n'
                 'inst.Source = %s\nlog("pushed", inst:GetFullName(), #inst.Source) end\n'
                 % (', '.join('"%s"' % p for p in path), cls, lua_long(code)))
# unique temp job per call: several pushes at once must never send each other's code
job = os.path.join(HERE, 'jobs_push_%d_%d.lua' % (os.getpid(), int(__import__('time').time() * 1000) % 100000))
open(job, 'w', encoding='utf-8').write('return function(log)\n' + '\n'.join(parts) + '\nreturn "ok"\nend\n')
r = subprocess.run([sys.executable, '-I', os.path.join(HERE, 'run.py'), job, '60'])
try:
    os.remove(job)
except OSError:
    pass
sys.exit(r.returncode)
