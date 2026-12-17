"""Queue a Lua job for Studio and wait for its result.  usage: python run.py job.lua [timeout]"""
import os, sys, time, shutil

ROOT = os.path.dirname(os.path.abspath(__file__))
src = sys.argv[1]
timeout = float(sys.argv[2]) if len(sys.argv) > 2 else 120
jid = time.strftime('%H%M%S') + '_' + str(time.time_ns() % 1000000) + '_' + os.path.splitext(os.path.basename(src))[0]
jid = ''.join(c for c in jid if c.isalnum() or c in '-_')
shutil.copy(src, os.path.join(ROOT, 'queue', jid + '.lua'))
res = os.path.join(ROOT, 'results', jid + '.txt')
t0 = time.time()
while time.time() - t0 < timeout:
    if os.path.exists(res):
        time.sleep(0.2)
        print(open(res, encoding='utf-8', errors='replace').read())
        sys.exit(0)
    time.sleep(0.3)
lp = os.path.join(ROOT, 'last_poll.txt')
age = time.time() - float(open(lp).read()) if os.path.exists(lp) else None
print('TIMEOUT waiting for Studio (last plugin poll %s s ago)' % (round(age, 1) if age else 'never'))
sys.exit(1)
