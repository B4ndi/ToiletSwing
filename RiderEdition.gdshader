shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Screen-printed wardrobe on Shitter's existing UV-less meshes, in local metres.
// Five cuts, not five strengths of a pulse: badge / tailored / moving patch /
// hero emblem with a payoff / framed three-beat scene. Prints wrap both ways.
uniform vec4 fabric : source_color;
uniform vec4 dye : source_color;
uniform vec4 piping : source_color;
uniform vec4 gilt : source_color = vec4(1.0, 0.72, 0.31, 1.0);
uniform int weave = 0;
uniform int layers = 0;
uniform int rank = 0;
uniform int zone = 0;
uniform float half_height = 0.48;
// Native art tests can sample the same real shader at exact times.
uniform float clock_override = -1.0;
varying vec3 local_point;
void vertex() { local_point = VERTEX; }

float band(float p, float w, float aa) {
	return 1.0-smoothstep(w-aa,w+aa,abs(p));
}
float box_at(vec2 p, vec2 half_extent, float aa) {
	vec2 d=abs(p)-half_extent;
	return 1.0-smoothstep(-aa,aa,max(d.x,d.y));
}
float oval(vec2 p, vec2 half_extent, float aa) {
	return 1.0-smoothstep(1.0-aa,1.0+aa,length(p/half_extent));
}
float disk(vec2 p, float r, float aa) {
	return 1.0-smoothstep(r-aa,r+aa,length(p));
}
float bar(vec2 p, vec2 a, vec2 b, float w, float aa) {
	vec2 v=b-a;
	return band(length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0)),w,aa);
}
float zigzag(float u) {
	return abs(fract(u+.5)*2.0-1.0);
}
vec3 lay(vec3 under, vec3 over, float stencil) { return mix(under,over,clamp(stencil,0.0,1.0)); }

vec3 common_ink(vec2 q, float h, float aa) {
	vec3 ink=fabric.rgb;
	// One classic mark on otherwise quiet cloth. Intentional contrast in the hat.
	if (weave==0) return lay(ink,dye.rgb,band(h-.76,.052,aa*.38));             // pool tee
	if (weave==1) return lay(ink,dye.rgb,box_at(q-vec2(-.37,.15),vec2(.23,.20),aa)); // pocket
	if (weave==2) return lay(ink,dye.rgb,band(q.y-.31*q.x+.20,.105,aa));      // candy sash
	if (weave==3) return lay(ink,dye.rgb,oval(q-vec2(.35,.31),vec2(.24,.29),aa*2.0)); // plum pin
	if (weave==4) return lay(ink,dye.rgb,box_at(q-vec2(.32,.32),vec2(.24,.12),aa)); // diner name tab
	if (weave==5) return lay(ink,dye.rgb,oval(q-vec2(-.37,.26+.32*q.x),vec2(.25,.15),aa*2.0)); // leaf
	return lay(ink,dye.rgb,band(h-.47,.070,aa*.46));                         // deck stripe
}
vec3 uncommon_ink(vec2 q, float aa) {
	vec3 b=fabric.rgb, d=dye.rgb, p=piping.rgb;
	float x=abs(q.x), y=q.y;
	if (weave==0) { // rain cape folds and wide reflecting seam
		vec3 ink=lay(b,b*.66,smoothstep(-aa,aa,y-.42+.48*x));
		ink=lay(ink,d,band(y-.14+.42*x,.13,aa));
		return lay(ink,p,band(y-.27+.42*x,.04,aa));
	}
	if (weave==1) { // bellhop braid and tailored pillbox uniform
		vec3 ink=lay(b,p,band(x-.53-.08*y,.15,aa));
		ink=lay(ink,d,band(x-.45-.08*y,.040,aa));
		float brass=disk(vec2(x-.25,fract((y+.1)*2.16)-.5),.090,aa);
		return lay(ink,d,brass);
	}
	if (weave==2) { // road cone: the same broad double reflective stripe
		float k=y+.37*x;
		vec3 ink=lay(b,b*.60,(1.0-smoothstep(-aa,aa,y+.60)));
		ink=lay(ink,p,band(k+.38,.11,aa));
		return lay(ink,d,band(k-.09,.14,aa));
	}
	if (weave==3) { // duck float vest with tether latch, no bubble wallpaper
		float cut=max(x-.83, .21-x-.18*y);
		float vest=box_at(q-vec2(0,.06),vec2(.96,.65),aa)*(1.0-smoothstep(-aa,aa,cut));
		vec3 ink=lay(b,d,vest);
		ink=lay(ink,p,band(y+.35+.18*x,.072,aa)*vest);
		return lay(ink,b,box_at(q+vec2(0,.31),vec2(.14,.12),aa));
	}
	if (weave==4) { // origami: one broad folded-paper sash and seam
		float k=y+.58*q.x;
		vec3 ink=lay(b,d,band(k,.45,aa));
		ink=lay(ink,p,band(k+.30,.15,aa));
		float holes=disk(vec2(fract(q.x*3.12)-.5,k-.27),.085,aa);
		return lay(ink,p,holes);
	}
	// Toadstool capelet: cream dots large enough to still be dots on a phone.
	float cape=smoothstep(-aa,aa,y-.15+.47*x);
	vec3 ink=lay(b,d,cape);
	float spots=oval(q-vec2(-.61,.46),vec2(.20,.20),aa*2.0)+oval(q-vec2(.55,.53),vec2(.24,.22),aa*2.0)
		+oval(q-vec2(-.18,.80),vec2(.20,.20),aa*2.0)+oval(q-vec2(.08,.27),vec2(.23,.19),aa*2.0);
	return lay(ink,p,spots*cape);
}

