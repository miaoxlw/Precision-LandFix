import struct, re, subprocess, tempfile, pathlib, os, sys
root=pathlib.Path(__file__).resolve().parents[1]
os.chdir(root)
sys.path.insert(0,'tools')
import guard
src=root/'addons/sourcemod/scripting'
inc=src/'precision_landfix'
s=(inc/'safety.inc').read_text()
nums=re.search(r'expected\[5\]=\{([^}]+)',s).group(1)
assert struct.pack('<5I',*(int(v,16) for v in nums.split(','))).hex()==guard.BUILD
sp=(src/'precision_landfix.sp').read_text()
assert 'rngfix.games' not in sp
cfg=pathlib.Path('cfg/sourcemod/precision_landfix.cfg').read_text()
for key,num in re.findall(r'^(sm_plf_\w+) "(\d)"',cfg,re.M):
 assert f'CreateConVar("{key}","{num}"' in sp
with tempfile.TemporaryDirectory() as tmp:
 t=pathlib.Path(tmp)
 def build(f):
  subprocess.run(['g++','-I',str(inc),'-Wall','-Werror',str(f),'-o',str(t/'run')],check=True)
  subprocess.run([str(t/'run')],check=True)
 build('tests/test_policy.cpp')
 # Exercise the same ELF reader with a C++ file adapter and synthetic ELF notes.
 body=s[s.index('bool BuildMatches'):s.index('bool Conflict')].replace('File f','File &f').replace('>>>','>>').replace('int expected','unsigned expected').replace('int word;','int word;').replace('word!=expected','unsigned(word)!=expected')
 cc=t/'test.cpp'
 cc.write_text('''#include <cstdio>
#include <cassert>
#include <cstring>
struct File{
 unsigned char b[130]={};int p=0;
 bool Seek(int pos,int){p=pos;return p>=0&&p<130;}
 bool ReadInt32(int &v){if(p>126)return false;memcpy(&v,b+p,4);p+=4;return true;}
 void put(int i,unsigned v){memcpy(b+i,&v,4);}
};
''' +body+'''
int main(){
 File f;f.put(0,0x464c457f);f.put(4,257);f.put(16,0x30003);f.put(28,52);f.put(42,65568);
 f.put(52,4);f.put(56,84);f.put(68,36);f.put(84,4);f.put(88,20);f.put(92,3);f.put(96,0x554e47);
 unsigned words[]={'''+nums+'''};
 memcpy(f.b+100,words,20);assert(BuildMatches(f));
 f.b[100]^=1;assert(!BuildMatches(f));f.b[100]^=1;
 f.put(4,258);assert(!BuildMatches(f));f.put(4,257);
 f.put(68,32);assert(!BuildMatches(f));
}''')
 build(cc)
 bad=t/'bin';bad.mkdir();(bad/'server_srv.so').write_bytes(b'unsupported')
 try:guard.verify(bad/'server_srv.so')
 except ValueError:pass
 else:raise AssertionError()
print('ELF fixture, unsupported file, build ID and config checks passed')
