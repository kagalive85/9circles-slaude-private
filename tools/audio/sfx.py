"""Layer CC0 recordings with synthesis into the game's sound set. usage: sfx.py [i n]"""
import os, sys, glob, subprocess, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, resample
O="/opt/assets/oga"; H=os.path.dirname(os.path.abspath(__file__)); D=os.path.join(H,"../../game/audio/sfx"); os.makedirs(D,exist_ok=True); SR=44100
IX={}
for f in sorted(glob.glob(O+"/d_*/**/*.*",recursive=True)):
    if f.endswith((".ogg",".wav")): k=os.path.basename(f).rsplit(".",1)[0]; p="b_" if "80-CC0" in f else "w_" if "slime-sfx" in f else "m_" if "wood-metal" in f else "l_" if "loops" in f else "s_" if "100-CC0-SFX" in f else "g_" if "bang" in f else ""; IX[p+k.replace("sfx100v2_","v_").replace("bfh1_","h_")]=f
rng=np.random.default_rng(666)
def L(n,semi=0,gain=1.,start=0,dur=None,rev=False):
    x,sr=sf.read(IX[n]); x=x.mean(1) if x.ndim>1 else x; q=sr/SR*2**(semi/12); m=int(len(x)/q); x=np.interp(np.arange(m)*q,np.arange(len(x)),x); x=x[int(start*SR):]
    if dur: x=x[:int(dur*SR)].copy(); f=min(len(x),int(.03*SR)); x[-f:]*=np.linspace(1,0,f)
    if rev: x=x[::-1]
    return x/(np.abs(x).max()+1e-9)*gain
def N(t): return rng.standard_normal(int(SR*t))
def T(t): return np.arange(int(SR*t))/SR
def flt(x,lo=None,hi=None,o=2):
    if lo and hi: return sosfilt(butter(o,[lo,hi],"bandpass",fs=SR,output="sos"),x)
    return sosfilt(butter(o,lo or hi,"high" if lo else "low",fs=SR,output="sos"),x)
def env(t,d,a=.002): x=T(t); return np.minimum(x/a,1)*np.exp(-x/d)
def mix(*a):
    o=np.zeros(max(len(x[0])+int(x[1]*SR) if isinstance(x,tuple) else len(x) for x in a))
    for x in a:
        y,d=x if isinstance(x,tuple) else (x,0); d=int(d*SR); o[d:d+len(y)]+=y
    return o
def rv(x,t=1.5,m=.25,hi=3500):
    n=int(SR*t); ir=N(t)*np.exp(-6.9*np.arange(n)/n); ir=flt(ir,hi=hi); ir/=np.sqrt((ir**2).sum()); w=fftconvolve(x,ir); w[:len(x)]+=x*(1/m-1)*.6; return w*m
def sat(x,g=2): return np.tanh(x*g)
def boom(f0,f1,t,d): x=T(t); return np.sin(2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-x*28))/SR)*np.exp(-x/d)
def gun(src,semi,body,crack,tail,g=2.2):
    x=mix(L(src,semi,1.0,dur=1.2),boom(170,46,.5,body)*1.0,flt(N(.09),lo=1800)*env(.09,.018)*crack); return rv(sat(x,g),tail,.3,2600)
def loop(x,f=1.5):
    n=int(f*SR); a=x[:n].copy(); b=x[-n:]; k=np.linspace(0,1,n); y=x[:-n].copy(); y[:n]=a*np.sqrt(k)+b*np.sqrt(1-k); return y
def throat(n,semi,g=1.,vib=0,rev=.25,t=1.2):
    x=L(n,semi); y=L(n,semi-5,.6); x=mix(x,(y,.012)); 
    if vib: x=x*(1+.5*np.sin(2*np.pi*vib*np.arange(len(x))/SR))
    return rv(sat(x,1.6*g),t,rev)
