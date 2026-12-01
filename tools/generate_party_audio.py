#!/usr/bin/env python3
"""Original, deterministic ZZAN audio. Requires Python, NumPy and ffmpeg.
No recorded or third-party samples, loops, melodies or network resources.
SFX: 24 kHz PCM WAV. Music: stereo 32 kHz AAC/M4A, eight bars each.
"""
import math
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
OUT.mkdir(parents=True, exist_ok=True)
SR = 24000
RNG = np.random.default_rng(28122026)
TAU = 2 * math.pi


def tline(d, sr=SR):
    return np.arange(round(d * sr)) / sr


def envelope(t, a=.005, decay=.10, release=.025):
    return np.minimum(t / a, 1) * np.exp(-t / decay) * np.minimum((t[-1] - t) / release, 1).clip(0)


def note(midi, d=.18, amp=.6, voice='bell', sr=SR):
    t = tline(d, sr)
    f = 440 * 2 ** ((midi - 69) / 12)
    p = TAU * f * t
    if voice == 'bell':
        sig = np.sin(p + .8 * np.exp(-t*11) * np.sin(2*p)) + .20 * np.sin(3.01*p) * np.exp(-t*20)
    elif voice == 'wood':
        sig = np.sin(p) + .55*np.sin(2.57*p)*np.exp(-t*30) + .18*np.sin(4.2*p)*np.exp(-t*38)
    elif voice == 'retro':
        sig = sum(np.sin(p*k)/k for k in [1,3,5,7] if k*f < sr/2) * .7
    elif voice == 'bass':
        sig = np.sin(p)+.38*np.sin(2*p)+.14*np.sin(3*p)
    elif voice == 'key':
        sig = np.sin(p+.5*np.sin(2*p)*np.exp(-t*6)) + .25*np.sin(2*p)*np.exp(-t*8)
    elif voice == 'pad':
        sig = np.sin(p)+.33*np.sin(p*1.004)+.18*np.sin(2*p)
    else:
        sig = np.sin(p)+.28*np.sin(2*p)
    env = envelope(t, .045 if voice == 'pad' else .004, d*.53, min(.045, d*.3))
    return amp * sig * env


def noise(d, amp=.5, flavor='hat', sr=SR):
    t = tline(d, sr)
    raw = RNG.uniform(-1, 1, len(t)+1)
    hi = np.diff(raw) / 2
    lo = np.convolve(raw[:-1], np.ones(12)/12, 'same')
    sig = {'hat': hi, 'soft': lo, 'clap': .75*hi+.75*lo, 'water': lo+.2*hi}[flavor]
    return amp * sig * envelope(t, .002, d*.30, min(.025,d*.23))


def sweep(f0, f1, d=.22, amp=.5, sr=SR, harmonics=.0):
    t = tline(d,sr)
    phase = TAU*(f0*t+(f1-f0)*t*t/(2*d))
    return amp*(np.sin(phase)+harmonics*np.sin(phase*2))*envelope(t,.005,d*.42,min(.04,d*.25))


def kick(d=.20, amp=.8, sr=SR):
    t=tline(d,sr)
    phase=TAU*(49*t+48*.035*(1-np.exp(-t/.035)))
    return amp*(np.sin(phase)+.18*np.sin(phase*2))*envelope(t,.003,.065,.028)


def mix(events, d=None, sr=SR):
    length = round(d*sr) if d is not None else max(round(at*sr)+len(a) for at,a in events)
    out=np.zeros(length)
    for at,a in events:
        i=round(at*sr)
        if i<len(out):
            n=min(len(a),len(out)-i)
            out[i:i+n]+=a[:n]
    return out


def phrase(notes, voice='bell', step=.08, d=.21, amp=.55):
    return mix([(i*step,note(n,d,amp,voice)) for i,n in enumerate(notes)])


def finish(a, peak=.82, sr=SR):
    a=np.tanh(a*1.08)
    maxamp=np.max(np.abs(a))
    if maxamp>1e-7:
        a=a*peak/maxamp
    fade=min(round(sr*.009),len(a)//2)
    if fade:
        a[:fade]*=np.linspace(0,1,fade).reshape((-1,)+(1,)*(a.ndim-1))
        a[-fade:]*=np.linspace(1,0,fade).reshape((-1,)+(1,)*(a.ndim-1))
    return (np.clip(a,-1,1)*32767).astype('<i2')


def wav(path,a,sr=SR,peak=.82):
    pcm=finish(a,peak,sr)
    with wave.open(str(path),'wb') as w:
        w.setnchannels(1 if pcm.ndim==1 else pcm.shape[1])
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())


def save(name,a,peak=.82):
    wav(OUT/(name+'.wav'),a,peak=peak)


