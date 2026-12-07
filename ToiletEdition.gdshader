// Opaque low-poly porcelain. UV wraps the real fixture; UV2.x tells the
// cistern apart from the front/sides of the bowl. All movement stays in ink.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 bisque : source_color = vec4(.71,.79,.72,1.);
uniform vec4 ink : source_color = vec4(.38,.57,.54,1.);
uniform vec4 gild : source_color = vec4(.89,.75,.51,1.);
uniform int motif = 0;
uniform int rarity : hint_range(0,4) = 0;
uniform int motion_layers : hint_range(0,4) = 0;

float fill(float d,float aa) { return 1.-smoothstep(-aa,aa,d); }
float line(float d,float width,float aa) { return fill(abs(d)-width,aa); }
float band(float q,float lo,float hi,float aa) {
	return fill(max(lo-q,q-hi),aa);
}
float ellipse(vec2 p,vec2 r,float aa) {
	return fill((length(p/r)-1.)*min(r.x,r.y),aa);
}
float box(vec2 p,vec2 r,float aa) { return fill(max(abs(p.x)-r.x,abs(p.y)-r.y),aa); }
vec2 spin(vec2 p,float angle) {
	float s=sin(angle); float c=cos(angle);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
float toward(vec2 p,vec2 a,vec2 b) {
	vec2 v=b-a;
	return length(p-(a+v*clamp(dot(p-a,v)/dot(v,v),0.,1.)));
}
vec3 paint(vec3 raw,float w,vec3 pigment) { return mix(raw,pigment,clamp(w,0.,1.)); }
float spark(float v) { return smoothstep(.50,.98,.5+.5*cos(v)); }
float rhombus(vec2 p,float w,float h,float aa) {
	return fill((abs(p.x)/w+abs(p.y)/h-1.)*min(w,h),aa);
}
float heart(vec2 p,float aa) {
	p.x=abs(p.x);
	return max(ellipse(p-vec2(.096,.063),vec2(.129,.116),aa),rhombus(p+vec2(0.,.034),.208,.232,aa));
}
float leaf(vec2 p,vec2 radii,float angle,float aa) {
	return ellipse(spin(p,angle),radii,aa);
}
float rest(float t,float open,float ready,float close,float shut) {
	return smoothstep(open,ready,t)*(1.-smoothstep(close,shut,t));
}
float framed(vec2 p,vec2 r,float w,float aa) {
	return box(p,r,aa)*(1.-box(p,r-vec2(w),aa));
}

// COMMON: mass-produced, two tones and one transfer or paint stroke.
// Lower bowl body deliberately doesn't repeat what's on the tank.
vec3 factory(vec2 uv,vec2 p,bool tank,float aa) {
	float mark=0.;
	float spare=0.;
	if(motif==2) { // small checker belt on the removable cassette
		float check=mod(floor(uv.x*16.)+floor(uv.y*17.),2.);
		mark=band(uv.y,tank?.62:.31,tank?.73:.525,aa)*mix(.15,1.,check);
	} else if(motif==1) { // dipped strip of quarry chips, not an all-over busy texture
		vec2 cell=vec2(uv.x*14.,uv.y*14.);
		vec2 q=fract(cell)-.50;
		float chip=rhombus(spin(q,.65*mod(floor(cell.x),3.)),.22,.15,aa*2.7);
		mark=band(uv.y,.10,.27,aa)*chip*.72;
		spare=band(uv.y,0.,.093,aa)*.29;
	} else if(motif==14) { // twin racing stripe, a single readable accent
		float x=fract(uv.x*2.+.018)-.5;
		mark=max(line(x+.087,.031,aa),line(x-.087,.031,aa))*(tank?1.:.36);
	} else { // a single, wide Cabana/coral stripe
		mark=tank?line(p.x,.18,aa):line(uv.y-.705,.061,aa)*.81;
	}
	return paint(paint(bisque.rgb,spare,gild.rgb),mark,ink.rgb);
}

// UNCOMMON: hand-made suite, one coherent, framed ceramic print across the
// whole cast. The image never slides. Only a restrained glint catches it.
vec3 studio(vec2 uv,vec2 p,bool tank,float aa,float t) {
	float a=0.; float b=0.;
	float u=uv.x; float v=uv.y;
	float x=u*TAU;
	float border=max(line(v-.165,.020,aa),line(v-.824,.017,aa));
	if(motif==5) { // terracotta sunrise, broad cream panels and reeds
		vec2 c=vec2(p.x,(v-.39)*1.42);
		float ray=atan(c.y,c.x);
		float r=length(c);
		a=max(ellipse(c,vec2(.241,.241),aa),max(line(r-.374,.031,aa),line(r-.474,.021,aa)));
		a=max(a,line(sin(ray*7.),.109,aa*2.)*band(r,.465,.58,aa));
		a*=smoothstep(-.032,.008,c.y);
		a=max(a,line(v-.389,.031,aa)*line(p.x,.60,aa));
		b=border+band(v,.07,.25,aa)*.36;
		if(!tank) {
			a=max(line(v-.689,.025,aa),line(v-.728,.017,aa))+
				line(cos(x*8.),.20,aa*2.)*band(v,.497,.681,aa)*.85;
		}
	} else if(motif==3) { // Delft blue dipped scallops
		float row=floor(v*2.35);
		vec2 c=vec2((fract(u*8.+row*.50)-.5)*1.90,fract(v*2.35)-.13);
		float arch=length(vec2(c.x*.89,c.y));
		a=max(line(arch-.63,.064,aa*1.3),line(arch-.418,.052,aa*1.3))*smoothstep(-.03,.14,c.y);
		b=max(border,ellipse(c-vec2(0.,.30),vec2(.11,.095),aa));
	} else if(motif==2) { // baked carmine/cream checker, not a car silhouette
		float j=u*16.; float k=v*7.;
		a=mod(floor(j)+floor(k),2.)*band(v,.244,.68,aa);
		b=max(border,max(line(v-.222,.018,aa),line(v-.719,.020,aa)));
	} else if(motif==24) { // swimming-duck print as a still transfer
		vec2 c=vec2(p.x,(v-.47)*1.35);
		a=max(ellipse(c-vec2(-.064,-.054),vec2(.345,.169),aa),
			ellipse(c-vec2(.166,.164),vec2(.143,.130),aa));
		b=max(rhombus(c-vec2(.329,.141),.100,.062,aa),ellipse(c-vec2(.207,.200),vec2(.029,.031),aa));
		b=max(b,border);
		if(!tank) a=line(v-.640-.025*sin(x*6.),.052,aa);
	} else { // hand-twisted strip on soda porcelain and diner ware
		float ribbon=.453+.160*sin(x*4.);
		a=max(line(v-ribbon,.069,aa),line(v-(.705-.055*cos(x*4.)),.034,aa));
		b=border+line(v-ribbon-.096,.027,aa);
	}
	vec3 glazed=paint(paint(bisque.rgb,b,gild.rgb),a,ink.rgb);
	float glint=motion_layers>0 ?.5+.5*cos(x*2.-t*.44):0.;
	return paint(glazed,pow(glint,5.)*.12*max(a,b),vec3(.98,.90,.70));
}

// RARE: one event with an obvious direction and a local physical response.
// E.g. the koi moves, then actually leaves a wake. No generic scanline.
vec3 feature(vec2 uv,vec2 p,bool tank,float aa,float t) {
	float u=uv.x; float v=uv.y; float x=u*TAU;
	float a=0.; float b=0.; float c=0.;
	if(motif==15) { // broad persimmon koi swims along a single-stroke pond band
		float shift=.244*sin(t*.96);
		vec2 q=(p-vec2(shift,.09+.057*sin(t*1.12)))*.82;
		if(cos(t*.96)<0.) q.x=-q.x;
		q=spin(q,-.07*sin(t*1.83));
		float body=ellipse(q,vec2(.273,.151),aa);
		float tail_a=leaf(q-vec2(-.249,.076+.05*sin(t*4.1)),vec2(.175,.063),.66,aa);
		float tail_b=leaf(q-vec2(-.263,-.076+.05*sin(t*4.1)),vec2(.158,.066),-.62,aa);
		float fin=leaf(q-vec2(-.019,-.111),vec2(.158,.073),.51,aa);
		float fish=max(max(max(tail_a,tail_b),body),fin);
		float dark_line=ellipse(q,vec2(.304,.181),aa)*.72;
		body=max(body,ellipse(q+vec2(.01,.009),vec2(.282,.152),aa));
		float patches=max(ellipse(q-vec2(-.123,.021),vec2(.096,.161),aa),
			ellipse(q-vec2(.155,-.028),vec2(.080,.106),aa))*body;
		float eye=ellipse(q-vec2(.201,.052),vec2(.027,.034),aa*.75);
		float wake=line(length(vec2((q.x+.42)*1.14,q.y*1.65))-.24,.023,aa)*
			band(q.x,-.655,-.294,aa)*(.62+.33*cos(t*2.8));
		float stripes=max(line(v-.169-.027*sin(x*6.),.022,aa),line(v-.825-.017*sin(x*6.),.013,aa));
		if(!tank) {
			stripes=max(line(v-.681-.090*sin(x*4.-t*.91),.039,aa),line(v-.509-.052*sin(x*4.-t*.91),.022,aa));
			fish*=.24; patches*=.24; dark_line*=.18; wake*=.34; eye*=.18;
		}
		vec3 pond=paint(bisque.rgb,max(stripes*.69,wake*.82),gild.rgb);
		pond=paint(pond,dark_line,bisque.rgb*.49);
		pond=paint(pond,fish,ink.rgb);
		pond=paint(pond,patches,gild.rgb);
		return paint(pond,eye,bisque.rgb*.23);
	} else if(motif==7) { // a droplet hits the glaze and leaves a widening ring
		float tau=fract(.315+.221*t);
		float h=.491-.660*smoothstep(.06,.61,tau);
		vec2 q=p-vec2(.06,h);
		float droplet=max(ellipse(q+vec2(0.,.050),vec2(.101,.133),aa),
			rhombus(q-vec2(0.,.071),.086,.159,aa));
		a=droplet*(1.-smoothstep(.53,.66,tau));
		a=max(a,ellipse(p+vec2(.183,.112),vec2(.055,.083),aa)*.50);
		float ripple=length(vec2(p.x*1.22,(p.y+.272)*2.5));
		b=line(ripple-(.202+.49*smoothstep(.58,.97,tau)),.035,aa)*(.31+.69*rest(tau,.51,.65,.84,.999));
		b=max(b,line(v-.152,.018,aa));
		if(!tank) a=max(a,line(v-.655-.09*sin(x*4.-t*.77),.085,aa)*.62);
	} else if(motif==22) { // one expanding bubble and surfacing foam, never a drum added as geometry
		float tau=fract(.369+t*.211);
		vec2 q=p-vec2(.06,-.38+.85*tau);
		a=line(length(q)-(.143+.095*tau),.065,aa)*(1.-smoothstep(.82,.97,tau));
		b=max(ellipse(q+vec2(.118,-.072),vec2(.032,.049),aa)*.89,
			line(length(p-vec2(.08,.41))-.285,.029,aa)*rest(tau,.76,.84,.93,.999));
	} else if(motif==9) { // Marble: not Lava. One creamy seam gliding through still stone
		float fold=p.x+.58*p.y+.17*sin(p.y*6.+x);
		a=max(line(fold,.060,aa)*.68,line(fold-.24,.031,aa)*.42);
		b=line(fold+.091,.048,aa)*(.31+.69*spark(p.y*3.-t*1.05));
	} else { // candy ribbon / ferry surf. The gathered ridge carries the colour.
		float wave=x*3.-t*1.02;
		float ridge=.505+.150*sin(wave);
		a=line(v-ridge,.087,aa);
		b=line(v-ridge-.106,.028,aa)*(.65+.33*cos(wave));
		if(motif==6) {
			b=max(b,ellipse(vec2(fract(u*6.-t*.11)-.5,(v-ridge-.098)*3.1),vec2(.11,.12),aa*1.5));
			c=line(v-.252-.053*sin(wave),.038,aa);
		} else {
			b=max(b,line(v-(.47-.135*sin(wave)),.041,aa)*(1.-a*.58*(.5+.5*cos(wave))));
		}
	}
	return paint(paint(paint(bisque.rgb,c,ink.rgb*.56),a,ink.rgb),b,gild.rgb);
}

float lava_x(float y) {
	if(y<-.25) return mix(.25,-.183,smoothstep(-.79,-.25,y));
	if(y<.24) return mix(-.183,.169,smoothstep(-.25,.24,y));
	return mix(.169,-.203,smoothstep(.24,.81,y));
}
// LEGENDARY: a prominent die-cut motif and a paired motion effect that lands
// on it rather than blanketing random geometry. Opaque pigment, never emission.
vec3 scene(vec2 uv,vec2 p,bool tank,float aa,float t) {
	float u=uv.x; float v=uv.y; float x=u*TAU;
	float a=0.; float b=0.; float d=0.;
	vec3 lacquer=bisque.rgb;
	if(motif==9) { // Lava / Boiler: heat goes down the fracture, then bits break off
		vec2 q=p;
		if(!tank) { q.y*=.76; q.x+=.04; }
		float spine=q.x-lava_x(q.y);
		float fork=toward(q,vec2(-.112,-.024),vec2(-.435,.535));
		float fork2=toward(q,vec2(.149,.170),vec2(.526,.469));
		float cracks=min(abs(spine),min(fork*1.36,fork2*1.58));
		float pulse=spark(q.y*5.8+t*1.65);
		// Dark warm modelling makes the same focal crack visible in a shelf thumbnail.
		lacquer=paint(lacquer,line(cracks,.148,aa*2.)*.79,mix(bisque.rgb,ink.rgb,.37));
		a=line(cracks,.062,aa*.92);
		b=line(cracks,.022,aa*.68)*(.40+.60*pulse);
		float drift=fract(.287+t*.31);
		float y=.35-.68*drift;
		vec2 pop=vec2(lava_x(y)+.298*drift,y+.104*sin(drift*PI));
		vec2 bit=vec2(lava_x(y+.211)-.187*drift,y+.211);
		d=max(rhombus(q-pop,.067-.027*drift,.086-.035*drift,aa*.85),
			rhombus(q-bit,.048,.060,aa*.80)*.86)*(.60+.40*sin(drift*PI));
	} else if(motif==10) { // peacock: coloured eyes open while a quill light climbs
		vec2 q=p-vec2(.03,.045);
		float tilt=.09*sin(t*.89);
		q=spin(q,tilt);
		float vane=leaf(q-vec2(-.093,.103),vec2(.30,.569),-.17,aa)+
			leaf(q-vec2(.249,-.069),vec2(.176,.449),.57,aa)*.69;
		float pupil=.55+.45*smoothstep(-.25,.91,sin(t*1.04));
		float eye=ellipse(q-vec2(-.091,.234),vec2(.198,.239),aa);
		float iris=ellipse(q-vec2(-.094,.235),vec2(.131,.160),aa);
		d=ellipse(q-vec2(-.094,.235),vec2(.083*pupil,.111*pupil),aa);
		lacquer=paint(lacquer,vane*.88,gild.rgb*.67);
		a=max(eye*(1.-iris*.75),line(q.x+.094+.12*q.y,.025,aa)*band(q.y,-.58,.17,aa));
		b=max(iris,rhombus(q-vec2(-.095,-.28+.22*sin(t*1.14)),.051,.102,aa)*vane);
		if(!tank) d*=.5;
	} else if(motif==8) { // northern lights bend; separate falling snow responds below
		float mountain=.25+.140*abs(sin(x*4.+.35))+.052*sin(x*8.);
		lacquer=paint(lacquer,fill(v-mountain,aa)*.60,gild.rgb*.39);
		float curtain=.569+.156*sin(x*2.-t*.64)+.061*cos(x*4.+t*.84);
		a=band(v,curtain-.052,curtain+.077,aa)*(.49+.51*spark(x*9.+t*.81));
		b=band(v,curtain+.061,curtain+.19,aa)*(.52+.40*sin(x*4.+t*.91));
		vec2 flake=vec2(fract(u*8.+v*.16)-.50,fract(v*2.1+t*.34+floor(u*8.)*.27)-.50);
		d=rhombus(flake,.049,.061,aa*1.19)*band(v,.352,.728,aa);
		d=max(d,line(v-mountain-.013,.019,aa)*.75);
	} else if(motif==18) { // each mirror tessera catches the ball's diagonal sweep
		vec2 q=p-vec2(.0,.059);
		float disk=ellipse(q,vec2(.484,.481),aa);
		vec2 grid=q*vec2(12.,11.);
		vec2 cell=floor(grid); vec2 pane=fract(grid)-.5;
		float tile=box(pane,vec2(.42,.42),aa*2.)*disk;
		a=tile*(.44+.56*spark((cell.x-cell.y)*1.44-t*1.76));
		b=tile*(.28+.45*spark((cell.x+cell.y)*1.53+t*1.72));
		d=max(rhombus(q-vec2(.467,.237),.072,.114,aa),rhombus(q-vec2(-.44,-.228),.09,.133,aa))*
			(.42+.58*spark(t*1.21));
		if(!tank) { a=max(a,line(v-.66,.062,aa)*spark(x*5.-t*1.32)); }
	} else { // orbital chart, planet and chasing mint/copper signal
		vec2 q=p-vec2(0.,.06);
		vec2 tilt=spin(q,.44);
		float circle=length(tilt/vec2(.57,.256));
		a=line(circle-1.,.105,aa*2.)+line(circle-.73,.043,aa*1.6)*.59;
		b=max(ellipse(q+vec2(.23,.12),vec2(.174,.188),aa),rhombus(q-vec2(.353,-.25),.038,.073,aa));
		float orbit=t*.81+.76;
		vec2 planet=vec2(.53*cos(orbit),.244*sin(orbit));
		d=ellipse(tilt-planet,vec2(.103,.109),aa);
		float dot_ray=sin(atan(tilt.y/.244,tilt.x/.53)-orbit-.628);
		a=max(a,line(circle-1.,.13,aa*1.66)*line(dot_ray,.252,aa)*.92);
	}
	return paint(paint(paint(lacquer,a,ink.rgb),b,gild.rgb),d,mix(gild.rgb,vec3(1.0,.86,.58),.60));
}

float petal(vec2 p,float angle,float stretch,float thin,float aa) {
	vec2 q=spin(p,angle);
	return ellipse(q-vec2(0.,stretch*.49),vec2(thin,stretch*.63),aa);
}
float plumage(vec2 p,float open,float aa) {
	float mask=petal(p,0.,.496,.143,aa);
	mask=max(mask,petal(p,.28+.54*open,.527,.126,aa));
	mask=max(mask,petal(p,-.28-.54*open,.527,.126,aa));
	mask=max(mask,petal(p,.74+.47*open,.541,.118,aa));
	return max(mask,petal(p,-.74-.47*open,.541,.118,aa));
}
float fortune_card(vec2 q,float aa) { return box(q,vec2(.19,.31),aa); }
// ROYAL FLUSH: practical ornate WC and one short, readable loop with staged
// cause, action and aftermath. Ink remains visible even without animation.
vec3 ceremony(vec2 uv,vec2 p,bool tank,float aa,float t) {
	float u=uv.x; float v=uv.y; float x=u*TAU;
	vec3 gold=vec3(1.,.71,.26);
	vec3 porcelain=bisque.rgb;
	float clock=motion_layers>=4?fract((t+2.56)/8.75):.376;
	float lift=rest(clock,.08,.39,.71,.96);
	float after=rest(clock,.38,.55,.83,.994);
	float a=0.; float b=0.; float shade=0.; float gilt=0.;
	float band_edge=max(line(v-.153,.023,aa),line(v-.841,.023,aa));
	if(motif==12) { // moon clears the rim; flower opens; waves move away and settle
		vec2 flower=p-vec2(-.122,-.252);
		float open=.24+.76*lift;
		float spread=.31+.99*open;
		float large=plumage(flower,open,aa);
		float middle=petal(flower+vec2(.013,-.033),0.,.579,.120,aa*.82);
		float middle_rim=petal(flower+vec2(.013,-.033),0.,.592,.139,aa*.82);
		float inner_left=petal(flower-vec2(.034,-.012),spread*.63,.527,.085,aa*.80);
		float inner_right=petal(flower+vec2(.034,.012),-spread*.63,.527,.085,aa*.80);
		float rim=max(petal(flower-vec2(.034,-.012),spread*.63,.542,.112,aa),
			petal(flower+vec2(.034,.012),-spread*.63,.542,.112,aa));
		float etch=max((rim-max(inner_left,inner_right))*.69,(middle_rim-middle)*.92);
		float channels=line(spin(flower,spread).x,.022,aa)*petal(flower,spread,.488,.043,aa);
		channels=max(channels,line(spin(flower,-spread).x,.022,aa)*petal(flower,-spread,.488,.043,aa));
		float stem=toward(flower,vec2(-.155,-.236),vec2(-.007,-.05));
		vec3 petal_shadow=mix(bisque.rgb,ink.rgb,.28);
		vec3 petal_high=mix(ink.rgb,vec3(1.,.86,.73),.58);
		a=large;
		if(tank) {
			vec2 m=p-vec2(.396,.259+.16*lift);
			float moon=ellipse(m,vec2(.237,.255),aa)*(1.-ellipse(m-vec2(.111,.066),vec2(.180,.202),aa));
			float sprig=leaf(flower-vec2(-.241,-.10),vec2(.172,.057),.40,aa)+
				leaf(flower-vec2(.287,-.085),vec2(.175,.055),-.31,aa);
			b=max(max(sprig,line(stem,.022,aa)*.79),moon);
			gilt=max(rhombus(m-vec2(-.232,.062),.038,.076,aa),rhombus(m-vec2(.20,.12),.029,.045,aa)*
				(.48+.52*spark(t*.98)));
		} else {
			b=large*.047;
		}
		float rings=length(vec2(flower.x,2.1*(flower.y+.116)));
		float tide=.233+.51*smoothstep(.324,.95,clock);
		float ripple=max(line(rings-tide,.033,aa),line(rings-tide-.143,.027,aa)*.71);
		b=max(b,ripple*(.34+.66*after)*(1.-smoothstep(-.028,.092,flower.y)));
		b=max(b,line(v-(.163+.047*sin(x*5.-after*1.64-t*.41)),.021,aa)*.84);
		shade=ellipse(p-vec2(.0,.018),vec2(.665,.629),aa)*.47;
		porcelain=paint(porcelain,max(b*.91,shade*.53),gild.rgb);
		porcelain=paint(porcelain,a,ink.rgb);
		porcelain=paint(porcelain,etch*.74,petal_shadow);
		porcelain=paint(porcelain,max(channels*.82,middle*.78),petal_high);
		return paint(porcelain,max(gilt,line(v-.832,.018,aa)*(.71+.22*after)),gold);
	} else if(motif==11) { // cobalt buds open into a grand rosette with a gilded trace
		vec2 q=p-vec2(0.,.030);
		float theta=atan(q.y,q.x);
		float r=length(q);
		float petals=.327+(.071+.118*lift)*cos(theta*6.+lift*.22);
		float blue=fill(r-petals,aa);
		float core=.149+.056*cos(theta*6.-.26);
		a=blue*.89;
		b=fill(r-core,aa)*.85;
		gilt=max(line(r-petals+.012,.022,aa)*(.48+.52*after),ellipse(q,vec2(.072,.077),aa));
		float sprout_r=.39+.17*after;
		shade=line(r-sprout_r,.021,aa)*(.36+.62*after)+band_edge*.55;
		if(!tank) {
			float scroll=sin(x*4.-after*.92);
			a=max(a,line(v-.63-.082*scroll,.055,aa));
		}
	} else if(motif==13) { // deal from the bottom; turn suits into view; settle the cards
		vec2 left=spin(p-vec2(-.247,.02-.289*(1.-lift)),.35+.18*(1.-lift));
		vec2 right=spin(p-vec2(.271,.02-.317*(1.-lift)),-.39-.22*(1.-lift));
		vec2 middle=spin(p-vec2(.0,.118-.190*(1.-lift)),-.12+.16*lift);
		float lc=fortune_card(left,aa); float rc=fortune_card(right,aa);
		float mc=fortune_card(middle,aa);
		a=max(max(lc,rc),mc);
		float symbols=max(rhombus(left,.117,.163,aa)*lc*(1.-mc),heart(right,.96*aa)*rc*(1.-mc));
		b=max(symbols,heart(middle*vec2(1.86,1.13),aa)*mc);
		shade=max(framed(middle,vec2(.186,.306),.025,aa)*.64,band_edge*.58);
		gilt=max(framed(left,vec2(.19,.31),.019,aa)*(1.-mc),framed(right,vec2(.19,.31),.019,aa)*(1.-mc));
		if(!tank) gilt=max(gilt,rhombus(vec2(fract(u*8.+after*.33)-.5,(v-.604)*1.35),.115,.160,aa));
	} else if(motif==21) { // ticket lengthens across the tank before the stamp lands
		vec2 q=spin(p-vec2(.037,.02),-.21);
		float width=.31+.30*lift;
		a=box(q,vec2(width,.285),aa);
		float perf=line(fract(q.x*9.4+.44)-.50,.12,aa*2.)*line(q.y+.213,.034,aa);
		float stamp=ellipse(q-vec2(.178,.009),vec2(.153,.145),aa)*after;
		b=max(stamp,max(perf,max(line(q.y-.115,.033,aa)*line(q.x+.108,.163,aa),
			line(q.y-.002,.029,aa)*line(q.x+.102,.182,aa))))*a;
		gilt=max(framed(q,vec2(width,.284),.029,aa),rhombus(q-vec2(.18,.013),.078,.088,aa)*stamp);
		if(!tank) a=max(a,line(v-.638-.092*cos(x*3.-after*3.),.069,aa));
	} else { // Crown: jewel rises into its crown; two arcs carry the light out
		vec2 q=p-vec2(.013,.045);
		float rim=.448-abs(q.x);
		float crenel=.251+.077*cos(q.x*28.);
		float outline=fill(max(max(-rim,-q.y-.249),q.y-crenel),aa);
		float notch=rhombus(q-vec2(0.,.056-.129*(1.-lift)),.154,.194,aa);
		a=outline;
		b=notch*outline;
		gilt=max(outline*max(line(q.y+.185,.030,aa),line(q.y-crenel+.026,.028,aa)),
			rhombus(q+vec2(.274,.039),.057,.066,aa)*outline);
		shade=line(length(q)-(.505+.10*after),.025,aa)*(.56+.43*after);
	}
	porcelain=paint(porcelain,max(band_edge*.65,shade*.60),mix(gild.rgb,bisque.rgb,.31));
	porcelain=paint(paint(porcelain,a,ink.rgb),b,gild.rgb);
	return paint(porcelain,clamp(gilt+line(v-.823,.015,aa)*after*.77,0.,1.),gold);
}

void fragment() {
	float aa=clamp(length(fwidth(UV))*.99,.003,.085);
	bool tank=UV2.x>.5;
	float face=UV.x>.5?.034:.020;
	vec2 hero=vec2((fract((UV.x-face)*2.)-.5)*1.79,(UV.y-.505)*1.60);
	float t=motion_layers>0 ? TIME : 0.;
	vec3 pigment=bisque.rgb;
	if(rarity==0) { pigment=factory(UV,hero,tank,aa); }
	else if(rarity==1) { pigment=studio(UV,hero,tank,aa,t); }
	else if(rarity==2) { pigment=feature(UV,hero,tank,aa,t); }
	else if(rarity==3) { pigment=scene(UV,hero,tank,aa,t); }
	else { pigment=ceremony(UV,hero,tank,aa,t); }
	ALBEDO=pigment;
	ROUGHNESS=rarity>=3?.64:.76;
	SPECULAR=.22;
}
