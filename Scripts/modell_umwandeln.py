# Einmalig nötig. Braucht torch==2.8.0, torchaudio==2.8.0, coremltools (Python 3.12).
# Danach: xcrun coremlcompiler compile Aligner.mlpackage .
import torch,torchaudio,numpy as np,coremltools as ct,json,time,wave
S='./'  # Ordner mit hub/checkpoints/model.pt und einer 16-kHz-Stereo-Testdatei 9.wav; torch.hub.set_dir(S+'hub')
B=torchaudio.pipelines.MMS_FA; m=B.get_model(with_star=False).eval(); N=320000
print(type(m)); json.dump(B.get_dict(star=None),open(S+'dict.json','w')); print(B.get_dict(star=None))
class W(torch.nn.Module):
    def __init__(s,m): super().__init__(); s.m=m
    def forward(s,x):
        o=s.m(x); return o[0] if isinstance(o,tuple) else o
w=W(m).eval()
a=wave.open(S+'9.wav') ; x=torch.tensor(np.frombuffer(a.readframes(N),dtype=np.int16).reshape(-1,2).astype(np.float32).mean(1)/32768)[None]
with torch.inference_mode(): ref=w(x).numpy(); 
with torch.no_grad(): tr=torch.jit.trace(w,x,check_trace=False)
c=ct.convert(tr,inputs=[ct.TensorType(name='audio',shape=(1,N))],outputs=[ct.TensorType(name='emission')],compute_precision=ct.precision.FLOAT16,minimum_deployment_target=ct.target.macOS15,compute_units=ct.ComputeUnit.CPU_AND_GPU)
c.save(S+'Aligner.mlpackage')
t=time.time(); o=c.predict({'audio':x.numpy()})['emission']; print('Zeit',time.time()-t,o.shape,ref.shape,'max Abweichung (Wahrsch.)',np.abs(np.exp(o)-np.exp(ref)).max(),'gleiche Klasse',(o.argmax(-1)==ref.argmax(-1)).mean())
