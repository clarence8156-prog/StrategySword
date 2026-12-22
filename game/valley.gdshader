shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform int chapter = 1;

float hash(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}

float segment(vec2 p,vec2 a,vec2 b) {
	vec2 edge=b-a;
	float s=clamp(dot(p-a,edge)/dot(edge,edge),0.0,1.0);
	return length(p-(a+s*edge));
}

vec3 meadow(vec2 p,float patch_noise,float grit) {
	float tufts=noise2(p*vec2(.085,.141));
	float slope=patch_noise*.40+tufts*.18+grit*.14+.145;
	vec3 grass=mix(vec3(.205,.425,.279),vec3(.589,.737,.321),smoothstep(.14,.69,slope));
	grass=mix(grass,vec3(.802,.832,.396),smoothstep(.55,.93,slope)*.95);
	grass+=vec3(.050,.062,.036)*step(.88,grit);
	grass-=vec3(.03,.06,.02)*step(tufts,.25);
	vec2 q=vec2(1200.0-abs(p.x-1200.0),abs(p.y-576.0));
	if(chapter!=1) {
		if(chapter==2)return mix(grass,vec3(.82,.61,.27),0.34);
		if(chapter==4)return mix(grass,vec3(.28,.50,.44),.58);
		if(chapter==6) return mix(grass,vec3(.23,.32,.34),.42);
		return grass;
	}
	bool has_river=true;
	float road=min(segment(q,vec2(354,0),vec2(477,276)),
			segment(q,vec2(477,276),vec2(has_river ? 1112.0 : 1200.0,276)));
	float mid=segment(q,vec2(175,0),vec2(has_river ? 1120.0 : 1200.0,0));
	float rim=min(road-36.0,mid-mix(47.0,21.0,smoothstep(295.0,550.0,q.x)));
	rim+=(tufts-.5)*11.0+(noise2(p*.023)-.5)*14.0+(grit-.5)*6.0;
	vec3 dirt=mix(vec3(.692,.497,.283),vec3(.963,.847,.558),.28+.37*patch_noise+.22*tufts+.13*grit);
	float tracks=abs(min(road,mid)-18.0+2.0*sin(p.x*.026));
	dirt-=vec3(.043,.05,.05)*(1.0-smoothstep(1.0,5.0,tracks));
	float stones=hash(floor(p/vec2(9,5)));
	dirt+=.047*step(.76,stones)-.062*step(stones,.105);
	vec3 base=mix(grass,vec3(.748,.696,.353),.73*(1.0-smoothstep(-1.,10.,rim)));
	return mix(base,dirt,1.0-smoothstep(-6.0,0.0,rim));
}

vec3 river(vec2 p,float edge,float grain) {
	float shallow=1.0-smoothstep(30.,62.,abs(p.y-576.)+grain*8.);
	float t=clock*10.0;
	float ripple=noise2(vec2(p.x*.038,p.y*.13-t*.09));
	float caustic=noise2(vec2(p.x*.021+sin(p.y*.03)*.16,p.y*.048-t*.07));
	float depth=smoothstep(0.,88.,edge+caustic*22.);
	vec3 c=mix(vec3(.22,.765,.713),vec3(.085,.398,.529),depth);
	c+=vec3(.04,.09,.08)*(caustic+ripple-.92);
	c=mix(c,vec3(.419,.78,.671)+.15*(grain-.55),shallow*.9);
	float shore=1.-smoothstep(2.,23.,edge);
	c=mix(c,vec3(.099,.334,.371),shore*.86);
	float foam=abs(edge-(5.0+ripple*5.0));
	c=mix(c,vec3(.76,.98,.83),.72*(1.0-smoothstep(0.5,2.7,foam))*step(.36,caustic));
	float glint=smoothstep(.76,.91,ripple)*smoothstep(.47,.80,caustic);
	c+=vec3(.33,.46,.38)*glint;
	return c;
}

void fragment() {
	vec2 p=floor(UV*vec2(1200,576))*2.0;
	float grain=hash(floor(p/vec2(4.,3.)));
	float patch_noise=noise2(p*.006)*.69+noise2(p*.018)*.31;
	float bank=abs(p.x-1200.0)-(chapter==4 ? 180.0 : 96.0)+(noise2(vec2(p.y*.036,step(1200.,p.x)))-.5)*11.0+grain*3.0;
	vec3 c;
	if(chapter==5) {
		float dunes=0.5+0.5*sin(p.y*0.029+patch_noise*8.+p.x*0.005);
		c=mix(vec3(.64,.36,.18),vec3(.98,.81,.48),dunes*.31+patch_noise*.46+grain*.23);
		float pool=min(distance(p,vec2(1550,328)),distance(p,vec2(810,801)))+grain*5.+patch_noise*19.;
		c=mix(vec3(.31,.56,.25),c,smoothstep(87.,144.,pool));
		c=mix(river(p,65.,grain),c,smoothstep(66.,78.,pool));
	} else if(chapter!=1 && chapter!=4) {
		c=meadow(p,patch_noise,grain);
		if(chapter==2)c*=vec3(1.11,.83,.73);
		else c*=chapter==3 ? vec3(.46,.54,.78) : vec3(.34,.57,.66);
	} else if(bank<0.) {
		c=river(p,-bank,grain);
		if(chapter==4)c*=vec3(.69,.83,1.16);
	} else {
		c=meadow(p,patch_noise,grain);
		if(bank<4.0)c=vec3(.31,.285,.177)+grain*.098;
		else if(bank<7.0)c=vec3(.801,.83,.448);
	}
	// Broad cool shadows moving independently of the river ripples.
	float sky=noise2(p*.0029+clock*vec2(-.021,.012));
	c*=mix(vec3(.76,.85,.94),vec3(1.07,1.03,.96),smoothstep(.16,.71,sky));
	COLOR=vec4(c,1.);
}
