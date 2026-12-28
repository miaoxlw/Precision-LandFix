#pragma semicolon 1
#pragma newdecls required
#include <sourcemod>
#include <sdktools>
#include <dhooks>
native int Shavit_GetBhopStyle(int client);
native bool Shavit_GetStyleSettingBool(int style,const char[] key);
native bool Shavit_IsPracticeMode(int c);
native void Shavit_SetPracticeMode(int c,bool value,bool alert);
native int Shavit_GetTimerStatus(int c);
#include <profiler>
#include "precision_landfix/policy.inc"
public Plugin myinfo={name="Precision LandFix",author="miaoxlw",description="CS:S takeoff height normalization",version="1.0.0",url=""};
bool written,locked,candidate,ready,seenCore,integrated;
int support,pending,observed,eligible,committed,reverted,ignored[32],choice[MAXPLAYERS+1];
int byMode[3],lastMode,edges,samples;
float raw,totalTime,peakTime;
ConVar mode,ground,personal,standalone,gravity,profile;
Profiler watch;
Handle hook,postHook;
Address movementObject,movePtr;
#include "precision_landfix/canonical.inc"
#include "precision_landfix/safety.inc"
public APLRes AskPluginLoad2(Handle myself,bool late,char[] error,int size){
 MarkNativeAsOptional("Shavit_GetBhopStyle");
 MarkNativeAsOptional("Shavit_GetStyleSettingBool");
 MarkNativeAsOptional("Shavit_IsPracticeMode");
 MarkNativeAsOptional("Shavit_SetPracticeMode");
 MarkNativeAsOptional("Shavit_GetTimerStatus");
 return APLRes_Success;
}
bool Available(const char[] name){
 return GetFeatureStatus(FeatureType_Native,name)==FeatureStatus_Available;
}
void ResetChoices(){
 for(int i=1;i<=MaxClients;i++)choice[i]=-1;
}
void Detect(){
 bool has=LibraryExists("shavit");
 if(has)seenCore=true;
 integrated=has&&Available("Shavit_GetBhopStyle")&&Available("Shavit_GetStyleSettingBool")&&Available("Shavit_GetTimerStatus")&&Available("Shavit_IsPracticeMode");
 ResetChoices();
}
public void OnAllPluginsLoaded(){Detect();}
public void OnLibraryAdded(const char[] name){if(StrEqual(name,"shavit"))Detect();}
public void OnLibraryRemoved(const char[] name){
 if(StrEqual(name,"shavit")){integrated=false;seenCore=true;ResetChoices();}
}
public void OnPluginStart(){
 if(GetEngineVersion()!=Engine_CSS)SetFailState("CS:S only");
 if(!SupportedServer())SetFailState("Unsupported or unreadable bin/server_srv.so (requires verified Linux i386 build)");
 if(Conflict())SetFailState("Unload the conflicting plugin first");
 HookEvent("player_death",ResetOnDeath);
 CreateTimer(1.0,CheckPeers,_,TIMER_REPEAT);
 gravity=FindConVar("sv_gravity");
 mode=CreateConVar("sm_plf_mode","2","0 off, 1 Short (0.490), 2 Long (1.500)",FCVAR_NONE,true,0.0,true,2.0);
 ground=CreateConVar("sm_plf_ground","1","0 Strict, 1 Balanced",FCVAR_NONE,true,0.0,true,1.0);
 personal=CreateConVar("sm_plf_practice_override","0","Allow stopped shavit practice preferences",FCVAR_NONE,true,0.0,true,1.0);
 standalone=CreateConVar("sm_plf_standalone","0","Opt in without shavit (no timer detection)",FCVAR_NONE,true,0.0,true,1.0);
 profile=CreateConVar("sm_plf_profile","0","Measure normalization time only",FCVAR_NONE,true,0.0,true,1.0);
 mode.AddChangeHook(ConfigChanged);personal.AddChangeHook(ConfigChanged);ground.AddChangeHook(ConfigChanged);
 watch=new Profiler();
 if(!InstallNative())SetFailState("LandFix ABI or hook failure");
 RegConsoleCmd("sm_plf",PlayerControl);
 RegServerCmd("sm_plf_status",Control);
 AutoExecConfig(true,"precision_landfix");
}
public void ConfigChanged(ConVar cv,const char[] oldValue,const char[] newValue){ResetChoices();}
public void OnConfigsExecuted(){Detect();ready=true;}
public void OnMapEnd(){ready=false;}
public void OnMapStart(){
 ready=false;pending=0;observed=0;eligible=0;committed=0;reverted=0;edges=0;samples=0;totalTime=0.0;peakTime=0.0;
 ResetChoices();
 for(int i=0;i<3;i++)byMode[i]=0;
 for(int i=0;i<32;i++)ignored[i]=0;
}
public void OnClientPutInServer(int c){choice[c]=-1;}
public void OnClientDisconnect(int c){choice[c]=-1;}
public Action Shavit_OnStart(int c,int track){if(c>0&&c<=MaxClients)choice[c]=-1;return Plugin_Continue;}
bool EnvironmentOK(){
 return ready&&!locked&&FloatAbs(GetTickInterval()-0.01)<0.00001&&FloatAbs(gravity.FloatValue-800.0)<0.001&&(integrated||(!seenCore&&standalone.BoolValue));
}
bool Normal(int c){
 return Shavit_GetBhopStyle(c)==0&&Shavit_GetStyleSettingBool(0,"easybhop");
}
bool PracticeOK(int c){
 if(!integrated||!personal.BoolValue||!IsPlayerAlive(c))return false;
 return AllowPractice(Shavit_GetTimerStatus(c),Shavit_IsPracticeMode(c));
}
int Effective(int c){
 bool allow=choice[c]>=0&&PracticeOK(c);
 if(!allow)choice[c]=-1;
 return SelectMode(mode.IntValue,choice[c],EnvironmentOK()&&(!integrated||Normal(c)),allow);
}
public Action PlayerControl(int c,int args){
 if(!c)return Control(args);
 if(!IsClientInGame(c)||IsFakeClient(c))return Plugin_Handled;
 char arg[24];GetCmdArg(1,arg,sizeof(arg));
 if(StrEqual(arg,"reset",false))choice[c]=-1;
 else if(args&&!StrEqual(arg,"status",false)){
  if(!EnvironmentOK()||!integrated||!Normal(c)||!personal.BoolValue||!mode.IntValue||!IsPlayerAlive(c)||Shavit_GetTimerStatus(c)!=0){
   ReplyToCommand(c,"[PLF] Requires enabled Normal, alive, timer stopped and shavit practice overrides.");return Plugin_Handled;
  }
  if(StrEqual(arg,"practice",false)){
   if(Available("Shavit_SetPracticeMode"))Shavit_SetPracticeMode(c,true,true);
   ReplyToCommand(c,"[PLF] Practice=%d. Use !plf short, long, off or reset.",PracticeOK(c));return Plugin_Handled;
  }
  if(!PracticeOK(c)){ReplyToCommand(c,"[PLF] Use !plf practice first.");return Plugin_Handled;}
  if(StrEqual(arg,"short",false))choice[c]=1;
  else if(StrEqual(arg,"long",false))choice[c]=2;
  else if(StrEqual(arg,"off",false))choice[c]=0;
  else {ReplyToCommand(c,"[PLF] status | practice | short | long | off | reset");return Plugin_Handled;}
 }
 int useMode=Effective(c);
 ReplyToCommand(c,"[PLF] server=%d effective=%d (0 Off, 1 Short, 2 Long) override=%d (-1 default) ground=%d",mode.IntValue,useMode,choice[c],ground.IntValue);
 return Plugin_Handled;
}
public Action Control(int args){
 PrintToServer("PLF 1.0.0 ready=%d enabled=%d locked=%d shavit=%d mode=%d ground=%d",ready,EnvironmentOK()&&mode.IntValue>0,locked,integrated,mode.IntValue,ground.IntValue);
 PrintToServer("PLF attempts=%d eligible=%d committed=%d reverted=%d short=%d long=%d partial=%d",observed,eligible,committed,reverted,byMode[1],byMode[2],edges);
 for(int j=1;j<32;j++)if(ignored[j])PrintToServer("skip[%d]=%d",j,ignored[j]);
 if(samples)PrintToServer("PLF normalize samples=%d mean_us=%.3f peak_us=%.3f",samples,totalTime*1000000.0/samples,peakTime*1000000.0);
 return Plugin_Handled;
}
void Lock(){locked=true;LogError("PLF disabled after unexpected native jump state");}
bool InstallNative(){
 GameData conf=new GameData("precision_landfix.games"); if(conf==null){PrintToServer("PLF missing precision_landfix.games");return false;}
 StartPrepSDKCall(SDKCall_Static);
 bool ok=PrepSDKCall_SetFromConf(conf,SDKConf_Signature,"CreateInterface");
 PrepSDKCall_AddParameter(SDKType_String,SDKPass_Pointer);
 PrepSDKCall_AddParameter(SDKType_PlainOldData,SDKPass_Pointer,VDECODE_FLAG_ALLOWNULL);
 PrepSDKCall_SetReturnInfo(SDKType_PlainOldData,SDKPass_Plain);
 Handle call=EndPrepSDKCall();
 char iface[64]; int slot=conf.GetOffset("ProcessMovement");
 int jumpSlot=conf.GetOffset("CheckJumpButton");
 ok=ok && conf.GetKeyValue("IGameMovement",iface,sizeof(iface)); delete conf;
 if(!ok || call==null || jumpSlot!=30 || slot!=2 || !StrEqual(iface,"GameMovement001")){PrintToServer("PLF config ok=%d call=%d slot=%d jump=%d iface=%s",ok,call!=null,slot,jumpSlot,iface);delete call;return false;}
 Address obj=SDKCall(call,iface,0); delete call; if(obj==Address_Null){PrintToServer("PLF null interface");return false;}
 Address vt=view_as<Address>(LoadFromAddress(obj,NumberType_Int32));
 if(vt==Address_Null){PrintToServer("PLF null vtable");return false;}
 int pm=LoadFromAddress(vt+view_as<Address>(8),NumberType_Int32);
 int jb=LoadFromAddress(vt+view_as<Address>(120),NumberType_Int32);
 // Independently compare CheckJumpButton to three verified Beta1 slots.
 int expected=jb+0x1250;
 bool a=LoadFromAddress(vt+view_as<Address>(47*4),NumberType_Int32)==expected-0xcc0;
 bool b=LoadFromAddress(vt+view_as<Address>(50*4),NumberType_Int32)==expected-0x2550;
 bool d=LoadFromAddress(vt+view_as<Address>(49*4),NumberType_Int32)==expected-0x2170;
 PrintToServer("PLF ABI pm=%d duck=%d finish=%d unduck=%d",pm==expected,a,b,d);
 if(pm==0 || jb==0 || !(a&&b&&d))return false;
 movementObject=obj;
 hook=DHookCreate(jumpSlot,HookType_Raw,ReturnType_Bool,ThisPointer_Address,NativePre);
 postHook=DHookCreate(jumpSlot,HookType_Raw,ReturnType_Bool,ThisPointer_Address,NativePost);
 if(hook==null||postHook==null){PrintToServer("PLF hook creation failed");return false;}
 int preId=DHookRaw(hook,false,obj);
 int postId=DHookRaw(postHook,true,obj);
 PrintToServer("PLF hooks pre=%d post=%d",preId,postId);
 return preId>=0 && postId>=0;
}
public MRESReturn NativePre(Address obj,Handle ret){
 pending=0;
 if(obj!=movementObject)return MRES_Ignored;
 if(!ready||locked||mode.IntValue==0)return MRES_Ignored;
 Address mv=view_as<Address>(LoadFromAddress(obj+view_as<Address>(8),NumberType_Int32));
 if(mv==Address_Null||(view_as<int>(mv)&3)!=0)return MRES_Ignored;
 int c=LoadFromAddress(mv+view_as<Address>(4),NumberType_Int32)&0xfff;
 if(c<1||c>MaxClients||!IsClientInGame(c)||!IsPlayerAlive(c)||IsFakeClient(c))return MRES_Ignored;
 if(LoadFromAddress(obj+view_as<Address>(4),NumberType_Int32)!=view_as<int>(GetEntityAddress(c)))return MRES_Ignored;
 int buttons=LoadFromAddress(mv+view_as<Address>(36),NumberType_Int32);
 if(!(buttons&IN_JUMP)||!(GetEntityFlags(c)&FL_ONGROUND))return MRES_Ignored;
 int selected=Effective(c);
 if(selected==0)return MRES_Ignored;
 float target=Height(selected);
 candidate=ground.BoolValue;
 observed++;
 float before,after,ref;
 written=false;
 raw=scalar(mv,164);
 if(FloatAbs(scalar(mv,76)+4.0)>0.01){ignored[23]++;return MRES_Ignored;}
 bool measure=profile.BoolValue;
 if(measure)watch.Start();
 bool pass=NSNative(c,mv,target,true,before,after,ref);
 if(measure){
  watch.Stop();float elapsed=watch.Time;
  samples++;totalTime+=elapsed;if(elapsed>peakTime)peakTime=elapsed;
 }
 if(!pass){
  if(NSReason>0&&NSReason<32)ignored[NSReason]++;
  return MRES_Ignored;
 }
 eligible++;
 if(written){
  if(!(FloatAbs(scalar(mv,164)-(ref+target))<0.0003)){
   StoreToAddress(mv+view_as<Address>(164),view_as<int>(raw),NumberType_Int32);
   reverted++;Lock();
  }else{pending=c;movePtr=mv;lastMode=selected;}
 }
 return MRES_Ignored;
}
public MRESReturn NativePost(Address obj,Handle ret){
 int c=pending;pending=0;
 if(!c)return MRES_Ignored;
 if(!IsClientInGame(c)||obj!=movementObject||LoadFromAddress(obj+view_as<Address>(8),NumberType_Int32)!=view_as<int>(movePtr)||
 LoadFromAddress(obj+view_as<Address>(4),NumberType_Int32)!=view_as<int>(GetEntityAddress(c))){Lock();return MRES_Ignored;}
 if(!DHookGetReturn(ret)){
  StoreToAddress(movePtr+view_as<Address>(164),view_as<int>(raw),NumberType_Int32);
  reverted++;Lock();
 }else{
  committed++;byMode[lastMode]++;if(support<4)edges++;
  if(!(FloatAbs(scalar(movePtr,76)-293.993377)<0.02))Lock();
 }
 return MRES_Ignored;
}
float scalar(Address mv,int off){return view_as<float>(LoadFromAddress(mv+view_as<Address>(off),NumberType_Int32));}
