#include <cassert>
#include <cstdio>
#include "policy.inc"
int main(){
 int n=0;
 for(int server=0;server<3;server++)
 for(int personal=-1;personal<=2;personal++)
 for(int timer=0;timer<3;timer++)
 for(int practice=0;practice<=1;practice++)
 for(int env=0;env<=1;env++)
 for(int allow=0;allow<=1;allow++){
  int result=SelectMode(server,personal,env,allow && AllowPractice(timer,practice));
  int expected=server;
  if(!env||!server)expected=0;
  else if(allow&&practice&&!timer&&personal!=-1)expected=personal;
  assert(result==expected);
  if(result)assert(Height(result)==(result==1?0.49f:1.50f));
  ++n;
 }
 printf("%d policy cases passed\n",n);
}
