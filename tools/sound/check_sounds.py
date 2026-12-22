"""Measures every sound and song, since a script can't listen to them.

    pip install numpy soundfile
    python tools/sound/check_sounds.py

Prints a table and fails on: clipping, a wrong peak or loudness, clicks at the
start, the end or the seam of a loop, silence inside, and lopsided spectra.
Passing means nothing is broken. It doesn't mean it sounds good: listen before
uploading.
"""

import pathlib
import sys

import numpy as np
import soundfile

ROOT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sounds"
ONCE = {"victory", "defeat"}


def db(x):
    return 20 * np.log10(max(x, 1e-9))


def loudness(data, rate):
    """LUFS as in ITU-R BS.1770, with its two filters applied as curves."""
    size = len(data)
    f = np.fft.rfftfreq(size, 1 / rate)
    s = 1j * np.tan(np.pi * np.minimum(f, rate / 2 - 1) / rate)
    k, q, gain = np.tan(np.pi * 1681.97 / rate), 0.7072, 10 ** (3.99984 / 20)
    shelf = (gain * s**2 + gain**0.4997 * k / q * s + k * k) / (s**2 + k / q * s + k * k)
    k, q = np.tan(np.pi * 38.135 / rate), 0.5003
    high = s**2 / (s**2 + k / q * s + k * k)
    weighted = np.fft.irfft(np.fft.rfft(data, axis=0) * (shelf * high)[:, None], size, axis=0)
    block, hop = int(0.4 * rate), int(0.1 * rate)
    if size < block:
        weighted, size = np.pad(weighted, ((0, block - size), (0, 0))), block
    power = np.array([(weighted[i : i + block] ** 2).mean(axis=0).sum() for i in range(0, size - block + 1, hop)])
    level = -0.691 + 10 * np.log10(power + 1e-12)
    loud = power[level > -70]
    if not len(loud):
        return -99.0
    gate = -0.691 + 10 * np.log10(loud.mean()) - 10
    return -0.691 + 10 * np.log10(power[level > max(gate, -70)].mean())


def seam(mono, loop):
    """The jump where the sound starts again (or starts and ends), next to its usual steps."""
    usual = np.percentile(np.abs(np.diff(mono)), 99.5) + 1e-4
    jump = abs(mono[0] - mono[-1]) if loop else max(abs(mono[0]), abs(mono[-1]))
    return jump / usual


def shares(mono, rate):
    power = np.abs(np.fft.rfft(mono)) ** 2
    f = np.fft.rfftfreq(len(mono), 1 / rate)
    total = power[f > 20].sum()
    return [power[(f >= a) & (f < b)].sum() / total for a, b in ((20, 200), (200, 2000), (2000, 8000), (8000, 23000))]


def quiet(mono, rate):
    """The longest silence before the last sound, in seconds."""
    step = int(0.02 * rate)
    on = [np.abs(mono[i : i + step]).max() > 0.004 for i in range(0, len(mono), step)]
    last = max((i for i, x in enumerate(on) if x), default=0)
    longest = run = 0
    for x in on[: last + 1]:
        run = 0 if x else run + 1
        longest = max(longest, run)
    return longest * 0.02


def main():
    failed = []
    print(f"{'':18}{'sec':>6}{'KB':>6}{'peak':>7}{'LUFS':>7}{'seam':>6}{'gap':>6}   <200  -2k  -8k  >8k")
    for path in sorted(ROOT.glob("*.wav")) + sorted((ROOT / "music").glob("*.ogg")):
        data, rate = soundfile.read(path, always_2d=True)
        song, mono = path.suffix == ".ogg", data.mean(axis=1)
        loop = song and path.stem not in ONCE
        peak, loud, jump = db(np.abs(data).max()), loudness(data, rate), seam(mono, loop)
        low, mid, high, top = shares(mono, rate)
        gap = quiet(mono, rate)
        print(
            f"{path.stem:18}{len(data) / rate:6.2f}{path.stat().st_size // 1024:6}{peak:7.1f}{loud:7.1f}{jump:6.2f}{gap:6.2f}"
            f"   {low:4.0%} {mid:4.0%} {high:4.0%} {top:4.0%}"
        )
        checks = {
            "clips": peak > -0.2,
            "peak": not (-7 if song else -1.6) <= peak,
            "loudness": song and not -19 <= loud <= -13,
            "click": jump > 1.5,
            "silence inside": gap > 0.35,
            "length": song and loop and not 30 <= len(data) / rate <= 60,
            "muddy": song and low > 0.75,
            "harsh": song and high + top > 0.35,
            "offset": song and abs(mono.mean()) > 0.01,
        }
        failed += [f"{path.stem}: {what}" for what, bad in checks.items() if bad]
    print("\n".join(failed) or "Nothing is broken. A person still has to listen.")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