def cluster(t,notes,atk=.0,bright=2600):
    x=T(t); y=np.zeros(len(x))
    for f in notes:
        for d in (-.7,0,.6): p=2*np.pi*(f*2**(d/100/12*8))*x+rng.uniform(0,6)+.6*np.sin(2*np.pi*5.4*x+rng.uniform(0,6)); y+=sum(np.sin(p*k)/k**1.2 for k in (1,2,3,4,5))
    return flt(y,hi=bright)
R={}
def r(f): R[f.__name__]=f; return f
def reg(n,f): R[n]=f
for i,s in enumerate((0,.4,-.5)):
    reg(f"shot_pistol_{i}",lambda s=s:gun("cz",s,.07,.8,.9)); reg(f"shot_rifle_{i}",lambda s=s:gun("mosin",s-1,.13,1.0,2.2,3)); reg(f"shot_shotgun_{i}",lambda s=s:gun("shotty",s-2,.16,1.0,1.9,3.2)); reg(f"shot_smg_{i}",lambda s=s:gun("sks",s+2,.05,.7,.7)); reg(f"shot_widow_{i}",lambda s=s:gun("mosin",s-4,.18,.9,2.0,3.4)); reg(f"shot_censer_{i}",lambda s=s:rv(sat(mix(L("g_cannon_02",s,1,dur=1.2),boom(120,40,.6,.2),flt(N(.5),lo=900)*env(.5,.15)*.35),2),1.4,.3))
    def lan(s=s):
        x=T(.55); a=np.sign(np.sin(2*np.pi*(95+s*8)*x))*np.exp(-x*7); c=flt(N(.55),2500,9000)*(rng.random(len(x))>.985).astype(float).cumsum()%2; c=flt(N(.55),lo=2500)*(np.sin(2*np.pi*(95+s*8)*x)>.4)*np.exp(-x*8); return rv(sat(mix(a*.5,c*.8,boom(400,70,.4,.08)),2),1.0,.25,7000)
    reg(f"shot_lancet_{i}",lan)
for i in range(4):
    reg(f"flesh_{i}",lambda i=i:sat(mix(L(f"w_slime_0{i+1}",-3,.8,dur=.5),L(f"h_hit_0{i+1}",-4,.9,dur=.4),boom(130,50,.2,.05)*.7),1.8)); reg(f"gib_{i}",lambda i=i:rv(sat(mix(L(f"w_slime_1{i}",-6,1),L(f"m_wood_cracking_0{1+i%4}",3,.7,dur=.5) if f"m_wood_cracking_0{1+i%4}" in IX else L("m_wood_breaking_01",3,.7),(L(f"w_splash_0{i+2}",-5,.5),.08),boom(110,38,.35,.1)),2),.8,.2))
    reg(f"stone_{i}",lambda i=i:mix(L(f"h_rock_hit_01",i*1.2-1,.8,dur=.35),flt(N(.12),lo=2500)*env(.12,.02)*.4,(L("h_rock_falling_01",i,.25,dur=.8),.05))); reg(f"step_{i}",lambda i=i:flt(mix(L(f"v_footstep_wood_0{1+i%4}" if f"v_footstep_wood_0{1+i%4}" in IX else "v_footstep_01",-4+i*.4,.8,dur=.4),boom(95,50,.12,.03)*.4),hi=2600))
    def snow(i=i): x=T(.34); g=(rng.random(len(x))>.93)*rng.random(len(x)); return flt(np.convolve(g,np.exp(-np.arange(90)/18.),"same")*N(.34),700,5200)*np.sin(np.pi*np.minimum(x/.34,1))**.7*np.where(x<.13,1,.6)
    reg(f"snow_{i}",snow)
