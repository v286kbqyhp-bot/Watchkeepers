"""Original syllables following Regamey's published quick / emphasis / ending method.
No tutorial or Celeste audio is sampled. Character pitch identities stay unchanged.
"""
import json, math, wave
from array import array
from pathlib import Path
ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / 'game/title/art/prologue/syllables'
OUT.mkdir(parents=True, exist_ok=True)
SR = 24000
VOICES = [('baron',510,.29),('king',260,.32),('hiel',365,.28),('erin',680,.23),('elf',820,.21),('druid',960,.20)]
VOWELS = [(780,1250,2600),(450,1850,2700),(320,2200,3000),(500,950,2500),(360,800,2300)]

def render(pitch, peak, duration, index, kind):
    count = round(SR * duration); phase = 0; values = []
    a, b = VOWELS[index % 5], VOWELS[(index * 3 + 2) % 5]
    for n in range(count):
        t = n / count
        bend = (math.sin(t * math.pi) * .8 + (t - .5) * (1.5 if index % 2 else -1.1))
        if kind == 'ending': bend -= 2.4 * t
        hz = pitch * 2 ** ((bend + [0, .5, -.8, .3, -.4, .7, -.2, .2][index % 8]) / 12)
        phase += math.tau * hz / SR
        formants = [x + (y-x)*(.5-.5*math.cos(math.pi*t)) for x,y in zip(a,b)]
        value = .45 * math.sin(phase)
        for h in range(2, 13):
            frequency = hz * h
            weight = sum(g * math.exp(-.5*((frequency-f)/width)**2) for f,width,g in zip(formants,[230,330,430],[.75,.43,.17]))
            value += (weight / math.sqrt(h) + .025/h) * math.sin(phase*h)
        attack = min(1., n / (SR*.009)); release = min(1., (count-1-n)/(SR*.022))
        envelope = math.sin(attack*math.pi/2)**2 * math.sin(release*math.pi/2)**2
        values.append(value*envelope*(1-.22*t))
    gain = peak*32767/max(map(abs,values))
    return array('h',(round(v*gain) for v in values))

def save(path, samples):
    with wave.open(str(path),'wb') as w:
        w.setparams((1,2,SR,0,'NONE','not compressed'));w.writeframes(samples.tobytes())

banks=[]
for voice,pitch,peak in VOICES:
    bank={'speaker':voice,'quick':[],'emphasis':[],'ending':[]}
    for kind,durations in [('quick',[.074,.093,.082,.105,.088,.096,.078,.102]),('emphasis',[.139,.154,.128]),('ending',[.153,.175,.162])]:
        for i,d in enumerate(durations):
            name=f'{voice}-{kind}-{i:02}.wav';save(OUT/name,render(pitch,peak,d,i,kind))
            bank[kind].append('res://title/art/prologue/syllables/'+name)
    banks.append(bank)
(OUT/'banks.json').write_text(json.dumps(banks,indent=2))
# A short connected phrase audition, in the same order as the approved girls.
for voice,pitch,peak in VOICES[3:]:
    preview=array('h',[0])*int(.15*SR)
    for phrase in [[0,2,4,1,5],[3,6,0,4],[1,5,2,7,3]]:
        for j,i in enumerate(phrase):
            ending=j==len(phrase)-1;kind='ending' if ending else ('emphasis' if j==2 else 'quick')
            d=.162 if ending else (.139 if kind=='emphasis' else [.074,.093,.082,.105,.088,.096,.078,.102][i])
            preview.extend(render(pitch,peak,d,i,kind));preview.extend(array('h',[0])*int((.025 if j%2 else .016)*SR))
        preview.extend(array('h',[0])*int(.21*SR))
    save(Path(__file__).parent/(voice+'-phrased-preview.wav'),preview)
print('Generated 84 original variable-length syllables and three phrase auditions.')
