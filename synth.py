import numpy as np, json, io, wave, base64
from scipy.signal import lfilter, butter, sosfilt
SR = 22050
rng = np.random.default_rng(20261126)
orig = json.load(open('orig_stats.json'))

def T(d): return np.arange(int(d * SR)) / SR
def noise(n): return rng.standard_normal(n)
def exp_env(t, tau, att=0.002):
    e = np.exp(-t / tau); a = np.minimum(1, t / max(att, 1e-4)); return e * a
def phase(f): return 2 * np.pi * np.cumsum(f) / SR
def sweep(t, f0, f1, curve='exp'):
    if curve == 'exp': return f0 * (f1 / f0) ** (t / t[-1])
    return f0 + (f1 - f0) * t / t[-1]
def lp(x, fc, order=2): return sosfilt(butter(order, min(fc, SR * 0.45), 'low', fs=SR, output='sos'), x)
def hp(x, fc, order=2): return sosfilt(butter(order, fc, 'high', fs=SR, output='sos'), x)
def bp(x, lo, hi): return sosfilt(butter(2, [lo, min(hi, SR * 0.45)], 'band', fs=SR, output='sos'), x)
def svf(x, fc, q=0.7, mode='lp'):
    # Chamberlin state-variable filter with per-sample cutoff
    fc = np.broadcast_to(fc, x.shape); f = 2 * np.sin(np.pi * np.minimum(fc, SR * 0.4) / SR); qq = 1 / q
    lo = bpv = 0.0; out = np.empty_like(x)
    for i in range(len(x)):
        lo += f[i] * bpv; hi = x[i] - lo - qq * bpv; bpv += f[i] * hi
        out[i] = lo if mode == 'lp' else bpv if mode == 'bp' else hi
    return out
def tone(f, harm=(1.0,), tri=False):
    p = phase(f); y = 0
    for k, a in enumerate(harm, 1): y = y + a * np.sin(k * p)
    return y
def saw(f, nh=6, rolloff=1.0):
    p = phase(f); y = 0
    for k in range(1, nh + 1): y = y + np.sin(k * p) / k ** rolloff
    return y
def reverb(x, wet=0.25, size=1.0):
    ds = [int(SR * d * size) for d in (0.0297, 0.0371, 0.0411, 0.0437)]
    x2 = np.concatenate([x, np.zeros(int(SR * 0.35 * size))]); acc = np.zeros_like(x2)
    for d in ds:
        a = np.zeros(d + 1); a[0] = 1; a[d] = -0.62
        acc += lfilter([1], a, x2)
    for d, g in ((int(SR * 0.005), 0.7), (int(SR * 0.0017), 0.7)):
        b = np.zeros(d + 1); b[0] = g; b[d] = 1; a = np.zeros(d + 1); a[0] = 1; a[d] = g
        acc = lfilter(b, a, acc)
    acc = lp(acc, 4200)
    return x2 + wet * acc / 2
def fit(x, n):
    x = x[:n]; return np.pad(x, (0, n - len(x)))
def fade(x, ms=6):
    n = int(SR * ms / 1000); x = x.copy(); x[-n:] *= np.linspace(1, 0, n); x[:3] *= np.array([0.2, 0.6, 0.9]); return x

def shoot(v):
    r = np.random.default_rng(100 + v); d = 0.12; t = T(d)
    f0 = r.uniform(1500, 1950); f1 = r.uniform(330, 520); f = sweep(t, f0, f1)
    y = 0.7 * tone(f * (1 + 0.012 * np.sin(2 * np.pi * 38 * t)), (1, 0.28)) + 0.22 * saw(f * 0.5, 4)
    click = hp(noise(len(t)) * np.exp(-t / 0.004), 2500) * 0.5
    y = (y + click) * exp_env(t, r.uniform(0.032, 0.05), 0.0012)
    return lp(np.tanh(1.4 * y), 7500)
def enemyshoot(v):
    r = np.random.default_rng(200 + v); d = 0.24; t = T(d)
    f = sweep(t, r.uniform(500, 640), r.uniform(120, 160))
    body = 0.6 * saw(f, 5, 1.2) + 0.5 * tone(f * 0.5)
    sweepc = 2600 * np.exp(-t / 0.07) + 350
    y = svf(body, sweepc, 1.2, 'lp') * exp_env(t, r.uniform(0.07, 0.1), 0.004)
    y += 0.35 * bp(noise(len(t)), 700, 1400) * np.exp(-t / 0.018)
    return lp(np.tanh(1.2 * y), 3600)
def hit(v):
    r = np.random.default_rng(300 + v); t = T(0.08)
    th = tone(sweep(t, r.uniform(200, 260), 90)) * np.exp(-t / 0.022)
    n = bp(noise(len(t)), r.uniform(1100, 1700), 4200) * np.exp(-t / 0.012)
    return np.tanh(1.6 * (0.8 * th + 0.7 * n))