vec3 rare_ink(vec2 q, float t, float aa) {
	vec3 b=fabric.rgb, d=dye.rgb, p=piping.rgb;
	float x=q.x, y=q.y, k=abs(x);
	// Big art in a single window. Every one has ONE movement the player can name.
	if (weave==0) { // Depth cap / rising water gauge
		float field=box_at(q,vec2(.77,.72),aa);
		vec3 ink=lay(b,d,box_at(q,vec2(.93,.82),aa));
		ink=lay(ink,b*.32,field);
		float swell=y-(2.0*t-1.0)+.08*cos(x*8.5);
		ink=lay(ink,b,field*(1.0-smoothstep(-aa,aa,swell)));
		ink=lay(ink,p,field*band(swell,.08,aa));
		return lay(ink,p,field*band(k-.64,.044,aa)*band(fract(y*3.6)-.5,.12,aa));
	}
	if (weave==1) { // Tape Deck / two cassette reels turn together
		vec3 ink=lay(b,p,box_at(q-vec2(0,.13),vec2(.97,.54),aa));
		ink=lay(ink,d,box_at(q-vec2(0,.13),vec2(.86,.41),aa));
		vec2 at=vec2(k-.47,y-.13);
		float reels=disk(at,.245,aa);
		float tooth=smoothstep(.15,.58,cos(atan(at.y,at.x)*3.0-t*18.85));
		return lay(ink,p,reels*(.33+.67*tooth)+box_at(q+vec2(0,.40),vec2(.52,.10),aa));
	}
	if (weave==2) { // Pearl / one broad nacre band sweeping a clam shell
		float shell=oval(q-vec2(0,.17),vec2(.88,.65),aa*1.7)*smoothstep(-.42,-.34,y);
		vec3 ink=lay(b*.67,d*.58,shell);
		float ribs=band(sin(atan(x,y+.48)*9.0),.28,aa);
		ink=lay(ink,p,shell*(.34+.38*ribs));
		ink=lay(ink,p,shell*band(x+.65*y-(3.2*t-1.6),.24,aa));
		return lay(ink,p,disk(q+vec2(0,.45),.22,aa));
	}
	if (weave==3) { // Frostbite / the visible frost front creeps up the parka
		float freeze=y-(1.34*t-.79)+.36*zigzag(x*2.10);
		vec3 ink=lay(b*.39,b,1.0-smoothstep(-aa,aa,freeze));
		ink=lay(ink,p,band(freeze,.13,aa));
		// A broad ice crystal at the collar anchors the changing frost edge.
		vec2 f=q-vec2(0,.45);
		float flake=bar(f,vec2(0,-.27),vec2(0,.27),.046,aa)
			+bar(f,vec2(-.24,-.12),vec2(.24,.12),.045,aa)
			+bar(f,vec2(-.24,.12),vec2(.24,-.12),.045,aa);
		return lay(ink,d,flake);
	}
	if (weave==4) { // Jelly Wrangler / radiating jelly bells drift outward
		vec2 a=q-vec2(0,.16);
		vec3 ink=lay(b,b*.48,oval(a,vec2(.90,.80),aa*1.9));
		float echoes=band(fract(length(a*vec2(1.0,.73))*2.0-t)-.5,.12,aa);
		ink=lay(ink,p,echoes*oval(a,vec2(.99,.94),aa*2.0));
		float bell=oval(a,vec2(.49,.27),aa*2.0)*smoothstep(-.11,-.04,a.y);
		return lay(ink,d,bell+bar(a,vec2(-.22,-.06),vec2(-.22,-.34),.06,aa)
			+bar(a,vec2(.22,-.06),vec2(.22,-.34),.06,aa));
	}
	if (weave==5) { // Lava lamp / warm wax traveling bottom to top
		float bottle=box_at(vec2(x*(.90+.55*y),y),vec2(.55,.68),aa);
		vec3 ink=lay(b,p,box_at(vec2(x*(.90+.55*y),y),vec2(.66,.76),aa));
		ink=lay(ink,b*.40,bottle);
		float rise=fract(t+.26);
		float blob=oval(vec2(x-.15*sin(rise*6.28), y-(1.84*rise-.91)),vec2(.33,.22),aa*2.0)
			+oval(vec2(x+.14,y-(1.84*fract(rise+.51)-.91)),vec2(.25,.16),aa*2.0);
		ink=lay(ink,d,blob*bottle);
		return lay(ink,p,bottle*blob*band(x,.14,aa));
	}
	// Channel Surfer / one slow directional CRT scan across static color bars.
	float crt=box_at(q-vec2(0,.08),vec2(.86,.60),aa);
	vec3 ink=lay(b,p,box_at(q-vec2(0,.08),vec2(.96,.70),aa));
	float strips=fract((x+1.0)*1.95);
	ink=lay(ink,d,crt);
	ink=lay(ink,b*.48,crt*smoothstep(.54,.61,strips));
	return lay(ink,p,crt*band(y-(1.52*t-.68),.10,aa));
}

