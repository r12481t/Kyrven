import json, base64, io, wave
import numpy as np
src = open('/home/claude/v9/synth.py').read()
exec(src.split('\ndef shoot(v):')[0])

def boost_start():
    d = 1.0; t = T(d)
    n = noise(len(t))
    fc = 320 * (10 ** (1.05 * t / d))
    wh = svf(n, fc, 2.4, 'bp')
    env = (1 - np.exp(-t / 0.045)) * np.exp(-np.maximum(t - 0.22, 0) / 0.4)
    sub = np.sin(phase(sweep(t, 110, 40))) * np.exp(-t / 0.2)
    ton = np.sin(phase(sweep(t, 130, 540))) * 0.16 * env
    sw = saw(sweep(t, 80, 240), 8, 1.0) * 0.22 * env
    hiss = hp(n, 4500) * 0.18 * env
    y = wh * 2.6 * env + 1.5 * sub + ton + sw + hiss * 0.5
    return lp(np.tanh(1.2 * y), 6500)

def boost_loop():
    N = int(SR * 1.8); X = int(SR * 0.25); total = N + X
    t = np.arange(total) / SR
    n = noise(total)
    rumble = lp(n, 650) * 1.0
    mid = bp(n, 700, 2000) * 0.3
    hiss = bp(n, 3200, 7000) * 0.1
    hum = saw(np.full(total, 84.0), 8, 0.6) * 0.14 + np.sin(2 * np.pi * 42 * t) * 0.18
    am = 0.88 + 0.12 * np.sin(2 * np.pi * (10 / 1.8) * t)
    y = (rumble + mid + hiss + hum) * am
    ang = np.linspace(0, np.pi / 2, X)
    out = y[:N].copy()
    out[:X] = y[:X] * np.sin(ang) + y[N:N + X] * np.cos(ang)
    return out

def boost_end():
    d = 0.45; t = T(d)
    n = noise(len(t))
    fc = 2800 * (0.14 ** (t / d))
    wh = svf(n, fc, 2.0, 'bp')
    env = np.exp(-t / 0.15) * np.minimum(1, t / 0.01)
    sub = np.sin(phase(sweep(t, 70, 36))) * np.exp(-t / 0.12) * 0.4
    return lp(np.tanh(1.1 * (wh * 2.2 * env + sub)), 5500)

def to_wav(x):
    pcm = (np.clip(x, -1, 1) * 32767).astype('<i2'); b = io.BytesIO(); w = wave.open(b, 'wb')
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes()); w.close(); return b.getvalue()

audio = json.load(open('/home/claude/v9/audio.json'))
for k in [k for k in audio if k.startswith('boost')]: del audio[k]
SPEC = {'boost': (boost_start(), orig['roll'][1] * 1.05),
        'boostloop': (boost_loop(), orig['roll'][1] * 0.42),
        'boostend': (boost_end(), orig['roll'][1] * 0.6)}
for name, (x, tr) in SPEC.items():
    x = np.nan_to_num(x); x = x - np.mean(x)
    if name != 'boostloop': x = fade(x)
    x = x * (tr / (np.sqrt((x ** 2).mean()) + 1e-9)); pk = np.abs(x).max()
    if pk > 0.9: x = np.tanh(x / 0.9) * 0.9
    audio[name] = base64.b64encode(to_wav(x)).decode()
    np.save(f'/home/claude/v9/_{name}.npy', x)
    print(name, round(len(x) / SR, 2), 'peak', round(float(np.abs(x).max()), 2), 'rms', round(float(np.sqrt((x ** 2).mean())), 3), 'edge', round(float(x[0]), 3), round(float(x[-1]), 3))
json.dump(audio, open('/home/claude/v9/audio.json', 'w'))
print('entries', len(audio), 'roll rms ref', orig['roll'][1])
