shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Généré une fois sur poste de développement. Un masque par cadre, six
// positions de texture raccordables sur une période de 100 × 150 unités.
uniform int mineral = 0;
const vec2 PERIOD = vec2(100.0,150.0);

vec2 hash2(vec2 v) {
	vec3 p = fract(vec3(v.xyx) * vec3(0.1031,0.11369,0.13787));
	p += dot(p,p.yzx+19.19);
	return fract((p.xx+p.yz)*p.zy);
}

float noise_at(vec2 p, vec2 cells) {
	vec2 x = p * cells / PERIOD;
	vec2 g = floor(x);
	vec2 f = fract(x);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash2(mod(g,cells)).x,hash2(mod(g+vec2(1,0),cells)).x,f.x),
		mix(hash2(mod(g+vec2(0,1),cells)).x,hash2(mod(g+1.0,cells)).x,f.x),f.y);
}

// Facettes des blocs et distance entre les deux veines les plus proches.
vec4 faces(vec2 p, vec2 cells) {
	vec2 x = p*cells/PERIOD;
	vec2 index = floor(x);
	vec2 local = fract(x);
	float first = 8.0;
	float second = 8.0;
	vec2 axis = vec2(0.0);
	float tone = 0.0;
	for(int j=-1;j<=1;j++){
		for(int i=-1;i<=1;i++){
			vec2 off=vec2(float(i),float(j));
			vec2 site=hash2(mod(index+off,cells)+13.0);
			vec2 delta=off + 0.11+0.78*site-local;
			float d=dot(delta,delta);
			if(d<first) {
				second=first;
				first=d;
				axis=delta;
				tone=site.y;
			} else {
				second=min(second,d);
			}
		}
	}
	return vec4(sqrt(second)-sqrt(first),axis,tone);
}

float exposed(float mask, float bit) {
	return mod(floor(mask/bit),2.0);
}

float lip(float x, float seed, float rough) {
	float arch = cos(x*0.125663706);
	float cut = sin(x*0.43+seed)*0.82+sin(x*0.79+seed*3.0)*0.46;
	return 24.9+arch*2.85 + (cut+1.7*rough)*(1.0-0.72*abs(arch));
}