vec3 legendary_ink(vec2 q, float t, float a, float aa) {
	vec3 b=fabric.rgb, d=dye.rgb, p=piping.rgb;
	float x=q.x, y=q.y, k=abs(x);
	// Contrast blocked shoulders and a bold continuous background, even while
	// waiting for the two ink events. No flicker or independent floating VFX.
	float shoulder=smoothstep(-aa,aa,y-.68+.40*k);
	vec3 ink=lay(b*.63,d,shoulder*.90);
	ink=lay(ink,b,band(y+.74+.32*k,.17,aa));
	if (weave==4) ink=lay(b*.47,d,band(k-.31-.23*y,.082,aa)*smoothstep(.01,.07,y));
	if (weave==5) ink=lay(b,p,band(y-.75+.40*k,.059,aa));
	if (weave==6) ink=lay(b*.62,d,band(y-.67+.38*k,.14,aa));
	if (weave==0) { // Arcade Champ: enemy steps, then fires its beam.
		vec2 shift=vec2(.24*(2.0*smoothstep(.04,.54,t)-1.0),.14);
		vec2 m=q-shift;
		float bot=box_at(m,vec2(.49,.34),aa)+box_at(m+vec2(0,.35),vec2(.67,.12),aa)
			+box_at(vec2(abs(m.x)-.39,m.y-.33),vec2(.13,.19),aa);
		ink=lay(ink,p,bot);
		ink=lay(ink,b*.50,box_at(vec2(abs(m.x)-.20,m.y-.04),vec2(.083,.103),aa));
		return lay(ink,d,box_at(q-vec2(shift.x,-.55),vec2(.12,.10+.24*a),aa)*a);
	}
	if (weave==1) { // Storm Chaser: a front rolls through, then a strike branches down.
		vec2 front=q-vec2(.44*(t-.5),.31);
		float billow=disk(front-vec2(-.32,0),.38,aa)+disk(front-vec2(.21,.12),.42,aa)
			+box_at(front-vec2(0,-.17),vec2(.63,.16),aa);
		ink=lay(ink,p,billow);
		float fork=bar(q,vec2(.21,.24),vec2(-.25,-.16),.14,aa)
			+bar(q,vec2(-.25,-.16),vec2(.18,-.11),.11,aa)
			+bar(q,vec2(.18,-.11),vec2(-.22,-.73),.10,aa);
		float tail=bar(q,vec2(.18,-.11),vec2(.66,-.48),.093,aa)*a;
		return lay(ink,d,fork*smoothstep(-.47-.40*a,-.36-.40*a,y)+tail);
	}
	if (weave==2) { // Afterburn: rising flame center, moving ember ridge above it.
		float flame_top=.35+.23*sin(t*6.283+x*4.0);
		float flame=(1.0-smoothstep(-aa,aa,k-.55*(1.0-(y+.66)/(flame_top+.66))))*smoothstep(-.72,-.64,y);
		ink=lay(ink,d,flame);
		float heat=oval(q+vec2(0,.39),vec2(.27,.33),aa*2.0);
		ink=lay(ink,p,flame*heat);
		float ember=band(y-.35-.5*a+.41*k,.084,aa)*band(x,.55,aa)*a;
		return lay(ink,p,ember);
	}
	if (weave==3) { // Glitch: raster slips, then loss bars resolve into a large cursor.
		vec2 g=q+vec2(sign(sin(q.y*13.0))*smoothstep(.10,.55,t)*.13,0);
		float screen=box_at(g-vec2(0,.03),vec2(.89,.61),aa);
		ink=lay(ink,b,screen);
		float stripe=band(g.y+.15,.13,aa)+band(g.y-.24,.12,aa);
		ink=lay(ink,d,stripe*screen);
		float cursor=bar(g,vec2(-.34,.31),vec2(.08,.0),.093,aa)+bar(g,vec2(.08,.0),vec2(-.34,-.33),.093,aa)
			+box_at(g-vec2(.39,-.30),vec2(.20,.082),aa);
		return lay(ink,p,cursor*(.45+.55*a));
	}
	if (weave==4) { // Reel Operator: the reel spins and pulls film along the hem.
		vec2 m=q-vec2(0,.18);
		float reel=disk(m,.64,aa);
		float slots=band(sin(atan(m.y,m.x)*4.0-t*18.85),.46,aa)*band(length(m)-.33,.14,aa);
		ink=lay(ink,d,reel);
		ink=lay(ink,b*.38,slots*reel);
		ink=lay(ink,p,disk(m,.11,aa));
		float film=box_at(q+vec2(0,.60),vec2(1.04,.17),aa);
		ink=lay(ink,d,film);
		return lay(ink,p,film*band(fract(x*3.3-a)-.5,.16,aa)*band(y+.6,.064,aa));
	}
	if (weave==5) { // Spooder: web spokes, rings draw OUT, then mint suction nodes arrive.
		vec2 center=q-vec2(0,.062);
		center*=vec2(.90,1.18);
		float angle=atan(center.y,center.x);
		float radial=length(center);
		float web=radial*(1.0+.043*cos(angle*8.0));
		float body=oval(center,vec2(.93,.98),aa*1.7);
		ink=lay(ink,b*.30,body);
		float spoke=band(sin(angle*4.0)*radial,.038,aa);
		float rings=band(web-.28,.045,aa)+band(web-.52,.048,aa)+band(web-.76,.05,aa);
		float draw_to=.32+.52*smoothstep(.02,.51,t);
		float active=1.0-smoothstep(draw_to-aa,draw_to+aa,web);
		ink=lay(ink,d,body*spoke);
		ink=lay(ink,d,body*rings*(.31+.69*active));
		float node=band(web-.52,.09,aa)*band(sin(angle*4.0),.34,aa);
		node+=band(web-.76,.09,aa)*band(sin(angle*4.0),.30,aa);
		ink=lay(ink,p,body*node*(.17+.83*a));
		return lay(ink,p,disk(center,.11+.048*a,aa));
	}
	// Beat Plumber: peak bars climb, then the beat lands across the bottom cymbal.
	float col=floor((x+1.04)*3.1);
	float crest=.12+.52*(.5+.5*sin(col*2.7-t*12.566));
	float meter=band(fract((x+1.04)*3.1)-.5,.32,aa)*smoothstep(-.51,-.46,y)
		*(1.0-smoothstep(crest-aa,crest+aa,y));
	ink=lay(ink,p,meter);
	return lay(ink,d,oval(q+vec2(0,.60),vec2(.51+.28*a,.12+.09*a),aa*2.0));
}