def tink(v):
    r = np.random.default_rng(400 + v); t = T(0.16); f = r.uniform(1500, 2300)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.05) + 0.55 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / 0.03) + 0.3 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / 0.014)
    return y * np.minimum(1, t / 0.0008)
def boom(v):
    r = np.random.default_rng(500 + v); t = T(0.5)
    n = svf(noise(len(t)), 2600 * np.exp(-t / 0.09) + 130, 0.8, 'lp')
    sub = tone(sweep(t, r.uniform(90, 110), 36)) * np.exp(-t / 0.16)
    y = (0.9 * n * exp_env(t, 0.13, 0.002) + 1.1 * sub) 
    y = np.tanh(1.3 * y)
    return reverb(y, 0.22)[: len(t)]
def boombig():
    t = T(1.25); r = np.random.default_rng(600)
    n = svf(noise(len(t)), 3000 * np.exp(-t / 0.22) + 110, 0.8, 'lp')
    sub = tone(sweep(t, 80, 28)) * np.exp(-t / 0.45)
    rumble = lp(noise(len(t)), 140) * np.exp(-t / 0.5) * 3
    crack = np.zeros(len(t)); idx = r.integers(int(SR * 0.04), int(SR * 0.7), 60)
    for i in idx: crack[i] += r.uniform(-1, 1) * np.exp(-(i / SR) / 0.35)
    crack = hp(lp(crack, 5000), 400) * 1.5
    y = n * exp_env(t, 0.3, 0.002) + 1.1 * sub + rumble + crack
    return reverb(np.tanh(1.2 * y), 0.3, 1.3)[: len(t)]
def cannondown():
    t = T(0.95); f = sweep(t, 950, 85) * (1 + 0.03 * np.sin(2 * np.pi * 9 * t))
    whine = (0.6 * tone(f) + 0.25 * saw(f, 4)) * np.minimum(1, t / 0.02) * np.exp(-np.maximum(0, t - 0.5) / 0.12)
    siz = hp(noise(len(t)), 2500) * 0.12 * np.exp(-t / 0.5)
    b = boom(9); y = whine + siz; y[int(SR * 0.52): int(SR * 0.52) + len(b)] += fit(b, len(y) - int(SR * 0.52)) * 1.1
    return reverb(np.tanh(y), 0.2)[: len(t)]
def roll():
    t = T(0.46); fc = 500 + 2200 * np.sin(np.pi * np.clip(t / 0.46, 0, 1)) ** 1.2
    y = svf(noise(len(t)), fc, 1.4, 'bp') * np.sin(np.pi * np.clip(t / 0.46, 0, 1)) ** 1.5
    y += 0.12 * tone(sweep(t, 280, 720)) * np.sin(np.pi * t / 0.46)
    return y
def charge():
    t = T(1.0); f = sweep(t, 180, 1400); trem = 1 + 0.35 * np.sin(2 * np.pi * (10 + 18 * t) * t)
    y = (tone(f, (1, 0.3, 0.1)) * trem + 0.15 * hp(noise(len(t)), 3000) * (t / 1.0)) * np.minimum(1, t / 0.25) ** 1.5
    y[-int(SR * 0.02):] *= np.linspace(1, 0, int(SR * 0.02)); return y
def lock():
    t = T(0.085); f = np.where(t < 0.04, sweep(t, 1050, 1500, 'lin'), 1500)
    return tone(f, (1, 0.15)) * np.sin(np.pi * np.clip(t / 0.085, 0, 1)) ** 0.5 * 0.9
def launch():
    t = T(0.42); fc = 200 + 1700 * (t / 0.42) ** 1.4
    y = svf(noise(len(t)), fc, 0.9, 'lp') * np.sin(np.pi * np.clip(t / 0.42, 0, 1) ** 0.8)
    y += 0.5 * tone(sweep(t, 70, 150)) * np.sin(np.pi * t / 0.42); return y
def tell():
    t = T(0.9); f = sweep(t, 330, 560, 'lin') * (1 + 0.02 * np.sin(2 * np.pi * 7 * t))
    y = (0.6 * tone(f, (1, 0.25)) + 0.25 * tone(f * 2.01)) * (0.65 + 0.35 * np.sin(2 * np.pi * (5 + 4 * t) * t))
    y *= np.minimum(1, t / 0.05) * np.minimum(1, (0.9 - t) / 0.04) * (0.25 + 0.75 * (t / 0.9) ** 1.2)
    return lp(y, 3200)
def warn():
    t = T(2.0); sw = 0.5 - 0.5 * np.cos(2 * np.pi * 1.0 * t); f = 520 + 260 * sw
    y = 0.5 * tone(f, (1, 0.3, 0.12)) + 0.25 * tone(np.full_like(t, 130), (1, 0.5))
    y *= (0.75 + 0.25 * sw) * np.minimum(1, t / 0.05) * np.minimum(1, (2.0 - t) / 0.1)
    return lp(np.tanh(1.5 * y), 3000)