reg("metal_0",lambda:L("h_metal_hit_01",2,.8,dur=.7)); reg("metal_1",lambda:L("h_metal_hit_02",0,.8,dur=.7)); reg("wood_0",lambda:L("h_wood_hit_01",-1,.9)); reg("wood_1",lambda:L("h_wood_hit_02",-2,.9))
reg("break_wood",lambda:rv(mix(L("h_wood_breaking_01",-2,1),(L("h_wood_falling_01",-1,.6),.1)),.9,.2)); reg("break_glass",lambda:L("h_glass_breaking_01",-1,1)); reg("dry",lambda:L("s_switch_01",2,.8)); reg("cock",lambda:L("shotguncock_0",-1,1)); reg("mag_out",lambda:L("gunreload1",-1,1,0,.45)); reg("mag_in",lambda:L("assaultriflereload1_0",-1,1,0,.7)); reg("bolt",lambda:L("assaultriflereload1_0",-3,1,.5,.8)); reg("shell_in",lambda:mix(L("m_metal_hit_02",7,.5,dur=.2),L("s_switch_02",-3,.8))); reg("break_open",lambda:mix(L("m_metal_open_01",-1,1,dur=.7)))
reg("dash",lambda:flt(N(.42),250,1600)*np.sin(np.pi*T(.42)/.42)**2*np.linspace(1.3,.5,int(.42*SR))); reg("land",lambda:mix(L("v_footstep_01",-7,.8,dur=.4),boom(90,42,.25,.06))); reg("melee_swing",lambda:flt(N(.3),500,3200)*np.sin(np.pi*T(.3)/.3)**3)
V=dict(unadmitted=dict(idle=("b_human_02","b_breath_02"),attack=("b_human_05","b_scream_01"),hurt=("b_hurt_03",),death=("b_die_02",),s=-4,v=0),orderly=dict(idle=("b_troll_01","b_grunt_03"),attack=("b_attack_03","b_troll_03"),hurt=("b_grunt_05",),death=("b_die_04",),s=-6,v=0),
 usher=dict(idle=("b_weird_03","b_misc_05"),attack=("b_alien_05","b_weird_07"),hurt=("b_hurt_05",),death=("b_die_03",),s=-3,v=17),novice=dict(idle=("b_human_06","b_ooh"),attack=("b_scream_02","b_weird_08"),hurt=("b_hurt_04",),death=("b_scream_02",),s=2,v=7),
 bedridden=dict(idle=("b_bug_08","b_burble_01"),attack=("b_monster_10","b_bug_11"),hurt=("b_hurt_01",),death=("b_die_01",),s=-3,v=23),dropsical=dict(idle=("b_burp_01","b_burble_02"),attack=("b_monster_14","b_burp_02"),hurt=("b_slime_05",),death=("b_monster_16",),s=-7,v=9),
 truant=dict(idle=("b_monster_04","b_misc_12"),attack=("b_barking_01","b_barking_02"),hurt=("b_grunt_06",),death=("b_howl",),s=-6,v=0),visitor=dict(idle=("b_breath","b_monster_19"),attack=("b_roar_04","b_monster_17"),hurt=("b_roar_02",),death=("b_roar_06",),s=-7,v=13),
 registrar=dict(idle=("b_monster_08","b_monster_20"),attack=("b_roar_05","b_monster_11"),hurt=("b_roar_03",),death=("b_roar_01",),s=-10,v=27),pfennig=dict(idle=("b_barking_02",),attack=("b_barking_01",),hurt=("b_hurt_02",),death=("b_howl",),s=-2,v=0))
for k,v in V.items():
    for a in ("idle","attack","hurt","death"):
        for i,n in enumerate(v[a]): reg(f"{k}_{a}_{i}",lambda n=n,v=v:throat(n,v["s"],vib=v["v"]))
reg("visitor_scream",lambda:rv(sat(mix(L("b_roar_04",-9),L("b_scream_01",-5,.7),(L("b_scream_02",-12,.8),.1)),2.5),3,.35)); reg("registrar_scream",lambda:rv(sat(mix(L("b_roar_05",-13),L("b_monster_17",-8,.8),(cluster(2,(55,58.3,61.7),bright=900)*.05*np.exp(-T(2)*1.2),0)),2.5),3.5,.4))
def sting(t,ns,s):
    x=cluster(t,ns,bright=5200); x*=np.r_[np.linspace(0,1,int(.015*SR)),np.exp(-np.linspace(0,1,len(x)-int(.015*SR))*4.5)]; return rv(mix(x/np.abs(x).max(),boom(90,30,1.2,.4),L(s,-7,.6)),2.6,.35,6000)
