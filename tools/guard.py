#!/usr/bin/env python3
"""Offline ELF ABI gate; cannot attest live engine memory."""
import hashlib, json, pathlib, struct, subprocess, sys
SHA = "331616fcafacfd9b363b417cf29bc51cc439dd517e925643ce805e3c6eb902cd"
BUILD = "968b063cda0e89d5320b0077af356b4cc235a740"
# i386 virtual address, expected initial vtable contents; reloc at load time.
SLOTS = {0xa869d8+2*4: 0x662320, 0xa869d8+30*4: 0x6610d0}
SYMBOLS = {"g_GameMovement":0xb97dc0, "g_pGameMovement":0xaf5bc4,
           "vtable for CCSGameMovement":0xa869d0,
           "CCSGameMovement::CheckJumpButton()":0x6610d0,
           "CCSGameMovement::ProcessMovement(CBasePlayer*, CMoveData*)":0x662320}
def require(ok, detail):
    if not ok: raise ValueError(detail)
def inspect_elf(data):
    require(len(data)>=52 and data[:7]==b'\x7fELF\x01\x01\x01', "not ELF32 LE")
    e=struct.unpack_from("<16sHHIIIIIHHHHHH",data)
    require(e[1:4]==(3,3,1), "not i386 ET_DYN")
    phoff, entsize, count=e[5],e[9],e[10]
    require(entsize==32 and 0<count<=128 and phoff+32*count<=len(data), "invalid PHDR")
    loads=[]; ids=[]
    for i in range(count):
        typ,off,va,pa,fs,ms,flags,align=struct.unpack_from("<8I",data,phoff+32*i)
        require(off+fs<=len(data), "segment exceeds file")
        if typ==1:
            require(fs<=ms and va+ms<=2**32, "bad LOAD")
            loads.append((va,off,fs,ms,flags))
        if typ==4:
            pos=off
            while pos+12<=off+fs:
                namesz,descsz,kind=struct.unpack_from("<III",data,pos); pos+=12
                endname=pos+namesz; desc=(endname+3)&~3; end=desc+descsz
                require(end<=off+fs,"bad note")
                if kind==3 and data[pos:endname]==b"GNU\0": ids.append(data[desc:end].hex())
                pos=(end+3)&~3
    require(ids==[BUILD], "Build ID mismatch")
    def segment(va,n,flags,file=False):
        good=[s for s in loads if s[0]<=va and va+n<=s[0]+(s[2] if file else s[3]) and s[4]&flags==flags]
        require(len(good)==1, f"unmapped/ambiguous RVA {va:#x}")
        return good[0][1]+va-good[0][0]
    for v,expected in SLOTS.items():
        require(struct.unpack_from("<I",data,segment(v,4,4,True))[0]==expected,f"slot mismatch {v:#x}")
        segment(expected,1,5,True)
    for target in (0x661660,0x65fdd0,0x6601b0):
        matches=[i for i in range(64) if struct.unpack_from("<I",data,segment(0xa869d8+i*4,4,4,True))[0]==target]
        require(len(matches)==1,f"duck slot mismatch {target:#x}")
        segment(target,1,5,True)
    for key in ("g_GameMovement","g_pGameMovement"):
        segment(SYMBOLS[key],4,6)
    require(struct.unpack_from("<f",data,segment(0x871e10,4,4,True))[0]==2.0,"trace constant mismatch")
    return {"build_id":ids[0],"elf":"ELF32 i386 ET_DYN","slots":{hex(k):hex(v) for k,v in SLOTS.items()}}
def verify(path):
    p=pathlib.Path(path); data=p.read_bytes()
    require(hashlib.sha256(data).hexdigest()==SHA,"SHA256 mismatch")
    result=inspect_elf(data)
    out=subprocess.check_output(["nm","-a","-C",str(p)],text=True)
    symbols={}
    for line in out.splitlines():
        parts=line.split(None,2)
        if len(parts)==3 and parts[2] in SYMBOLS:
            symbols.setdefault(parts[2],[]).append(int(parts[0],16))
    for sym,v in SYMBOLS.items(): require(symbols.get(sym)==[v],f"symbol mismatch: {sym}")
    require(hashlib.sha256(p.read_bytes()).hexdigest()==SHA,"file changed")
    return dict(result,sha256=SHA,symbols=SYMBOLS,scope="file-only; no runtime pointer attestation")
if __name__=="__main__":
    try: print(json.dumps(verify(sys.argv[1]),indent=2))
    except (OSError,ValueError,IndexError,struct.error,subprocess.SubprocessError) as e:
        print(f"GUARD REFUSED: {e}",file=sys.stderr); sys.exit(1)
