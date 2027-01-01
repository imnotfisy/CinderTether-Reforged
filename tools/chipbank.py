"""Bake the arcade SFX. Python 3, standard library only."""
from pathlib import Path
import math
import sys
import wave

RATE = 32000
ROOT = Path(__file__).resolve().parents[1] / "assets" / "chip"


def voice(kind, start, ms, hz, end, gain, decay=1.3):
    # Each event owns its oscillator. Sweep pitch at 240 Hz, mix at 4x.
    phase, reg = 0., 0x4d31
    for i in range(ms * 32):
        t = i / (ms * 32)
        f = hz * (end / hz) ** (int(t * ms * .24) / (ms * .24))
        amp = min(1, i/42, (ms*32-i-1)/100) * round(15*(1-t)**decay)/15
        sample = 0.
        for _ in range(4):
            phase += f/(4*RATE)
            if phase >= 1:
                phase -= 1
                reg = (reg >> 1) | (((reg ^ (reg >> 1)) & 1) << 14)
            if kind == 'n':
                sample += 2*(reg & 1)-1
            elif kind == 't':
                sample += round(15*abs(phase*2-1))/7.5-1
            else:
                duty = 1/int(kind)
                sample += (int(phase < duty)-duty)/(1-duty)
        yield start*32+i, gain*amp*sample/4


def riff(notes, spacing, length, gain, kind='4', start=0):
    seq = []
    for j, note in enumerate(notes):
        if note:
            f = 440 * 2**((note-69)/12)
            seq.append((kind,start+j*spacing,length,f,f,gain,1.1))
    return seq


# Time in milliseconds. Triangle body, noise transients and short pulse harmonics.
bank = {
    'menu': riff([74,81],29,54,.31),
    'start': riff([50,57,62,65,69],56,140,.36) + riff([38,45,50],112,190,.64,'t'),
    'wave': riff([62,69],58,100,.25) + riff([50],0,180,.55,'t'),
    'boss': riff([38,38,37,32],148,220,.45,'2') + riff([50,50,49,44],148,190,.27,'8',19)
            + [('n',0,520,1250,82,.36)],
    'melee': [('n',0,119,910,9600,.42),('8',20,85,168,700,.23)],
    'dash': [('n',0,188,11800,670,.48),('4',0,110,738,139,.36),('t',42,178,248,48,.73)],
    'bolt': [('8',0,132,880,233,.31),('t',0,107,440,116,.44)],
    'guard': [('n',0,68,6800,2200,.32),('4',0,116,196,391,.25)],
    'parry': riff([81,88,93],37,164,.33,'4') + riff([69,76,81],37,161,.38,'t',13)
             + [('n',0,48,14500,4520,.45)],
    'hurt': [('2',0,160,146,65,.45),('4',39,140,155,58,.34),('n',0,120,4500,410,.48)],
    'heal': riff([69,74,78,81,86],51,133,.35) + riff([57,62,69],102,198,.55,'t'),
    'forge': [('n',0,106,11000,2240,.52),('t',0,225,220,48,.85)] + riff([86,81],83,250,.32,'8',12),
    'learn': riff([74,78,81],50,119,.31),
    'break': [('n',0,162,6750,350,.53),('t',0,203,180,34,.75),('4',20,107,440,87,.35)],
    'dead': riff([65,62,57,53,52,50,38],115,236,.37,'2') + riff([50,45,38],345,435,.63,'t'),
}
for j,f in enumerate([214,246,196]):
    bank['hit'+str(j)] = [('n',0,61,8700,490,.52),('t',0,149,f,42,.86,1.55),('4',5,63,f*2,92,.24)]


def render(events):
    mix = [0.] * (32*max(e[1]+e[2] for e in events))
    for event in events:
        for i,v in voice(*event):
            mix[i] += v
    # Gentle anti-alias filtering, fixed headroom and a click-free tail.
    last = 0.
    out = []
    for i,v in enumerate(mix):
        last += .68*(v-last)
        out.append(last*min(1.,(len(mix)-1-i)/80))
    gain = 104/max(1.,max(map(abs,out)))
    data = bytes(128+round(v*gain) for v in out)
    assert data[0] == data[-1] == 128 and 0 < min(data) < 120 < 140 < max(data) < 255
    return data


def save(path, data):
    with wave.open(str(path),'wb') as wav:
        wav.setparams((1,1,RATE,0,'NONE','NONE'))
        wav.writeframes(data)


if __name__ == '__main__':
    ROOT.mkdir(parents=True, exist_ok=True)
    sounds = {k:render(v) for k,v in bank.items()}
    for k,v in sounds.items():
        save(ROOT/(k+'.wav'), v)
        print(k, len(v)//32, 'ms', round(math.sqrt(sum((x-128)**2 for x in v)/len(v)),2), 'rms')
    if len(sys.argv)>1:
        order = "menu start wave melee hit0 hit1 hit2 break dash bolt guard parry hurt heal forge learn boss dead"
        save(Path(sys.argv[1]), (b'\x80'*5400).join(sounds[k] for k in order.split()))