reg("sting_0",lambda:sting(2.2,(554,587,622,1244,1318),"g_cannon_03")); reg("sting_1",lambda:sting(2.0,(739,783,831,1661,1760),"m_metal_slam_01")); reg("sting_2",lambda:rv(np.r_[(cluster(2.4,(207,220,233,440,466),bright=3500)*np.linspace(0,1,int(2.4*SR))**3)*.12,boom(80,28,1,.4)],2.4,.3))
reg("heart",lambda:mix(boom(72,40,.4,.09),(boom(66,36,.4,.10)*.75,.24))); reg("tinnitus",lambda:np.sin(2*np.pi*5230*T(4))*np.exp(-T(4)*1.1)*.4+np.sin(2*np.pi*6840*T(4))*np.exp(-T(4)*1.6)*.2)
reg("door_open",lambda:rv(mix(L("m_door_open_01" if "m_door_open_01" in IX else "s_door_open",-5,1),(L("m_wood_squeak_01",-9,.6),.15)),2,.3)); reg("door_shut",lambda:rv(mix(L("m_metal_slam_01",-6,1),L("h_hit_05",-7,.8),boom(70,34,.7,.2)),2.6,.35)); reg("lock",lambda:rv(L("s_key_open_01",-3,1),1.2,.2)); reg("paper",lambda:L("s_paper_02",0,.8)); reg("paper_1",lambda:L("s_paper_04",-1,.8)); reg("stamp",lambda:mix(L("h_wood_hit_01",-5,1),boom(120,55,.2,.05),L("s_slam_03",-3,.5,dur=.3))); reg("bell",lambda:rv(L("s_bell_01",-2,1),2.5,.3)); reg("bell_desk",lambda:rv(L("s_bell_02",2,1),1.8,.25)); reg("gong",lambda:rv(L("s_gong_01",-6,1),4,.4)); reg("tick",lambda:L("s_switch_02",4,.5,dur=.1)); reg("pickup",lambda:mix(L("m_keys_01",2,.6,dur=.35),L("s_glass_02",3,.3,dur=.4))); reg("scruple",lambda:rv(L("s_glass_02",7,.6,dur=.6),1.2,.25,8000)); reg("heal",lambda:rv(mix(L("w_bubble_01",-2,.7),L("b_breath",-1,.7)),1,.2)); reg("build",lambda:rv(mix(*[(L(f"m_hammer_0{1+i%2}",-1+i*.3,.8,dur=.4),i*.27) for i in range(4)],(L("s_bell_01",3,.5),1.15)),1.4,.2)); reg("lamp",lambda:mix(L("s_switch_01",-4,.7),(flt(N(.4),lo=1500)*env(.4,.1)*.3,.02)))
reg("explode",lambda:rv(sat(mix(L("s_explosion",-4,1),L("g_cannon_04",-3,.9),boom(90,26,1.4,.35)),2.5),2.8,.35,2400)); reg("ignite",lambda:flt(N(1.1),200,2600)*np.sin(np.pi*T(1.1)/1.1)**.6*np.exp(-T(1.1)*2.2)); reg("zap",lambda:flt(N(.35),lo=2500)*(np.sin(2*np.pi*88*T(.35))>.3)*np.exp(-T(.35)*8)); reg("spit",lambda:mix(L("b_spit_01",-3,1),flt(N(.3),600,2500)*env(.3,.07)*.4)); reg("cast",lambda:rv(mix(L("b_weird_08",-6,.6,rev=True),cluster(1.1,(311,329,349),bright=2400)*.08*np.linspace(0,1,int(1.1*SR))**2),1.6,.35)); reg("orb_hit",lambda:rv(mix(boom(220,60,.4,.1),flt(N(.3),lo=1200)*env(.3,.06)*.5),1.2,.3)); reg("slam",lambda:rv(sat(mix(L("h_rock_breaking_01",-4,1),L("b_stomp_01",-5,1),boom(80,28,.9,.25)),2.2),1.8,.3)); reg("parrying",lambda:rv(L("h_metal_hit_04",3,1,dur=1),1,.25,7000)); reg("whoosh",lambda:flt(N(.8),120,900)*np.sin(np.pi*T(.8)/.8)**2)
def wind(t,lo,hi,g=1):
    x=N(t); k=np.interp(np.arange(len(x)),np.linspace(0,len(x),28),rng.uniform(.15,1,28)); a=flt(x,lo,hi); b=flt(x,hi*.9,hi*1.25,2)*3; return a*k+b*np.roll(k,SR*3)**3*.5
