import struct,os,re
P=os.path.expanduser('~/.local/share/Steam/steamapps/common/QueensDomain/QueensDomain/Content/Paks/QueensDomain-WindowsNoEditor.pak')
f=open(P,'rb');f.seek(-221,2);d=f.read();_,_,off,size=struct.unpack('<IIQQ',d[17:41])
METH=[m.rstrip(b'\0').decode() for m in (d[61+32*k:93+32*k] for k in range(5))]
f.seek(off);i=f.read(size);n=struct.unpack('<i',i[:4])[0];o=4+n+4+8
h,=struct.unpack('<I',i[o:o+4]);o+=4+(36 if h else 0)
h,=struct.unpack('<I',i[o:o+4]);o+=4
fo,fs=struct.unpack('<QQ',i[o:o+16]);o+=16+20
el,=struct.unpack('<i',i[o:o+4]);o+=4;ENC=i[o:o+el]
f.seek(fo);x=f.read(fs);q=0
def u():
    global q;v,=struct.unpack('<i',x[q:q+4]);q+=4;return v
def st():
    global q;l=u()
    if l>=0:s=x[q:q+l-1].decode('latin1');q+=l
    else:s=x[q:q-2*l-2].decode('utf-16le');q+=-2*l
    return s
FILES={}
for _ in range(u()):
    dn=st()
    for _ in range(u()):
        fn=st();FILES[dn+fn]=u()
def read(name):
    e=FILES[name];b=ENC;v,=struct.unpack('<I',b[e:e+4]);e+=4
    def num(bit):
        nonlocal e
        if v>>bit&1:r,=struct.unpack('<I',b[e:e+4]);e+=4
        else:r,=struct.unpack('<Q',b[e:e+8]);e+=8
        return r
    meth=v>>23&0x3f
    if v&0x3f==0x3f:e+=4
    of=num(31);un=num(30)
    if meth:return None,METH[meth-1]
    f.seek(of+53);return f.read(un),''
