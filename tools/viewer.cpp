// Orthographic R6 turntable. Dimensions in studs, +Z behind the avatar.
// Rasterize solid geometry with a depth buffer. Cairo draws captions only.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdint>
using namespace std;
extern "C" {
void* cairo_image_surface_create_for_data(unsigned char*,int,int,int,int);
void* cairo_create(void*);
void cairo_select_font_face(void*,const char*,int,int);
void cairo_set_font_size(void*,double);
void cairo_set_source_rgb(void*,double,double,double);
void cairo_move_to(void*,double,double);
void cairo_show_text(void*,const char*);
void cairo_surface_flush(void*);
void cairo_surface_mark_dirty(void*);
}
constexpr int W=1152,H=576;
constexpr double rad=M_PI/180;
struct V{
 double x,y,z;
 V operator+(V b)const{return {x+b.x,y+b.y,z+b.z};}
 V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
 V operator*(double t)const{return {x*t,y*t,z*t};}
 double dot(V b)const{return x*b.x+y*b.y+z*b.z;}
 V cross(V b)const{return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x};}
};
struct Rot{
 double x,y,z;
 V operator()(V p)const{
    V a{p.x*cos(z)-p.y*sin(z),p.x*sin(z)+p.y*cos(z),p.z};
    V b{a.x*cos(y)+a.z*sin(y),a.y,-a.x*sin(y)+a.z*cos(y)};
    return {b.x,b.y*cos(x)-b.z*sin(x),b.y*sin(x)+b.z*cos(x)};
 }
};
struct Frame{
 V pos,ex,ey,ez;
 V turn(V a)const{return ex*a.x+ey*a.y+ez*a.z;}
 V operator()(V a)const{return pos+turn(a);}
 Frame child(V pivot,Rot rot,V offset)const{
    return {(*this)(pivot+rot(offset)),turn(rot({1,0,0})),turn(rot({0,1,0})),turn(rot({0,0,1}))};
 }
};
Frame world{{0,0,0},{1,0,0},{0,1,0},{0,0,1}};
uint32_t pixels[H][W];
float depth[H][W];
void *surface,*ctx;
int center;
double scale,origin;
Rot view;
V project(V x){V p=view(x);return {center+scale*p.x,origin-scale*p.y,p.z};}
int shade(int color,double v) {
 auto ch=[v](int n){return clamp(int((n&255)*v),0,255);};
 return (ch(color>>16)<<16)|(ch(color>>8)<<8)|ch(color);
}
void tri(V a,V b,V c,int color) {
 V e=b-a,f=c-a;
 double det=e.x*f.y-e.y*f.x;
 if(abs(det)<.01)return;
 int x0=max(center-188,int(min({a.x,b.x,c.x}))),x1=min(center+187,int(max({a.x,b.x,c.x})));
 int y0=max(84,int(min({a.y,b.y,c.y}))),y1=min(481,int(max({a.y,b.y,c.y})));
 for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){
    double u=((x-a.x)*f.y-(y-a.y)*f.x)/det;
    double v=((y-a.y)*e.x-(x-a.x)*e.y)/det;
    if(u<-.00001||v<-.00001||u+v>1.00001)continue;
    double z=a.z+e.z*u+f.z*v;
    if(z>depth[y][x]){depth[y][x]=z; pixels[y][x]=color;}
 }
}
void quad(V a,V b,V c,V d,int color){
 V n=(b-a).cross(c-a);
 n=n*(1/sqrt(max(1.e-12,n.dot(n))));
 if(view(n).z<=0)return;
 int col=shade(color,.73+.26*n.dot({.37,.86,-.34})+.12*view(n).z);
 a=project(a);b=project(b);c=project(c);d=project(d);
 tri(a,b,c,col);tri(a,c,d,col);
}
void box(Frame f,V p,V size,int color){
 V o=f(p),v[]={f.ex*(size.x*.5),f.ey*(size.y*.5),f.ez*(size.z*.5)};
 for(int i=0;i<3;i++)for(int sign:{1,-1}){
    V m=o+v[i]*sign,u=v[(i+1)%3]*sign,w=v[(i+2)%3];
    quad(m-u-w,m+u-w,m+u+w,m-u+w,color);
 }
}
void head(Frame f){
 const double y[]={-.53,-.5,-.41,-.32,.32,.42,.50,.54,.54};
 const double r[]={.01,.45,.565,.61,.61,.565,.45,.27,.001};
 for(int i=0;i<8;i++)for(int j=0;j<32;j++){
    auto pt=[&](int h,int k){return f({r[h]*cos(M_PI*k/16),y[h],r[h]*sin(M_PI*k/16)});};
    quad(pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1),0xf5cd9e);
 }
 for(double side:{-.19,.19})box(f,{side,.06,-.582},{.066,.14,.039},0x322527);
 box(f,{0,-.165,-.606},{.19,.035,.024},0x433030);
}
void label(int x,int y,const char*s,double size,int color,bool bold=true){
 cairo_select_font_face(ctx,"DejaVu Sans",0,bold);
 cairo_set_font_size(ctx,size);
 cairo_set_source_rgb(ctx,(color>>16)/255.,((color>>8)&255)/255.,(color&255)/255.);
 cairo_move_to(ctx,x,y);cairo_show_text(ctx,s);
}
const char* title[]={"","Repouso","Caminhada","Corrida","Pulo parado","Pulo em corrida","Queda","Aterrissagem","Agachado","Passos agachados","Travessia","Vigia","Passada pesada","Perseguição","Digitação","Falha","Conclusão"};
int main(){
 surface=cairo_image_surface_create_for_data((unsigned char*)pixels,1,W,H,W*4);
 ctx=cairo_create(surface);
 int id,pass;double t,speed,k[26];
 while(scanf("%d%lf%lf%d",&id,&t,&speed,&pass)==4){
    for(int i=2;i<26;i++)if(scanf("%lf",k+i)!=1)return 1;
    bool hunter=id>=11&&id<=13;
    bool console=id>=14,air=id==4||id==5||id==10;
    int teal=hunter?0xd66251:0x55e5c2,shirt=hunter?0xac4136:0x258782;
    fill_n(&depth[0][0],W*H,-1000.f);
    fill_n(&pixels[0][0],W*H,0x10181f);
    double dy=air?(id==10?3.65:4.71)*4*t*(1-t):id==6?2.2*(1-t*t):0;
    Frame body=world.child({k[17],3+k[5]+dy,k[6]},{k[2]*rad,k[3]*rad,k[4]*rad},{});
    Frame skull=body.child({0,1,0},{(k[7]-k[2])*rad,k[8]*rad,-k[4]*rad*.62},{0,.5,0});
    for(int panel=0;panel<3;panel++){
        center=192+384*panel;
        scale=air?37:id==6?48:61;
        origin=air?459:452;
        double yaw=(panel==0?165:panel==1?90:26)*rad;
        view={.14,-yaw,0};
        for(int y=84;y<=481;y++)for(int x=center-188;x<center+188;x++){
            double X=(x-center)/scale,Y=(y-origin)/scale;
            double v=1-.045*X*X/9+.06*Y;
            if(Y>-.37){
                double Z=Y/sin(.14);
                if(abs(remainder(X,1.))<.01||abs(remainder(Z,1.))<.044)v-=.065;
                v-=.37*exp(-.42*X*X-.34*Z*Z)/(1+dy);
            }
            pixels[y][x]=shade(0xc0cdd0,v);
        }
        box(body,{},{1.99,1.99,.995},shirt);
        box(body,{0,-.89,0},{2.005,.18,1.004},0x24333b);
        box(body,{0,.52,-.503},{.061,.94,.015},0x18272b);
        box(body,{.52,.48,-.509},{.37,.13,.022},0xffd18c);
        box(body,{0,.32,.503},{1.22,.19,.012},0x17292f);
        box(body,{0,.32,.514},{.74,.05,.01},teal);
        head(skull);
        for(int j=0;j<2;j++){
            int sign=j?-1:1;
            Frame arm=body.child({1.*sign,.5,0},{(k[9+j]-k[2])*rad,0,sign*k[11+j]*rad},{.5*sign,-.5,0});
            box(arm,{0,.41,0},{.99,1.16,.99},shade(shirt,1.1));
            box(arm,{0,-.23,0},{.993,.14,.993},0x1c3940);
            box(arm,{0,-.65,0},{.96,.69,.96},0xf4c692);
            int i=18+4*j;
            Frame leg=world.child({k[i],3+k[i+1]+dy,k[i+2]},{k[i+3],0,0},{});
            box(leg,{0,.16,0},{.985,1.68,.988},0x394459);
            box(leg,{0,-.84,-.01},{.994,.318,1.01},0x172333);
            box(leg,{0,-.965,-.01},{1,.064,1.013},0x687580);
        }
        if(console&&panel==1){
            box(world,{0,2.21,-3.32},{3.9,.22,4},0x525d68);
            box(world,{0,2.425,-1.90},{3.63,.21,.97},0x202833);
            box(world,{0,1.05,-3.8},{2.5,2.1,.55},0x34414a);
        }
        if(id==10&&panel==1)box(world,{0,1.24,8.6*(t-.5)},{3.1,2.48,.7},0x59747b);
    }
    for(int y=558;y<562;y++)for(int x=28;x<W-28;x++)pixels[y][x]=(x-28)<t*(W-56)?teal:0x293740;
    cairo_surface_mark_dirty(surface);
    label(27,31,"BEAST BEHIND    /    0.2.0",15,teal);
    label(26,65,title[id],26,0xffffff);
    label(465,52,hunter?"PERSEGUIDOR":console?"COMPUTADOR":"NORMAL",16,0xd3dfe6);
    label(782,52,speed<1?"CÂMERA LENTA    0,28×":"TEMPO REAL    1×",15,teal);
    char index[24];snprintf(index,24,"%02d  /  16",id);
    label(1034,52,index,16,0xf2f5f8);
    for(int j=0;j<3;j++)label(154+384*j,516,j==0?"FRENTE":j==1?"PERFIL":"COSTAS",15,0xf2f5f8);
    label(28,545,"SIMULAÇÃO R6   /   POSES SEM ACESSÓRIOS",12,0x8aa2af);
    cairo_surface_flush(surface);
    fwrite(pixels,4,W*H,stdout);
 }
}
