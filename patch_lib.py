import sys
def load(): return open('code.html').read()
def save(s): open('code.html','w').write(s)
def rep(s, old, new, n=1):
    c = s.count(old)
    if c != n:
        print("PATCH FAIL (count=%d, want %d): %s" % (c, n, old[:120])); sys.exit(1)
    return s.replace(old, new)
