#include "film.h"
#include <stdio.h>
#include <stdlib.h>
int main(int c,char**v){ for(int i=1;i<c;i++) for(int hiz=0;hiz<2;hiz++){ FilmBilgi g; Film*f=film_ac(v[i],1,hiz,&g); if(!f){printf("açılmadı\n");continue;} for(int tur=0;tur<3;tur++){ int nv=0,ns=0; double ilk=-9,son=-9; OSType b=0; FilmParca p; for(;;){film_oku(f,&p); if(p.tur<=0)break; if(p.tur==1){if(!nv++){ilk=p.zaman;b=CVPixelBufferGetPixelFormatType(p.kare);} son=p.zaman; CVPixelBufferRelease(p.kare);} else {ns++; free(p.ses);}} printf("%s hiz%d tur%d: %s kare %d %.2f-%.2f ses %d bicim %x son %d\n",v[i],hiz,tur,g.kodek,nv,ilk,son,ns,b,p.tur); printf(" git %d\n",film_git(f,0)); } film_kapat(f);} }