# Distinct timbres and envelopes: soft UI, bright success, descending errors,
# percussion, real-game-like foley, harmonic stingers. Peak and lengths differ.
save('tap',mix([(0,note(77,.072,.5,'wood')),(0,noise(.035,.38,'clap'))]),.64)
save('tap_alt',mix([(0,note(82,.066,.55,'wood')),(.004,noise(.030,.25,'hat'))]),.62)
save('tick',mix([(0,note(93,.052,.4,'wood')),(0,noise(.025,.26,'hat'))]),.56)
save('tick_alt',mix([(0,note(88,.055,.5,'wood')),(0,noise(.032,.25,'hat'))]),.56)
save('impact',mix([(0,kick(.24,.75)),(0,noise(.14,.7,'clap')),(.018,sweep(450,150,.17,.42))]))
save('impact_alt',mix([(0,kick(.16,.7)),(0,note(42,.20,.65,'wood')),(0,noise(.075,.42,'clap'))]))
save('correct',phrase([72,76,79,84],step=.065,d=.24,amp=.54),.75)
save('correct_alt',phrase([74,78,81,86],voice='key',step=.064,d=.22,amp=.54),.75)
save('wrong',mix([(0,phrase([61,57,49],voice='retro',step=.085,d=.20)),(0,noise(.16,.20,'clap'))]),.72)
save('wrong_alt',mix([(0,phrase([65,60,54],voice='wood',step=.077,d=.24)),(.14,sweep(255,130,.20,.25))]),.72)
save('countdown',mix([(0,note(83,.12,.63,'wood')),(.085,note(71,.14,.32,'wood'))]),.68)
save('heartbeat',mix([(0,kick(.17,.8)),(.145,kick(.15,.54)),(0,sweep(140,65,.15,.42)),(.145,sweep(112,60,.10,.30))]),.70)
save('reveal',mix([(0,sweep(280,1500,.33,.42,harmonics=.3)),(.13,phrase([76,79,83,88],step=.057,d=.24))]),.78)
save('reveal_alt',mix([(0,noise(.11,.52,'soft')),(.055,phrase([67,74,79,86],voice='key',step=.073,d=.23))]),.78)
save('finish',mix([(0,kick(.22,.8)),(.07,phrase([65,61,57,53],voice='wood',step=.10,d=.26)),(.24,noise(.18,.36,'clap'))]),.78)
save('celebration',mix([(0,phrase([72,76,79,84,88],step=.075,d=.35)),(.38,note(72,.4,.4,'key')), (.38,note(79,.4,.38,'bell')), (.38,note(84,.45,.38,'bell')),(0,kick(.24,.46)),(.38,noise(.2,.40,'clap'))]),.80)
save('celebration_alt',mix([(0,phrase([67,71,74,79,83,86],voice='key',step=.069,d=.28)),(.42,note(67,.38,.4,'bass')), (.42,note(83,.39,.44,'bell')), (.42,note(86,.4,.42,'bell')), (.42,noise(.22,.45,'clap'))]),.80)
save('clap',mix([(0,noise(.14,.92,'clap')),(.014,noise(.10,.60,'clap')),(.035,note(60,.085,.3,'wood'))]),.76)
save('ratchet',mix([(0,noise(.028,.55,'hat')),(0,note(69,.045,.68,'wood'))]),.58)
save('flick',mix([(0,noise(.085,.56,'hat')),(0,sweep(900,290,.18,.67,harmonics=.22)),(.012,note(80,.075,.42,'wood'))]),.76)
save('land',mix([(0,note(59,.13,.7,'wood')),(.034,note(66,.085,.24,'wood')),(0,noise(.09,.5,'clap'))]),.74)
save('dice',mix([(i*.043 + .004*(i%2),mix([(0,noise(.044,.48,'clap')),(0,note(60+i%4*3,.071,.52,'wood'))])) for i in range(9)]),.76)
save('spin',mix([(0,sweep(210,850,.20,.42)),(.035,noise(.23,.64,'soft')),(.10,note(79,.12,.26,'wood'))]),.74)
save('card',mix([(0,noise(.19,.78,'soft')),(.018,noise(.10,.52,'hat')),(.085,note(78,.20,.45,'key'))]),.66)
save('pour',mix([(i*.031, mix([(0,noise(.13,.48,'water')),(.01,sweep(170+i*19,430+i*23,.13,.20))])) for i in range(10)]),.70)
save('splash',mix([(0,noise(.25,.82,'water')),(.025,sweep(850,180,.30,.58)),(.08,kick(.22,.55)),(.22,noise(.21,.35,'water'))]),.80)
save('bomb',mix([(0,kick(.35,.9)),(0,noise(.38,.92,'clap')),(.02,sweep(690,90,.46,.68,harmonics=.5)),(.15,sweep(200,75,.38,.35))]),.84)
save('shake',mix([(0,noise(.10,.65,'clap')),(0,note(63,.07,.5,'wood')),(.041,note(69,.09,.42,'wood'))]),.69)
save('hit',mix([(0,note(91,.13,.68,'bell')),(.036,note(79,.11,.4,'wood')),(0,noise(.055,.32,'hat'))]),.71)
save('ready',phrase([72,84],voice='retro',step=.042,d=.10,amp=.62),.77)
for i,n in enumerate([60,62,64,65,67,69,71,72,74]):
    save('note'+str(i),note(n,.21,.74,'key'),.68)