def drone(t,fs):
    x=T(t); y=np.zeros(len(x))
    for f in fs: y+=np.sin(2*np.pi*f*x+1.5*np.sin(2*np.pi*.07*x+f))*(1+.5*np.sin(2*np.pi*rng.uniform(.03,.11)*x+rng.uniform(0,6)))
    return y
reg("amb_ward",lambda:loop(drone(34,(41.2,43.6,61.7,87.3))*.12+wind(34,60,240)*.35+flt(np.tile(L("l_ambient_01",-7),4)[:34*SR],hi=700)*.3,3)); reg("amb_snow",lambda:loop(wind(34,160,620)*1.2+wind(34,60,160)*.5,3)); reg("amb_hq",lambda:loop(wind(34,80,300)*.28+drone(34,(55,82.4))*.03+flt((rng.random(34*SR)>.9997)*N(34)*9,900,5000)*1.2+flt(N(34),hi=170)*.4,3)); reg("amb_tick",lambda:loop(np.concatenate([np.r_[L("s_switch_02",5+(-2 if i%2 else 0),.5,dur=.08),np.zeros(SR-int(.08*SR))][:SR] for i in range(9)]),.02)); reg("fire",lambda:loop(flt(N(12),hi=420)*.5+flt((rng.random(12*SR)>.9994)*N(12)*8,lo=900),1)); reg("buzz",lambda:loop(flt(np.sign(np.sin(2*np.pi*50*T(6)))*.5+np.sin(2*np.pi*100*T(6)),lo=80)*(.8+.2*np.sin(2*np.pi*.5*T(6))),.5)); reg("lift",lambda:loop(rv(np.resize(L("l_machine_03",-6),14*SR)+flt(N(14),hi=130)*.6,1,.2)[:14*SR],1.5)); reg("water",lambda:loop(np.tile(L("w_loop_water_01",-3),6)[:12*SR],1))
reg("breath_low",lambda:rv(np.r_[L("b_breath",-3,.7),np.zeros(SR//2)],.6,.12)); reg("creak_0",lambda:rv(L("m_wood_squeak_01",-10,1),2.5,.4)); reg("creak_1",lambda:rv(L("m_wood_squeak_02",-12,1),2.5,.4)); reg("knock",lambda:rv(mix(*[(L("h_wood_hit_02",-4,.9,dur=.3),d) for d in (0,.34,.68)]),2,.35)); reg("cough_far",lambda:flt(rv(L("b_cough_02",-3),3,.7,1300),hi=1500)); reg("sob_far",lambda:flt(rv(L("b_human_06",-2),3.5,.75,1500),hi=1800)); reg("hum_far",lambda:rv(flt(sum(np.sin(2*np.pi*np.repeat([196,196,220,233,220,196,175,196],int(.55*SR))*np.arange(8*int(.55*SR))/SR*k)/k**1.6 for k in (1,2,3)),200,1100)*(1+.12*np.sin(2*np.pi*5*np.arange(8*int(.55*SR))/SR)),3,.6,1400))
if __name__=="__main__":
    i,n=(int(a) for a in (sys.argv[1:3] or (0,1)))
    for k in sorted(R)[i::n]:
        try: y=np.nan_to_num(R[k]())
        except Exception as e: print("FAIL",k,repr(e)); continue
        y=y/(np.abs(y).max()+1e-9)*.9; w=f"/tmp/_{k}.wav"; sf.write(w,y,SR); subprocess.run(["ffmpeg","-v","error","-y","-i",w,"-c:a","libvorbis","-q:a","5",f"{D}/{k}.ogg"],check=True); os.remove(w)