vec3 royal_ink(vec2 q, float t, float steam, float seal, float aa) {
	vec3 b=fabric.rgb, d=dye.rgb, p=piping.rgb, gold=gilt.rgb;
	float x=q.x, y=q.y, k=abs(x);
	// Foil-piped arch with a pedestal and sides. A static scene in every crop;
	// the main action, response and closing stamp animate in order.
	float arch=max(k-.91, max(-y-.72, y+.47*k-.86));
	float frame=1.0-smoothstep(-aa,aa,arch);
	float inside=1.0-smoothstep(-.105-aa,-.105+aa,arch);
	vec3 ink=lay(b,d,band(y-.45+.55*k,.20,aa));
	ink=lay(ink,gold,frame);
	vec3 scene=lay(b*.39,d*.40,inside);
	if (weave==0) { // Two-Ply Pharaoh: sun rises, paper unfurls, then hieroglyph stamp.
		float sun=disk(q-vec2(0,.36+.17*t),.29,aa);
		scene=lay(scene,gold,sun);
		float pyramid=max(abs(x)-(.75-.39*(y+.54)),y+.58-.54*(1.0-abs(x)));
		scene=lay(scene,p*.64,(1.0-smoothstep(-aa,aa,pyramid))*smoothstep(-.60,-.52,y));
		float tail=.09-1.00*smoothstep(.18,.62,t);
		float paper=band(x,.27,aa)*smoothstep(tail-aa,tail+aa,y)*(1.0-smoothstep(.30,.38,y));
		scene=lay(scene,p,paper);
		float ink_eye=oval(q-vec2(0,-.28),vec2(.25,.16),aa*2.0);
		scene=lay(scene,d,ink_eye*seal*paper);
	} else if (weave==1) { // Paladin: shield, plunger raised, crest seal at the base.
		float shield=box_at(q-vec2(0,.13),vec2(.61,.50),aa)*(1.0-smoothstep(-aa,aa,.52*k-y-.42));
		scene=lay(scene,gold,shield);
		scene=lay(scene,b,shield*box_at(q-vec2(0,.08),vec2(.50,.47),aa));
		vec2 pl=q-vec2(0,-.25+.43*smoothstep(0.0,.39,t));
		float shaft=bar(pl,vec2(0,.34),vec2(0,-.19),.083,aa);
		float cup=oval(pl+vec2(0,.25),vec2(.32,.19),aa*2.0)*smoothstep(-.38,-.34,pl.y);
		scene=lay(scene,p,shaft+cup);
		scene=lay(scene,d,band(y+.51,.09,aa)*band(k-.48,.12+steam*.17,aa));
		scene=lay(scene,gold,disk(q+vec2(0,.60),.11+.08*seal,aa));
	} else if (weave==2) { // Cistern Oracle: moon rises, water follows, stars connect.
		float moon=disk(q-vec2(.26,.02+.54*smoothstep(0.0,.43,t)),.29,aa);
		scene=lay(scene,p,moon);
		float flood=y+.48-.38*steam+.095*cos(x*6.2-t*6.28);
		scene=lay(scene,d,1.0-smoothstep(-aa,aa,flood));
		scene=lay(scene,p,band(flood,.064,aa));
		float star=disk(q-vec2(-.45,.34),.092,aa)+disk(q-vec2(.04,.51),.067,aa)
			+disk(q-vec2(.61,.17),.085,aa);
		scene=lay(scene,gold,star*(.49+.51*seal)+seal*.72*bar(q,vec2(-.45,.34),vec2(.61,.17),.036,aa));
	} else if (weave==3) { // Royal High Tea: pour → cup fills & steam curls → gold serve stamp.
		float cup=oval(q+vec2(.12,.34),vec2(.44,.31),aa*2.0)*(1.0-smoothstep(-.17,-.10,y));
		float handle=band(length(q-vec2(.35,-.28))-.18,.055,aa);
		scene=lay(scene,b,cup+handle+oval(q+vec2(.08,.65),vec2(.59,.067),aa*1.5));
		scene=lay(scene,d,cup*band(y+.42,.044,aa));
		vec2 tpot=q-vec2(.35,.39);
		float pot=oval(tpot,vec2(.38,.22),aa*2.0)+oval(tpot-vec2(0,.25),vec2(.089,.078),aa*2.0);
		pot+=bar(tpot,vec2(-.27,-.01),vec2(-.56,-.13),.079,aa);
		scene=lay(scene,gold,pot);
		float pour=smoothstep(.015,.10,t)*(1.0-smoothstep(.33,.41,t));
		float stream=bar(q,vec2(-.21,.27),vec2(-.18,-.16),.063,aa);
		scene=lay(scene,gold,stream*pour);
		float fill=-.59+.30*steam;
		scene=lay(scene,gold,cup*(1.0-smoothstep(fill-aa,fill+aa,y)));
		scene=lay(scene,p,cup*band(y-fill,.040,aa));
		float vapor=band(x+.20+.144*sin(y*13.0-t*6.28),.09,aa)
			+band(x-.11+.11*sin(y*13.0+t*6.28),.083,aa);
		scene=lay(scene,b,vapor*smoothstep(-.18,-.10,y)*(1.0-smoothstep(.05,.19+steam*.30,y))*steam*(1.0-pot)*(1.0-.24*pour));
		vec2 mark=q-vec2(-.48,.48);
		float crest=disk(mark,.25,aa)*seal;
		scene=lay(scene,gold,crest);
		scene=lay(scene,b*.48,crest*(band(mark.x,.041,aa)+band(mark.y,.041,aa)));
	} else { // Lord of the Rolls: curtain opens, throne rises, final paper crown.
		float door=.16+.60*smoothstep(.10,.48,t);
		float curtain=smoothstep(door-aa,door+aa,k+.24*y);
		scene=lay(scene,b,curtain);
		scene=lay(scene,p,band(k+.24*y-door,.060,aa));
		vec2 raised=q-vec2(0,-.43+.31*steam);
		float roll=box_at(raised,vec2(.35,.24),aa)+oval(raised-vec2(0,.21),vec2(.35,.095),aa*2.0);
		scene=lay(scene,p,roll);
		scene=lay(scene,b*.50,oval(raised-vec2(0,.22),vec2(.145,.051),aa*2.0));
		float crown=box_at(q-vec2(0,.38),vec2(.34,.10),aa)
			+box_at(vec2(k-.23,y-.49),vec2(.075,.12),aa)+disk(q-vec2(0,.58),.12,aa);
		scene=lay(scene,gold,crown*(.28+.72*seal));
	}
	ink=lay(ink,scene,inside);
	return lay(ink,gold,band(y+.78,.053,aa)*band(k,.93,aa));
}