void fragment() {
	vec2 unit=UV*vec2(8.0,12.0);
	vec2 tile=floor(unit);
	vec2 p=(fract(unit)-0.5)*64.0;
	float frame=mod(tile.y,2.0)*8.0+tile.x;
	float mask=frame==15.0 ? 0.0 : frame;
	float bank=floor(tile.y*0.5);
	vec2 address=vec2(mod(bank,2.0),floor(bank*0.5));
	vec2 w=p+vec2(25.0)+address*50.0+float(mineral)*vec2(13.3,17.1);
	float large=noise_at(w,vec2(3.0,4.0));
	float medium=noise_at(w,vec2(10.0,16.0));
	float fine=noise_at(w,vec2(35.0,53.0));
	float dust=noise_at(w,vec2(80.0,120.0));
	float rough=medium*1.35+fine*.65-1.0;
	float east=exposed(mask,1.0);
	float north=exposed(mask,2.0);
	float west=exposed(mask,4.0);
	float south=exposed(mask,8.0);
	float sx=p.x>0.0?east:west;
	float sy=p.y>0.0?south:north;
	float dx=lip(p.y,rough,rough)-abs(p.x);
	float dy=lip(p.x,rough+0.6,rough)-abs(p.y);
	float edge_x=mix(60.0,dx,sx);
	float edge_y=mix(60.0,dy,sy);
	float edge=min(edge_x,edge_y);
	float corner=(abs(p.x)+abs(p.y));
	float bite=(mask==7.0||mask==11.0||mask==13.0||mask==14.0)?37.0:41.5;
	edge=min(edge,mix(60.0,(bite+rough*3.1-corner)*.707,sx*sy));
	float inner=min(mix(25.85-abs(p.x),60.0,sx),mix(25.85-abs(p.y),60.0,sy));
	float alpha=smoothstep(-.30,.3,min(inner,edge));
	vec2 warp=vec2(large*6.4+rough*2.7,medium*4.2+fine*1.2);
	vec2 density=vec2(4,6);
	vec3 deep=vec3(.055,.078,.139);
	vec3 rock=vec3(.40,.46,.58);
	vec3 light=vec3(.94,.77,.57);
	vec3 ore=vec3(1.0,.38,.09);
	if(mineral==1){
		density=vec2(6,5);
		deep=vec3(.035,.094,.17);rock=vec3(.26,.55,.72);
		light=vec3(.78,.97,1.0);ore=vec3(.13,.88,1.0);
		warp*=.63;
	}
	if(mineral==2){
		density=vec2(4,8);
		deep=vec3(.09,.052,.15);rock=vec3(.46,.35,.64);
		light=vec3(.93,.73,1.0);ore=vec3(.86,.34,1.0);
	}
	if(mineral==3){
		density=vec2(3,8);
		deep=vec3(.04,.10,.135);rock=vec3(.29,.50,.53);
		light=vec3(.69,.94,.86);ore=vec3(.13,1.0,.71);
		warp+=vec2(medium*6.0,rough*1.5);
	}
	vec4 mass=faces(w+warp,density);
	vec4 small=faces(w+warp*0.55,density*3.0);
	float h=mass.x;
	float fracture=smoothstep(0.0,.095,h);
	float face=dot(mass.yz,vec2(.65,.94));
	float crystal=step(.68,mass.w)*step(.25,medium);
	float shade=.06+large*.20+mass.w*.13+medium*.1+face*.20+dot(small.yz,vec2(.09,.16));
	shade+=step(.11,h)*.07+step(.21,h)*.04;
	shade*=.6+.4*fracture;
	shade+=.025*floor((fine-.5)*5.0)+.07*(dust-.5);
	vec3 col=mix(deep,rock,clamp(shade,0.0,.85));
	float split=1.0-smoothstep(.02,.073,small.x);
	col*=1.0-.17*split;
	float planes=step(.017,h)*(1.0-smoothstep(.035,.095,h));
	col+=light*planes*clamp(face*1.4,0.0,.33)*.7;
	float vein=1.0-smoothstep(.003,.042,h);
	col+=ore*vein*pow(medium,3.0)*(.23+.61*crystal);
	col+=ore*smoothstep(.79,.98,dust)*smoothstep(.59,.87,medium)*.6;
	// Les variantes pleines partagent les mêmes coutures. Une géode ou
	// une ombre centrale apporte une autre lecture aux deux masques pleins.
	float spot=1.0-smoothstep(4.0,21.0,length(p+warp-vec2(4,2)));
	if(frame==15.0){
		col+=spot*ore*(.06*crystal+.35*vein+.17*step(.81,small.w)*fracture);
	} else if(frame==0.0){col*=1.0-spot*.20;}
	float top=mix(.47-.23*sign(p.x),.65-.35*sign(p.y),step(edge_y,edge_x));
	float strata=edge+rough*1.85+1.4*(mass.w-.5);
	float ridge=1.0-smoothstep(2.4,11.0,strata);
	float rim=1.0-smoothstep(.8,2.1,edge);
	float band=step(1.65,strata)*(1.0-smoothstep(3.9,5.0,strata));
	col=mix(col,col*.36+deep*.22,(1.0-smoothstep(5.5,9.0,strata))*.85);
	col+=rock*ridge*(.2+.49*top)*(.45+.55*fracture);
	col+=light*(ridge*.12+band*.39+rim*.30)*top*(.43+.56*fracture)*(.56+.66*fine);
	col+=ore*ridge*(vein*.46+step(.86,small.w)*.14);
	col*=.52+.48*smoothstep(.1,1.2,edge);
	COLOR=vec4(col,alpha);
}
