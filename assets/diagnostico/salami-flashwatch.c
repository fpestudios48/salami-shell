// salami-flashwatch: registra el brillo medio del framebuffer al arrancar para cazar destellos.
// Pensado para /etc/local.d/flashwatch.start (Alpine openrc).
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <linux/fb.h>

static double brillo(uint8_t *p, long bytes, int bpp){
    if(bpp==32){
        uint32_t *q=(uint32_t*)p; long n=bytes/4; long double s=0;
        for(long i=0;i<n;i+=7){ uint32_t v=q[i]; s += ((v>>16)&255)*0.299 + ((v>>8)&255)*0.587 + (v&255)*0.114; }
        return (double)(s/(n/7+1));
    }
    long double s=0; for(long i=0;i<bytes;i+=7) s+=p[i];
    return (double)(s/(bytes/7+1));
}

int main(int argc,char**argv){
    int dur=(argc>1)?atoi(argv[1]):90;
    int fd=open("/dev/fb0",O_RDWR); if(fd<0){perror("fb0");return 1;}
    struct fb_var_screeninfo vi; struct fb_fix_screeninfo fi;
    if(ioctl(fd,FBIOGET_VSCREENINFO,&vi)<0||ioctl(fd,FBIOGET_FSCREENINFO,&fi)<0){perror("ioctl");return 2;}
    long bytes=(long)fi.line_length*vi.yres_virtual;
    uint8_t *p=mmap(NULL,bytes,PROT_READ|PROT_WRITE,MAP_SHARED,fd,0);
    if(p==MAP_FAILED){perror("mmap");return 3;}
    FILE *log=fopen("/home/flashwatch.log","a");
    if(!log){return 4;}
    fprintf(log,"# flashwatch %dx%d bpp=%d line=%d bytes=%ld\n",vi.xres,vi.yres,vi.bits_per_pixel,fi.line_length,bytes);
    fflush(log);
    time_t fin=time(NULL)+dur;
    while(time(NULL)<fin){
        double b=brillo(p,bytes,vi.bits_per_pixel);
        fprintf(log,"%.0f %.1f\n",(double)time(NULL),b);
        fflush(log);
        usleep(50000);
    }
    fclose(log); munmap(p,bytes); close(fd); return 0;
}
