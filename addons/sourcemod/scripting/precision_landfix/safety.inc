// Read the on-disk ELF notes before attempting a 32-bit movement interface.
bool SupportedServer(){
 File f=OpenFile("bin/server_srv.so","rb");
 if(f==null)return false;
 bool ok=BuildMatches(f);
 delete f;
 return ok;
}
bool BuildMatches(File f){
 int magic,ident,type,ph,info;
 if(!f.ReadInt32(magic)||magic!=0x464c457f||!f.ReadInt32(ident)||(ident&0xffff)!=257)return false;
 if(!f.Seek(16,SEEK_SET)||!f.ReadInt32(type)||type!=0x00030003)return false;
 if(!f.Seek(28,SEEK_SET)||!f.ReadInt32(ph)||ph<52||ph>65536)return false;
 if(!f.Seek(42,SEEK_SET)||!f.ReadInt32(info)||(info&65535)!=32)return false;
 int count=info>>>16;
 if(count>128)return false;
 for(int i=0;i<count;i++){
  int off,len;
  if(!f.Seek(ph+32*i,SEEK_SET)||!f.ReadInt32(type))return false;
  if(type!=4)continue;
  if(!f.ReadInt32(off)||!f.Seek(ph+32*i+16,SEEK_SET)||!f.ReadInt32(len)||off<0||len<0||len>65536||off>0x7ffe0000)return false;
  for(int at=0;at+12<=len;){
   int n,d,t,name;
   if(!f.Seek(off+at,SEEK_SET)||!f.ReadInt32(n)||!f.ReadInt32(d)||!f.ReadInt32(t))return false;
   if(n<0||d<0||n>len||d>len)return false;
   at+=12+((n+3)&~3)+((d+3)&~3);
   if(at>len)return false;
   if(n!=4||d!=20||t!=3||!f.ReadInt32(name)||name!=0x00554e47)continue;
   int expected[5]={0x3c068b96,0xd5890eda,0x77000b32,0x4c6b35af,0x40a735c2};
   for(int j=0;j<5;j++){int word;if(!f.ReadInt32(word)||word!=expected[j])return false;}
   return true;
  }
 }
 return false;
}
bool Conflict(){
 Handle it=GetPluginIterator();
 char path[256],title[128];
 while(MorePlugins(it)){
  Handle other=ReadPlugin(it);
  if(other==GetMyHandle())continue;
  PluginStatus status=GetPluginStatus(other);
  if(status==Plugin_Failed||status==Plugin_Error||status==Plugin_BadLoad)continue;
  GetPluginFilename(other,path,sizeof(path));
  title[0]=0;GetPluginInfo(other,PlInfo_Name,title,sizeof(title));
  int pos=FindCharInString(path,'/',true)+1;
  if(StrContains(path[pos],"landfix",false)>=0||StrContains(title,"landfix",false)>=0||
     StrEqual(path[pos],"plf_audit.smx",false)||StrEqual(path[pos],"plf_field.smx",false)){
   LogError("Conflicting plugin: %s. Unload it before PLF.",path);
   delete it;return true;
  }
 }
 delete it;return false;
}
public Action CheckPeers(Handle timer){
 if(!locked&&Conflict()){locked=true;ResetChoices();}
 return Plugin_Continue;
}
public void ResetOnDeath(Event event,const char[] name,bool silent){
 int c=GetClientOfUserId(event.GetInt("userid"));
 if(c>0)choice[c]=-1;
}
public Action Shavit_OnStartPre(int client,int track,bool &skipGroundTimer){
 if(client>0&&client<=MaxClients)choice[client]=-1;
 return Plugin_Continue;
}
public void Shavit_OnStyleChanged(int c,int oldstyle,int newstyle,int track,bool manual){
 if(c>0&&c<=MaxClients)choice[c]=-1;
}
