// Shared production/benchmark implementation. Reference is hull trace endpoint,
// not rounded BSP height. Only static world, checked flat support, clear path.
public bool NSFilter(int entity,int mask,any c){return entity!=c;}
bool NSClear(int c,float a[3],float b[3],float mi[3],float ma[3]){
 Handle t=TR_TraceHullFilterEx(a,b,mi,ma,MASK_PLAYERSOLID,NSFilter,c);
 bool ok=!TR_DidHit(t)&&!TR_StartSolid(t)&&!TR_AllSolid(t);delete t;return ok;
}
int NSReason;
bool NSReject(int reason){NSReason=reason;return false;}
bool World(int entity){return entity==0;}
bool Flat(float nz){return nz>0.99999;}
bool NSNormalize(int c,float p[3],float &offset,float &before,float &after,float &ref){
 if(!IsPlayerAlive(c)||GetEntityMoveType(c)!=MOVETYPE_WALK||!(GetEntityFlags(c)&FL_ONGROUND)||!World(GetEntPropEnt(c,Prop_Data,"m_hGroundEntity"))||GetEntProp(c,Prop_Data,"m_nWaterLevel")!=0)return NSReject(1);
 float a[3],b[3],mi[3],ma[3],n[3],hit[3];
 GetClientMins(c,mi);GetClientMaxs(c,ma);
 if(mi[2]!=0.0||offset<0.05||offset>1.5)return NSReject(2);
 for(int i=0;i<3;i++){a[i]=p[i];b[i]=p[i];}a[2]+=2.0;b[2]-=4.0;
 if(!NSClear(c,p,a,mi,ma))return NSReject(3);
 Handle t=TR_TraceHullFilterEx(a,b,mi,ma,MASK_PLAYERSOLID,NSFilter,c);
 bool ok=TR_DidHit(t)&&!TR_StartSolid(t)&&!TR_AllSolid(t)&&TR_GetEntityIndex(t)==0;
 if(ok){TR_GetPlaneNormal(t,n);TR_GetEndPosition(hit,t);ok=Flat(n[2]);}delete t;
 if(!ok)return NSReject(4);
 ref=hit[2];before=p[2]-ref;if(before< -0.032||before>2.0)return NSReject(5);
 // Four inset small hulls check support without relying on point rays.
 float lo[3]={-1.0,-1.0,0.0},hi[3]={1.0,1.0,1.0};
 support=0;
 for(int j=0;j<4;j++){
  a[0]=p[0]+((j&1)?mi[0]+1.0:ma[0]-1.0);
  a[1]=p[1]+((j&2)?mi[1]+1.0:ma[1]-1.0);
  b[0]=a[0];b[1]=a[1];a[2]=ref+2.0;b[2]=ref-2.0;
  t=TR_TraceHullFilterEx(a,b,lo,hi,MASK_PLAYERSOLID,NSFilter,c);
  ok=TR_DidHit(t)&&!TR_StartSolid(t)&&!TR_AllSolid(t)&&TR_GetEntityIndex(t)==0;
  if(ok){TR_GetPlaneNormal(t,n);TR_GetEndPosition(hit,t);ok=Flat(n[2])&&FloatAbs(hit[2]-ref)<0.065;}
  bool empty=!TR_DidHit(t)&&!TR_StartSolid(t)&&!TR_AllSolid(t);
  delete t;
  if(ok)support++;
  else if(!candidate||!empty)return NSReject(6);
 }
 if(support<4){
  if(!candidate||support<2)return NSReject(6);
  // A center ray must land on the same flat world floor.
  a=p;b=p;a[2]=ref+2.0;b[2]=ref-2.0;
  t=TR_TraceRayFilterEx(a,b,MASK_PLAYERSOLID,RayType_EndPoint,NSFilter,c);
  ok=TR_DidHit(t)&&!TR_StartSolid(t)&&!TR_AllSolid(t)&&TR_GetEntityIndex(t)==0;
  if(ok){TR_GetPlaneNormal(t,n);TR_GetEndPosition(hit,t);ok=Flat(n[2])&&FloatAbs(hit[2]-ref)<0.065;}
  delete t;if(!ok)return NSReject(9);
 }
 for(int i=0;i<3;i++)b[i]=p[i];b[2]=ref+offset;
 if(!NSClear(c,p,b,mi,ma)||!NSClear(c,b,b,mi,ma))return NSReject(7);
 after=before;return true;
}

bool NSNative(int c,Address mv,float offset,bool apply,float &before,float &after,float &ref){
 NSReason=0;
 float bounds[3];GetClientMaxs(c,bounds);
 if(bounds[2]!=62.0||(GetEntityFlags(c)&FL_DUCKING))return NSReject(24);
 if(!HasEntProp(c,Prop_Send,"m_flStamina")||FloatAbs(GetEntPropFloat(c,Prop_Send,"m_flStamina"))>0.001)return NSReject(20);
 int buttons=LoadFromAddress(mv+view_as<Address>(36),NumberType_Int32),old=LoadFromAddress(mv+view_as<Address>(40),NumberType_Int32);
 if(!(buttons&IN_JUMP)||(old&(IN_JUMP|IN_DUCK))||(buttons&IN_DUCK)||GetEntPropFloat(c,Prop_Data,"m_flWaterJumpTime")!=0.0)return NSReject(21);
 float p[3],v[3];
 for(int i=0;i<3;i++){
  p[i]=view_as<float>(LoadFromAddress(mv+view_as<Address>(156+i*4),NumberType_Int32));
  v[i]=view_as<float>(LoadFromAddress(mv+view_as<Address>(68+i*4),NumberType_Int32));
  if(!(FloatAbs(p[i])<32768.0)||!(FloatAbs(v[i])<100000.0))return NSReject(22);
 }
 // Grounded native jump may already have received half-step gravity.
 if(!(v[2]>=-4.01 && v[2]<=0.01))return NSReject(23);
 if(!NSNormalize(c,p,offset,before,after,ref))return false;
 if(apply && FloatAbs(before-offset)>0.0001){written=true;StoreToAddress(mv+view_as<Address>(164),view_as<int>(ref+offset),NumberType_Int32);after=view_as<float>(LoadFromAddress(mv+view_as<Address>(164),NumberType_Int32))-ref;}
 return true;
}