void fragment() {
	float angle=atan(local_point.x,-local_point.z);
	float h=local_point.y/(2.0*half_height)+.5;
	// One bold print facing front and back; no microscopic all-over repeats.
	// The panel is projected in metres across the torso. Angular UV alone
	// pinches the graphic into a narrow train of ribs on this oval body.
	vec2 q=vec2(local_point.x/.184,(h-.54)/.45);
	float aa=clamp(0.45*(fwidth(q.x)+fwidth(q.y)),.014,.11);
	float now=clock_override>=0.0 ? clock_override : TIME;
	vec3 ink=fabric.rgb;
	if (zone==0) {
		if (rank==0) ink=common_ink(q,h,aa);
		else if (rank==1) ink=uncommon_ink(q,aa);
		else if (rank==2) {
			float t=layers>0 ? fract(now/3.73+.06*float(weave)) : .52;
			if (weave==0 || weave==3) t=.21+.58*(.5-.5*cos(t*6.283));
			ink=rare_ink(q,t,aa);
		} else if (rank==3) {
			float t=layers>0 ? fract(now/3.38) : .74;
			float accent=layers>1 ? smoothstep(.42,.65,t)*(1.0-smoothstep(.88,1.0,t)) : .92;
			ink=legendary_ink(q,t,accent,aa);
		} else {
			float t=layers>0 ? fract(now/3.76) : .79;
			float bloom=layers>1 ? smoothstep(.25,.52,t)*(1.0-smoothstep(.87,1.0,t)) : .86;
			float stamp=layers>2 ? smoothstep(.56,.74,t)*(1.0-smoothstep(.88,1.0,t)) : .86;
			ink=royal_ink(q,t,bloom,stamp,aa);
		}
	} else {
		// Tailored shoulders/cuffs and quiet trousers; isolated visual effects
		// stay on the display area instead of cluttering every moving joint.
		if (zone==1) {
			// Arm endpoints deliberately use positive local Y for the lower hem.
			if (rank>0) ink=lay(ink,dye.rgb,band(h-.89,.13,aa*.52));
			if (rank>1) ink=lay(ink,piping.rgb,band(h-.83,.058,aa*.48));
			if (rank>2) ink=lay(ink,dye.rgb,(1.0-smoothstep(.19,.32,h))*.94);
			if (rank>3) ink=lay(ink,gilt.rgb,band(h-.73,.044,aa*.48));
		} else if (rank>1) {
			float stripe=band(abs(sin(angle))-.79,.10,aa);
			ink=lay(ink,dye.rgb,stripe*(rank==4?.70:.33));
		}
	}
	ALBEDO=ink;
	ROUGHNESS=.81;
	SPECULAR=.29;
}
