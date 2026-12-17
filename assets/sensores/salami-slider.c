// salami-slider: lee los dos hall MXM1120 del alert slider, mapea la posicion y actua.
// up = 0x0d, down = 0x0c (DTS vendor), i2c-6. Config: /home/salami/.config/salami/slider.conf
// (up_diff=... down_diff=...) con d = valor_up - valor_down.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>
#include <sys/ioctl.h>
#define I2C_RDWR 0x0707
struct i2c_msg { uint16_t addr; uint16_t flags; uint16_t len; uint8_t *buf; };
struct i2c_rdwr_ioctl_data { struct i2c_msg *msgs; uint32_t nmsgs; };
#define I2C_M_RD 0x0001
#define UP 0x0d
#define DOWN 0x0c
static int wr(int fd,int a,int r,int v){uint8_t b[2]={r,v};struct i2c_msg m={a,0,2,b};struct i2c_rdwr_ioctl_data d={&m,1};return ioctl(fd,I2C_RDWR,&d);}
static int rd(int fd,int a,int r,uint8_t *buf,int len){uint8_t x=r;struct i2c_msg m[2]={{a,0,1,&x},{a,I2C_M_RD,(uint16_t)len,buf}};struct i2c_rdwr_ioctl_data d={m,2};return ioctl(fd,I2C_RDWR,&d);}
static int init_sensor(int fd,int a){
  if(wr(fd,a,0x07,0x01)<0)return -1; usleep(5000);
  if(wr(fd,a,0x00,0xf0)<0)return -1; usleep(10000);
  if(wr(fd,a,0x01,0x80)<0)return -1;
  if(wr(fd,a,0x08,0x40)<0)return -1; usleep(10000);
  if(wr(fd,a,0x08,0x41)<0)return -1;
  return 0;
}
static void escribir(const char *ruta, const char *txt){
  char tmp[256]; snprintf(tmp,sizeof tmp,"%s.tmp",ruta);
  FILE *f=fopen(tmp,"w"); if(!f)return; fputs(txt,f); fclose(f); rename(tmp,ruta);
}
static int valor(const uint8_t *b){
  int v = b[1] | (((b[2] >> 6) & 1) << 8);
  if (b[2] & 0x80) v -= 512;
  return v;
}
static int leer_config(int *up_diff, int *down_diff){
  FILE *f=fopen("/home/salami/.config/salami/slider.conf","r");
  if(!f) return 0;
  char linea[128]; int ok=0;
  while(fgets(linea,sizeof linea,f)){
    int v;
    if(sscanf(linea,"up_diff=%d",&v)==1){*up_diff=v;ok|=1;}
    else if(sscanf(linea,"down_diff=%d",&v)==1){*down_diff=v;ok|=2;}
  }
  fclose(f);
  return ok==3;
}
int main(int argc,char**argv){
  int fd=open("/dev/i2c-6",O_RDWR); if(fd<0){perror("open i2c-6");return 1;}
  int dur=(argc>1)?atoi(argv[1]):0;
  if(init_sensor(fd,UP)<0||init_sensor(fd,DOWN)<0){fprintf(stderr,"init fallo\n");return 2;}
  int up_diff=0, down_diff=0; int calibrado=leer_config(&up_diff,&down_diff);
  char prev[128]="", cand[128]=""; int rep=0, prevpos=-1; time_t fin=time(NULL)+dur;
  while(dur==0||time(NULL)<fin){
    uint8_t u[3]={0},d[3]={0},iru=0,ird=0;
    rd(fd,UP,0x10,u,3); rd(fd,DOWN,0x10,d,3);
    rd(fd,UP,0x01,&iru,1); rd(fd,DOWN,0x01,&ird,1);
    // La posicion media puede llegar con el bit de validez a 0: no descartar la muestra.
    // El debounce de 3 muestras estables ya filtra los picos de ruido.
    int vu=valor(u), vd=valor(d), dif=vu-vd;
    char linea[160];
    snprintf(linea,sizeof linea,"up=%02x%02x%02x irqU=%d down=%02x%02x%02x irqD=%d d=%d\n",
             u[0],u[1],u[2],(iru>>7)&1,d[0],d[1],d[2],(ird>>7)&1,dif);
    if(strcmp(linea,prev)!=0){
      if(strcmp(linea,cand)==0){
        if(rep<2){ rep++; usleep(300000); continue; }
        rep=0;
        strncpy(prev,linea,sizeof prev-1); prev[sizeof prev-1]=0;
        escribir("/run/salami/slider-state",linea);
        FILE *l=fopen("/home/slider.log","a");
        if(l){time_t t=time(NULL);fprintf(l,"%ld %s",(long)t,linea);fclose(l);}
        if(calibrado){
          int pos = (dif >= up_diff) ? 0 : ((dif <= down_diff) ? 2 : 1);
          const char *nombre = pos==0?"arriba":(pos==2?"abajo":"medio");
          escribir("/run/salami/slider-pos",nombre);
          if(prevpos>=0 && pos!=prevpos){
            char cmd[128]; snprintf(cmd,sizeof cmd,"/usr/local/bin/salami-slider-accion %d",pos);
            system(cmd);
          }
          prevpos=pos;
        } else {
          escribir("/run/salami/slider-pos","sin-calibrar");
        }
      } else {
        strncpy(cand,linea,sizeof cand-1); cand[sizeof cand-1]=0;
        rep=0;
      }
    }
    if(argc>2&&!strcmp(argv[2],"once")) break;
    usleep(300000);
  }
  close(fd); return 0;
}
