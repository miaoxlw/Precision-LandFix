import re,pathlib
root=pathlib.Path('addons/sourcemod')
name='precision_landfix.games'
assert 'new GameData("'+name+'")' in (root/'scripting/precision_landfix.sp').read_text()
stack=[];section=None;data={}
for i,line in enumerate((root/'gamedata'/(name+'.txt')).read_text().splitlines(),1):
    line=line.strip()
    if section is not None:
        assert line=='{',i
        stack.append(section);section=None
    elif line=='}':stack.pop()
    elif re.fullmatch('"[^"]+"',line):section=line.strip('"')
    else:
        m=re.fullmatch('"([^"]+)" +"([^"]+)"',line)
        assert m,i
        data['/'.join(stack+[m[1]])]=m[2]
assert not stack and section is None
for k,v in {'Offsets/ProcessMovement/linux':'2','Offsets/CheckJumpButton/linux':'30','Keys/IGameMovement':'GameMovement001','Signatures/CreateInterface/linux':'@CreateInterface','Signatures/CreateInterface/library':'server'}.items():
    assert data['Games/cstrike/'+k]==v
print('SMC layout and expected keys OK')