def hurt():
    t = T(0.46); th = tone(sweep(t, 150, 50)) * np.exp(-t / 0.12)
    n = bp(noise(len(t)), 300, 2200) * np.exp(-t / 0.05); d = tone(sweep(t, 420, 140)) * np.exp(-t / 0.09) * 0.3
    return reverb(np.tanh(1.5 * (1.0 * th + 0.8 * n + d)), 0.2)[: len(t)]
def ring():
    t = T(0.42); f = 1320
    y = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.2) + 0.5 * np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-t / 0.15) + 0.3 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t / 0.1)
    return reverb(y * np.minimum(1, t / 0.003), 0.25, 0.6)[: len(t)]
def ui():
    t = T(0.065); y = tone(sweep(t, 1900, 1250)) * np.exp(-t / 0.014) + 0.15 * hp(noise(len(t)), 2000) * np.exp(-t / 0.004)
    return y * np.minimum(1, t / 0.001)
def swoop():
    t = T(0.72); u = np.clip(t / 0.72, 0, 1); fc = 350 + 1500 * np.sin(np.pi * u) ** 1.1
    y = svf(noise(len(t)), fc, 1.1, 'bp') * np.sin(np.pi * u) ** 1.4 + 0.1 * tone(sweep(t, 400, 260)) * np.sin(np.pi * u)
    return y
def win():
    t = T(2.4); y = np.zeros(len(t)); notes = [(0, 523.25), (0.13, 659.25), (0.26, 783.99), (0.39, 1046.5)]
    for st, f in notes:
        tt = t - st; m = tt >= 0; e = np.where(m, np.exp(-np.maximum(tt, 0) / 0.9) * np.minimum(1, np.maximum(tt, 0) / 0.006), 0)
        y += e * (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-np.maximum(tt, 0) / 0.3) + 0.25 * np.sin(2 * np.pi * f * 1.004 * t))
    y += 0.25 * np.sin(2 * np.pi * 261.6 * t) * np.exp(-t / 1.2) * np.minimum(1, t / 0.05)
    return reverb(y, 0.4, 1.4)[: len(t)]
def stun():
    t = T(0.5); am = (np.sign(np.sin(2 * np.pi * 55 * t)) * 0.5 + 0.5); n = bp(noise(len(t)), 800, 4500) * am * np.exp(-t / 0.22)
    z = tone(sweep(t, 1300, 180) * (1 + 0.4 * np.sin(2 * np.pi * 30 * t)), (1, 0.4)) * np.exp(-t / 0.2) * 0.5
    return np.tanh(1.3 * (n + z))

SPEC = {  # name: (generator, rms weight)
    'shoot': (lambda: [shoot(i) for i in (1, 2, 3)], 0.9),
    'enemyshoot': (lambda: [enemyshoot(i) for i in (1, 2, 3)], 0.6),
    'hit': (lambda: [hit(i) for i in (1, 2, 3)], 0.95),
    'tink': (lambda: [tink(i) for i in (1, 2)], 0.9),
    'boom': (lambda: [boom(i) for i in (1, 2, 3)], 0.9),
    'boombig': (lambda: [boombig()], 0.9), 'cannondown': (lambda: [cannondown()], 0.9),
    'roll': (lambda: [roll()], 1.0), 'charge': (lambda: [charge()], 0.55), 'lock': (lambda: [lock()], 0.8),
    'launch': (lambda: [launch()], 1.0), 'tell': (lambda: [tell()], 0.55), 'warn': (lambda: [warn()], 0.5),
    'hurt': (lambda: [hurt()], 0.95), 'ring': (lambda: [ring()], 0.9), 'ui': (lambda: [ui()], 0.9),
    'swoop': (lambda: [swoop()], 0.8), 'win': (lambda: [win()], 1.3), 'stun': (lambda: [stun()], 0.9),
}
def to_wav(x):
    pcm = (np.clip(x, -1, 1) * 32767).astype('<i2'); b = io.BytesIO(); w = wave.open(b, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes()); w.close(); return b.getvalue()
out = {}; report = []
for name, (gen, wt) in SPEC.items():
    vs = gen(); tr = orig[name][1] * wt
    for i, x in enumerate(vs, 1):
        x = fade(np.nan_to_num(x)); x = x - np.mean(x)
        rms = np.sqrt((x ** 2).mean()) + 1e-9; x = x * (tr / rms)
        pk = np.abs(x).max()
        if pk > 0.9: x = np.tanh(x / 0.9 * 1.0) * 0.9 if pk > 1.2 else x * (0.9 / pk)
        pk = np.abs(x).max(); key = name if i == 1 else f'{name}_{i}'
        out[key] = base64.b64encode(to_wav(x)).decode(); report.append((key, round(len(x) / SR, 2), round(float(pk), 2), round(float(np.sqrt((x ** 2).mean())), 3)))
json.dump(out, open('audio_new.json', 'w'))
tot = sum(len(v) for v in out.values())
for r in report: print(r)
print('total base64 KB', tot // 1024, 'orig', sum(len(v) for v in json.load(open('audio_v7.json')).values()) // 1024)
