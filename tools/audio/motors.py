"""Generate periodic exhaust pressure and intake loops. Python 3 + NumPy."""
from pathlib import Path
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[2] / "GodotProject"
RATE = 24000
N = RATE * 4
t = np.arange(N) / RATE
f = np.fft.rfftfreq(N, 1/RATE)
rng = np.random.default_rng(49)


def filtered(x, lo, hi):
    band = (1 - np.exp(-(f / lo)**4)) / np.sqrt(1 + (f / hi)**8)
    return np.fft.irfft(np.fft.rfft(x) * band)


def noise(lo, hi):
    a = filtered(rng.normal(size=N), lo, hi)
    return a / a.std()


def render(path, cylinders, rate, rough, intake=False):
    # Cycle-locked phase wander, unequal pulses per cylinder and exhaust reflections.
    phase = rate*t + .055*noise(.5, 3) + rough*.055*noise(4, 17)
    firing = phase % 1
    gain = (np.array([1., .79, .92, .84, 1.04, .86]) if cylinders==6
            else np.array([1., .52, .87, .65]))
    gain = gain[np.floor(phase).astype(int) % cylinders]
    pressure = gain * (1 + rough*.16*noise(1, 24))
    pressure *= np.exp(-firing*(6+rough*5)) * (1-np.exp(-firing*45))
    body = pressure + .43*np.roll(pressure, 39) - .32*np.roll(pressure, 102)
    body += (.06+pressure*.3)*noise(65, 310 if intake else 175)
    body += (pressure+.018)*noise(180, 680)*(.12+rough*.36)
    body = filtered(body, 36, 290 if intake else 380+rough*140)
    out = filtered(np.tanh(body/body.std()*(.56+.26*rough)), 32, 490+rough*120)
    out *= min(.94/np.max(abs(out)), .32/out.std())
    with wave.open(str(ROOT/path), 'wb') as stream:
        stream.setparams((1, 2, RATE, N, 'NONE', ''))
        stream.writeframes((out*32767).astype('<i2').tobytes())


render('audio/six.wav', 6, 96, .14)
render('prologue/load.wav', 6, 72, .24, True)
render('audio/exhaust.wav', 4, 76, 1.)