def music(name,bpm,root,progression,voice,style):
    sr=32000
    beat=60/bpm
    bar=4*beat
    total=8*bar
    n=round(total*sr)
    stereo=np.zeros((n,2))
    # Wrap tails seamlessly (no arbitrary silence between loops).
    def add(at,sig,pan=0):
        start=round(at*sr)
        indices=(np.arange(len(sig))+start)%n
        left=math.sqrt((1-pan)/2)
        right=math.sqrt((1+pan)/2)
        np.add.at(stereo[:,0],indices,sig*left)
        np.add.at(stereo[:,1],indices,sig*right)
    mode=style
    patterns={
      'retro': [(0,0),(0.5,2),(1,1),(1.5,2),(2.5,3),(3,2),(3.5,1)],
      'arcade':[(0,0),(0.25,1),(0.75,2),(1.25,1),(2,3),(2.5,2),(3.25,0)],
      'groove':[(0.5,0),(1.25,2),(1.75,1),(2.5,3),(3.25,2)],
      'mystery':[(0,0),(1.5,2),(2.75,1),(3.5,3)],
      'chill':[(0.25,0),(1.25,2),(2.25,1),(3.25,3)],
    }
    for b in range(8):
        off,minor=progression[b%4]
        chord=[root+off,root+off+(3 if minor else 4),root+off+7,root+off+(10 if minor else 11)]
        at=b*bar
        # Bass line, alternating roots and fifths with syncopation.
        bassbeats=[0,1.5,2,3.5] if mode in ('groove','arcade') else [0,2]
        for j,t in enumerate(bassbeats):
            add(at+t*beat,note(chord[0]-24+(7 if j==2 else 0),beat*.85,.22,'bass',sr))
        chordbeats=[.5,1.5,2.5,3.5] if mode=='groove' else [0,2] if mode!='retro' else [.5,2.5]
        for j,t in enumerate(chordbeats):
            for k,m in enumerate(chord[:3]):
                add(at+t*beat,note(m-12,beat*(1.55 if mode in ('chill','mystery') else .55),.095,'pad' if mode in ('chill','mystery') else 'key',sr),pan=[-.45,0,.45][k])
        for j,(position,idx) in enumerate(patterns[mode]):
            if b in (3,7) and j==len(patterns[mode])-1: idx=0
            m=chord[idx]+(12 if mode!='mystery' and (j+b)%4==2 else 0)
            sig=note(m,beat*(.62 if mode in ('arcade','retro') else .95),.17 if mode!='mystery' else .13,voice,sr)
            add(at+position*beat,sig,(-.20 if j%2 else .22))
            add(at+(position+.75)*beat,sig*.18,.39 if j%2 else -.35)
        kicks=[0,1,2,3] if mode=='arcade' else [0,2.5] if mode=='groove' else [0,2]
        for j in kicks: add(at+j*beat,kick(.18,.33 if mode!='chill' else .21,sr))
        for j in [1,3]:
            add(at+j*beat,noise(.15,.24 if mode!='mystery' else .10,'clap',sr),.08)
            add(at+j*beat,note(38,.07,.08,'wood',sr))
        for j in range(8):
            add(at+j*.5*beat,noise(.052,.09 if j%2 else .065,'hat',sr),-.35 if j%2 else .35)
        if b in (3,7):
            for j in range(3): add(at+(3.25+j*.25)*beat,noise(.062,.12,'hat',sr),.15)
    # Mild soft limiting and peak headroom; fade 9ms at loop boundary.
    with tempfile.TemporaryDirectory() as td:
        p=Path(td)/'loop.wav'
        wav(p,stereo,sr,peak=.80)
        subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-i',str(p),'-c:a','aac','-b:a','64k','-movflags','+faststart',str(OUT/(name+'.m4a'))],check=True)


music('party_retro',118,72,[(0,False),(5,False),(7,False),(0,False)],'retro','retro')
music('party_arcade',138,74,[(0,False),(9,True),(5,False),(7,False)],'bell','arcade')
music('party_groove',112,69,[(0,True),(5,True),(7,True),(3,False)],'wood','groove')
music('party_mystery',104,67,[(0,True),(-2,False),(-5,True),(-1,False)],'key','mystery')
music('party_chill',98,72,[(0,False),(9,True),(5,False),(7,False)],'key','chill')
print('Generated',len(list(OUT.glob('*.wav')))-1,'SFX and',len(list(OUT.glob('*.m4a'))),'music loops')
