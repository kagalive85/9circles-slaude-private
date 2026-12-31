"""Speak game/data/voice.txt with Kokoro-82M (Apache-2.0) and dress each line for its place in the world."""
import os, sys, json, subprocess, tempfile, numpy as np, soundfile as sf, onnxruntime as ort
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
from kokoro_onnx.tokenizer import Tokenizer
H = os.path.dirname(os.path.abspath(__file__)); G = os.path.join(H, "../../game"); V = "/opt/assets/voice"; SR = 24000
CAST = dict(ottoline=("bf_emma:.7+bf_isabella:.3", .9, "en-gb"), quenstedt=("bm_george:.75+bm_lewis:.25", .82, "en-gb"), perpetua=("af_kore:.6+bf_alice:.4", .84, "en-gb"), knell=("bm_lewis:.7+am_onyx:.3", .86, "en-gb"),
  mina=("bf_lily", .97, "en-gb"), tau=("bm_daniel", .92, "en-gb"), leocadia=("bf_isabella", .95, "en-gb"), registrar=("bm_fable:.5+am_onyx:.5", .74, "en-gb"), whisper=("af_nicole", .8, "en-gb"), patient=("am_onyx:.6+bm_george:.4", .7, "en-gb"))
so = ort.SessionOptions(); so.intra_op_num_threads = 1; S = ort.InferenceSession(f"{V}/model.onnx", so, providers=["CPUExecutionProvider"]); T = Tokenizer(); rng = np.random.default_rng(9)
def voice(spec):
    o = 0
    for p in spec.split("+"): n, _, w = p.partition(":"); o = o + np.fromfile(f"{V}/{n}.bin", np.float32).reshape(-1, 1, 256) * float(w or 1)
    return o
def say(t, who):
    vs, sp, lang = CAST[who]; ids = T.tokenize(T.phonemize(t, lang)); st = voice(vs)[min(len(ids), 509)]
    n = {i.name for i in S.get_inputs()}; k = "input_ids" if "input_ids" in n else "tokens"
    return S.run(None, {k: np.array([[0, *ids, 0]], np.int64), "style": st.astype(np.float32), "speed": np.array([sp], np.float32)})[0].ravel()
def bp(x, lo, hi, o=3): return sosfilt(butter(o, [lo, hi], "bandpass", fs=SR, output="sos"), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), x)
def verb(x, t, mix, damp=4000, pre=.02):
    n = int(SR*t); ir = rng.standard_normal(n)*np.exp(-6.9*np.arange(n)/n); ir = lp(ir, damp); ir /= np.sqrt((ir**2).sum()); w = fftconvolve(np.r_[np.zeros(int(pre*SR)), x], ir)
    y = np.zeros(len(w)); y[:len(x)] = x*(1-mix*.4); return y + w*mix
def pitch(x, semis, stretch=1.0):
    a, b = tempfile.mktemp(".wav"), tempfile.mktemp(".wav"); sf.write(a, x, SR); subprocess.run(["sox", a, b, "pitch", str(int(semis*100)), "tempo", "-s", str(stretch)], check=True, stderr=subprocess.DEVNULL); y, _ = sf.read(b); os.remove(a); os.remove(b); return y
def mixl(*xs):
    o = np.zeros(max(map(len, xs)))
    for x in xs: o[:len(x)] += x
    return o
def fx(x, k):
    x = hp(x, 70); x = x/(np.abs(x).max()+1e-6); P = lambda t: np.r_[x, np.zeros(int(SR*t))]
    if k == "close": return verb(np.tanh(P(.5)*1.5), .5, .10, 3500)
    if k == "room": return verb(P(1), 1.1, .22, 3000)
    if k == "tannoy":
        y = P(1.6); y = np.tanh(bp(y, 380, 3000)*3.2); y += .012*rng.standard_normal(len(y))*(1+np.sin(np.arange(len(y))*2*np.pi*50/SR)); y = bp(y, 300, 3400); e = np.zeros(len(y)); d = int(.19*SR); e[d:] = y[:-d]*.42; e[2*d:] += y[:-2*d]*.2; return verb(y+e, 2.4, .32, 2400)
    if k == "lamp":
        y = P(1); t = np.arange(len(y))/SR; y = bp(y, 220, 5200); y = y*(1+.16*np.sin(2*np.pi*11*t)*np.sin(2*np.pi*.7*t)); g = pitch(y, 12)*.10; return verb(mixl(y, hp(g, 1500)), 1.6, .32, 5200)
    if k == "demon":
        a = pitch(x, -7); b = pitch(x, -12.4); c = pitch(x, -2); y = mixl(a, b*.85, np.r_[np.zeros(420), c*.35]); t = np.arange(len(y))/SR; y = y*(1+.35*np.sin(2*np.pi*31*t)); y = np.tanh(y*1.8); r = verb(y[::-1], 1.0, .5, 2500)[::-1]; r = r/np.abs(r).max(); return verb(np.r_[r, np.zeros(SR*2)], 3.2, .4, 2600)
    if k == "whisper":
        y = hp(P(1.2), 500); return verb(mixl(y, np.r_[np.zeros(1700), y*.5]), 1.8, .4, 7000)
    if k == "abyss":
        a = pitch(x, -9); b = pitch(x, -16); y = mixl(a*.9, b, hp(x, 1200)*.12); y = np.r_[y, np.zeros(SR*3)]; return verb(np.tanh(y*1.6), 4.5, .5, 1800, .05)
L = [l.rstrip("\n").split("|") for l in open(f"{G}/data/voice.txt") if l.strip() and l[0] != "#"]
i, n = (int(a) for a in (sys.argv[1:3] or (0, 1))); os.makedirs(f"{G}/audio/voice", exist_ok=True)
for id_, who, k, text in L[i::n]:
    out = f"{G}/audio/voice/{id_}.ogg"; st = out + ".txt"; sig = f"{who}|{k}|{text}"
    y = fx(say(text, who), k); y = y/np.abs(y).max()*.89; rms = np.sqrt((y**2).mean()); y = np.tanh(y*min(2.2, .13/rms))*.92
    w = tempfile.mktemp(".wav"); sf.write(w, y, SR); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", out], check=True); os.remove(w)
