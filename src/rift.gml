function DoG_Smooth(_v) {
    var _t=clamp(_v,0,1);
    return _t*_t*(3-2*_t);
}

// Vortex intake opens once. Fractures finish before the head moves.
function DoG_Aperture(_time){
    var _t=clamp(_time/7,0,1);
    return 1-(1-_t)*(1-_t)*(1-_t);
}

function DoG_Mouth(_s,_age){
    var _expand=_s.entry?5:4;
    return DoG_Smooth((_age-(_s.lock-5-_expand))/_expand);
}

function DoG_Gate(_s,_size,_tilt){
    var _x=_s.gx,_y=_s.gy,_age=_s.age,_c=_s.cracks;
    if(_age<_c[0])return;
    if(_s.gateKind=="counter"){
        var _open=DoG_Mouth(_s,_age);
        var _lift=DoG_Smooth((_age-32)/14);
        if(_lift>0)DoG_Rend(_s,_x,_y,_lift,.035+.965*_open,_size,_tilt,1-.22*_open);
        var _peek=DoG_Smooth((_age-_s.lock+7)/6);
        if(_peek>0){
            var _crown=.33*_s.bodyScale;
            draw_sprite_ext(_s.art.antiHead,0,_x,_y,_crown,_crown,_s.dir-90,c_white,.86*_peek);
            draw_sprite_ext(_s.art.antiHeadLit,0,_x,_y,_crown,_crown,_s.dir-90,_s.ice,.66*_peek);
        }
        return;
    }
    var _lead=(_age-_c[0])/(_c[2]-_c[0]);
    var _growth=.19*DoG_Smooth((_age-_c[0]+1)/5)+.61*DoG_Smooth(_lead)+.20*DoG_Smooth((_age-_c[1]+1)/8);
    var _wide=_s.entry;
    var _spread=lerp(.008+.034*_growth,_wide?1:.13,DoG_Mouth(_s,_age));
    DoG_Rend(_s,_x,_y,_growth,_spread,_size,_tilt,1);
    var _i=_age<_c[1]?0:(_age<_c[2]?1:2);
    var _beat=_age-_c[_i];
    if(_beat>=8)return;
    var _u=_beat/8,_a=1-_u;
    var _scale=.4+.30*_i;
    for(var _j=0;_j<12;_j++){
        var _v=_tilt+137.5*_j,_d=(21+_u*(63+_j*4))*_scale;
        draw_sprite_ext(_s.art.streak,0,_x+lengthdir_x(_d,_v),_y+lengthdir_y(_d,_v),
            .33,.42*_scale,_v-90,_j mod 2?_s.ice:_s.pink,_a);
    }
    draw_sprite_ext(_s.art.flare,0,_x,_y,1.78*_scale*_a,2.8*_scale*_a,_tilt,_s.ice,_a);
}

function DoG_Sky(_s) {
    var _w=display_get_gui_width()/GUI_SCALE,_h=display_get_gui_height()/GUI_SCALE;
    var _x=CAMERA_X,_y=CAMERA_Y;
    var _t=_s.clock;
    var _late=_s.phase==2;
    var _density=_late?.52:.38;
    var _base=_late?merge_color(_s.plum,make_color_rgb(4,16,39),_s.star):_s.navy;
    if(!_late && _s.mode=="hunt"){
        var _pursuit=DoG_Smooth(_s.age/30)*(1-DoG_Smooth((_s.age-296)/30));
        _base=merge_color(_s.navy,_s.plum,_pursuit);
        _density+=.07*_pursuit;
    }
    if(!_late && _s.mode=="drift"){
        var _cool=DoG_Smooth(_s.age/34);
        if(_s.afterWall)_density=lerp(.67,_density,_cool);
        _base=merge_color(_s.navy,make_color_rgb(10,54,87),_cool*(1-DoG_Smooth((_s.age-205)/35)));
    }
    if(_s.mode=="unseal"){
        var _c=_s.intro;
        // Keep the native daylight for the throw, spin and ignition.
        // Introduce the sky only once the camera starts climbing.
        if(_s.age<=_c.lift)return;
        if(_s.age<_c.pass)_density=.56*DoG_Smooth((_s.age-_c.lift)/(_c.pass-_c.lift));
        else if(_s.age<_c.reverse)_density=.82*(1-DoG_Smooth((_s.age-_c.returnAt)/(_c.landed-_c.returnAt)));
        else _density=.82;
        if(_density<=0)return;
    }
    if(!is_undefined(_s.tear)){
        var _phase=1-DoG_Smooth((_s.tear.age-_s.lock-19)/41);
        _density+=.26*_phase;
        _base=merge_color(_base,_s.abyss,.62*_phase);
    }else if(_s.mode=="vanish")_density=lerp(.67,.78,DoG_Smooth(_s.age/64));
    else if(_s.mode=="gate")_density+=.26*DoG_Smooth(_s.age/_s.lock);
    else if(_s.mode=="rush")_density+=(_s.entry?.44:.26)*(1-DoG_Smooth(_s.distance/_s.dashLength));
    if(_s.mode=="bank" || _s.mode=="sink")_density+=.16*(_late || _s.mode=="sink"?1:DoG_Smooth(_s.age/36));
    if(_s.mode=="shift"){
        _density=.54+.31*DoG_Smooth(_s.age/52)-.27*DoG_Smooth((_s.age-235)/85);
        _base=merge_color(_s.abyss,_s.plum,DoG_Smooth((_s.age-210)/104));
    }
    if(_s.gateKind=="chain" && _s.stage=="crisis"){
        var _void=0;
        if(_s.mode=="sink")_void=DoG_Smooth(1-(_s.endAt+_s.length-_s.distance)/970);
        if(_s.mode=="gate" || _s.mode=="rush" || _s.mode=="slip")_void=1;
        if(_s.mode=="hunt")_void=1-DoG_Smooth(_s.age/38);
        _density=lerp(_density,.73+.06*dsin(_s.clock*1.55),_void);
        _base=merge_color(_base,make_color_rgb(33,4,59),_void);
    }
    if(_s.mode=="beams" || _s.mode=="circle")_density=lerp(_density,.67,DoG_Smooth(_s.orbitTime/45));
    if(_s.mode=="death"){
        var _since=_s.age-_s.detonate;
        _density=(.52+.37*DoG_Smooth(_s.age/42)+.06*DoG_Smooth((_since+38)/38))*(1-DoG_Smooth(_since/72));
    }
    draw_set_alpha(_density);draw_set_color(_base);
    draw_rectangle(_x-20,_y-20,_x+_w+20,_y+_h+20,false);
    var _atmo=_density*_density;
    var _panX=_s.mode=="death"?_s.panX:0,_panY=_s.mode=="death"?_s.panY:0;
    var _prev=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    for(var _i=0;_i<6;_i++){
        var _x0=_x+_w*(.46+.46*dcos(71*_i+_t*.043))+.36*_panX;
        var _y0=_y+_h*(.42+.43*dsin(53*_i-_t*.035))+.36*_panY;
        draw_sprite_ext(_s.art.glow,0,_x0,_y0,3.8,1.23,-27+8*_i,
            _i mod 3==0?_s.ocean:(_s.star>.55?_s.navy:_s.violet),_atmo*.38);
    }
    for(var _i=0;_i<127;_i++){
        var _z=(_i mod 3)+1;
        var _xx=round(_x+frac(.31+_i*.61803399-(_x*.11+_t*.04-_panX*.24)*_z/_w)*_w);
        var _yy=round(_y+frac(.58+_i*.41773+dsin(_i*74)*.39-(_y*.082-_t*.016-_panY*.24)*_z/_h)*_h);
        var _l=.6+.39*dsin(_i*165+_t*(1.1+_z*.4));
        var _c=_i mod 4==0?(_s.star>.55?_s.aqua:_s.pink):(_i mod 2?_s.cyan:_s.ice);
        if(_i mod 7==0)draw_sprite_ext(_s.art.spark,0,_xx,_yy,.13*_z,.13*_z,0,_c,_l*_density);
        else {draw_set_alpha(_l*_density);draw_set_color(_c);draw_point(_xx,_yy);}
    }
    gpu_set_blendmode_ext_sepalpha(_prev[0],_prev[1],_prev[2],_prev[3]);
}

// A small offshoot can grow only from a completed corner. All light
// follows the advancing tip, leaving a dim stable fracture behind.
function DoG_SplinterLine(_s,_x,_y,_angle,_side,_scale,_time,_tone,_a){
    for(var _k=0;_k<3;_k++){
        var _u=DoG_Smooth(_time-_k);
        if(_u<=0)break;
        var _dir=_angle+_side*(_k==1?69:33);
        var _len=(14-2*_k)*_u*_scale;
        var _xx=_x+lengthdir_x(_len,_dir),_yy=_y+lengthdir_y(_len,_dir);
        DoG_Line(_x,_y,_xx,_yy,1,_tone,(.62-.14*_k)*_a);
        if(_u<1)draw_sprite_ext(_s.art.flare,0,_xx,_yy,.21,.21,_dir,_s.ice,.70*_a);
        _x=_xx;_y=_yy;
    }
}

// A branch starts only when the propagating fault reaches its junction.
// The unbroken part of the branch keeps the same bends for the entire shot.
function DoG_Branch(_s,_x,_y,_i,_side,_scale,_tilt,_growth,_power){
    var _root=_side<0?(_i==2 || _i==5 || _i==7 || _i==10):(_i==4 || _i==8 || _i==11 || _i==13);
    if(!_root)return;
    var _start=.19+.081*abs(_i-7)+(_side>0?.035:0);
    var _time=(_growth-_start)*15;
    var _intro=_s.mode=="unseal";
    if(_intro){
        var _c=_s.intro;
        // Lead with the inner left crack. The last tip reaches the far
        // right bank only after both ends of the central split are visible.
        var _delay=abs(_i-7)*(_c.outerFork-_c.fork)/6;
        if(_i>7 && _i!=13)_delay+=5;
        var _duration=(_c.fracture-_c.outerFork)/6;
        _time=(_s.age-_c.fork-_delay)/_duration;
    }
    if(_time<=0)return;
    var _tone=_side<0?_s.aqua:_s.lilac;
    var _n=abs(_i-7)<3?5:4;
    var _angle=(_side<0?180:0)+_tilt*.55-_side*(_i-7)*6.1;
    for(var _j=0;_j<_n;_j++){
        var _progress=DoG_Smooth(_time-_j);
        if(_progress<=0)break;
        var _a=_angle+(_j mod 2==0?1:-1)*(24+11*dcos(_i*77+_j*151));
        var _d=(19+5*dsin(_i*71+_j*91))*_scale*_progress;
        var _bx=_x+lengthdir_x(_d,_a),_by=_y+lengthdir_y(_d,_a);
        var _weight=1-.72*_j/_n;
        DoG_Line(_x,_y,_bx,_by,2.8*_weight,_s.navy,.65*_power);
        if(_intro)DoG_Line(_x,_y,_bx,_by,3.6*_weight,_tone,.14*_power);
        var _width=_intro?1.58:1.2;
        DoG_Line(_x,_y,_bx,_by,_width*_weight,merge_color(_tone,_s.ice,.44),_power*(.38+.47*_weight));
        if(_time<_j+1.45){
            var _tip=_intro?.47*(1-DoG_Smooth((_time-_j-1)/.45)):.38;
            draw_sprite_ext(_s.art.flare,0,_bx,_by,_tip,_tip,_a,_s.ice,_power);
        }
        if(_intro && _j==1 && _time>2 && _i!=2 && _i!=13){
            var _fade=1-DoG_Smooth((_s.age-_c.widen)/(_c.full-_c.widen));
            DoG_SplinterLine(_s,_bx,_by,_angle,_i<7?-_side:_side,_scale,(_time-2)*.89,_tone,_fade*_power);
        }
        _x=_bx;_y=_by;
    }
}

function DoG_Rend(_s,_x,_y,_growth,_open,_scale,_tilt,_power){
    var _art=_s.art,_sn=dsin(_tilt),_cs=dcos(_tilt);
    var _zig=[11,3,9,-5,4,-10,-3,0,-9,5,-5,6,-9,-2,-14];
    var _vpos=[-100,-85,-71,-56,-46,-27,-13,0,11,29,39,59,69,83,100];
    var _width=[0,14,20,31,42,49,58,63,57,55,44,32,19,11,0];
    var _charge=DoG_Smooth((_open-.05)/.85);
    var _impact=_s.entry && _s.clock>=_s.intro.widen && _s.clock<_s.intro.full+21;
    var _delta=_impact?_s.clock-_s.intro.full:0;
    var _snap=_impact?clamp((_open-.184)/.816,0,1):0;
    var _intro=_s.mode=="unseal";
    if(_intro){
        var _c=_s.intro;
        var _split=DoG_Smooth((_s.age-_c.fork)/(_c.fracture-_c.fork));
        var _surge=clamp((_s.age-_c.outerFork)/(_c.fracture-_c.outerFork),0,1);
    }
    var _floor=merge_color(_s.navy,_s.ocean,.37+.11*dsin(_s.clock*3));
    if(_charge>0)DoG_Bloom(_art,_x,_y,2.2*_scale,_s.violet,.26*_charge*_power);
    for(var _side=-1;_side<=1;_side+=2){
        var _tone=_side<0?_s.cyan:_s.lilac;
        if(_intro)_tone=merge_color(_s.ice,_tone,.14+.86*_split);
        var _lx=0,_ly=0,_mx=0,_my=0;
        for(var _i=0;_i<15;_i++){
            var _f=_i-7,_u=_zig[_i]*_scale,_v=_vpos[_i]*_scale;
            var _midX=_x+_cs*_u+_sn*_v,_midY=_y-_sn*_u+_cs*_v;
            var _local=_open;
            if(_impact){
                // The central teeth part first. Both pointed ends catch up
                // on the launch tick, then the true aperture stays at 100%.
                _local+=.816*_snap*(1-_snap)*(.81-1.54*abs(_f)/7);
            }
            var _fold=_local*(1-(1-_local)*(.48*abs(_f)/7+.16*dsin(_i*61+_side*48)));
            var _push=_side*_width[_i]*_scale*_fold*(1+.09*dsin(_i*112+_side*39));
            var _rx=_midX+_cs*_push,_ry=_midY-_sn*_push;
            var _distance=max(abs(_f),abs(_f-1));
            var _progress=DoG_Smooth((_intro?7:8)*_growth-_distance+1);
            if(_i>0 && _progress>0){
                var _x0=_lx,_y0=_ly,_x1=_rx,_y1=_ry;
                if(_f<=0){
                    _x0=lerp(_rx,_lx,_progress);_y0=lerp(_ry,_ly,_progress);
                }else{
                    _x1=lerp(_lx,_rx,_progress);_y1=lerp(_ly,_ry,_progress);
                }
                var _light=.50+.50*dcos(47*_i-_s.clock*4.2);
                if(_open>.035){
                    draw_set_alpha(_power);draw_set_color(_floor);
                    draw_triangle(_mx,_my,_midX,_midY,_rx,_ry,false);
                    draw_triangle(_mx,_my,_lx,_ly,_rx,_ry,false);
                    var _depth=.61+.16*dsin(119*_i+_side*71);
                    draw_set_color(_tone);draw_set_alpha(_power*(.13+.22*_light)*_charge);
                    draw_triangle(_lx,_ly,_rx,_ry,lerp(_midX,_rx,_depth),lerp(_midY,_ry,_depth),false);
                    var _z=(5+(_i*7 mod 11))*_charge*_side*_scale;
                    var _tipX=(_rx+_lx)*.5+_cs*_z,_tipY=(_ry+_ly)*.5-_sn*_z;
                    draw_set_alpha(_power*_charge*(.31+.19*_light));
                    draw_triangle(_lx,_ly,_rx,_ry,_tipX,_tipY,false);
                    DoG_Line(_x0,_y0,_tipX,_tipY,1.0,_tone,.78*_power*_charge);
                    DoG_Line(lerp(_mx,_lx,.84),lerp(_my,_ly,.84),lerp(_midX,_rx,.84),
                        lerp(_midY,_ry,.84),1.18,_tone,_power*_charge*(.36+.39*_light));
                }
                var _thickness=_scale;
                if(_intro)_thickness*=.57+.43*_split;
                DoG_Line(_x0,_y0,_x1,_y1,9*_thickness,_tone,.18*_power);
                DoG_Line(_x0,_y0,_x1,_y1,3.2*_thickness,_tone,.94*_power);
                DoG_Line(_x0,_y0,_x1,_y1,1.35*_thickness,_s.ice,_power*(.71+.29*_light));
                if(_intro && _side==1 && _progress<1){
                    var _tx=_f<=0?_x0:_x1,_ty=_f<=0?_y0:_y1;
                    draw_sprite_ext(_art.spark,0,_tx,_ty,.27,.27,_tilt,_s.aqua,.54);
                    draw_sprite_ext(_art.flare,0,_tx,_ty,.52,.52,_tilt,_s.ice,.94);
                }
                if(_intro && _surge>0 && _surge<1){
                    var _intensity=1-DoG_Smooth(abs(_distance-8*(1-_surge))*.55);
                    DoG_Line(_x0,_y0,_x1,_y1,5*_scale,_tone,.24*_intensity);
                    DoG_Line(_x0,_y0,_x1,_y1,1.8*_scale,c_white,.82*_intensity);
                    // A single traveling reflection runs back down each arm.
                    // Its two fronts meet just as the banks start to part.
                    var _along=7*_surge+_distance-7;
                    if(_side==1 && _along>=0 && _along<1){
                        if(_f>0)_along=1-_along;
                        var _px=lerp(_x0,_x1,_along),_py=lerp(_y0,_y1,_along);
                        var _fade=DoG_Smooth(_surge/.12);
                        DoG_Bloom(_art,_px,_py,.61,_f>0?_s.cyan:_s.violet,.53*_fade);
                        draw_sprite_ext(_art.flare,0,_px,_py,.74,.56,_tilt,_s.ice,_fade);
                    }
                }
                if(_progress==1)DoG_Branch(_s,_rx,_ry,_i,_side,_scale,_tilt,_growth,_power);
                if(_impact)DoG_TornEdge(_s,_rx,_ry,_i,_side,_tilt,_tone,_delta);
            }
            _mx=_midX;_my=_midY;_lx=_rx;_ly=_ry;
        }
    }
    if(_charge<=0)return;
    // Light follows the banks and tips, leaving a clear dark opening.
    var _blend=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    for(var _i=-1;_i<=1;_i+=2){
        var _p=_i*68*_scale,_tx=_x+_sn*_p,_ty=_y+_cs*_p;
        var _color=_i==1?_s.cyan:_s.lilac;
        draw_sprite_ext(_art.glow,0,_tx,_ty,.78*_open,.39,_tilt,_color,.65*_power*_charge);
        draw_sprite_ext(_art.streak,0,_tx,_ty,1.12,.77*_open,_tilt+65,_color,.46*_power*_charge);
    }
    draw_sprite_ext(_art.spiral,0,_x,_y,.56*_open*_scale,.73*_scale,_tilt,_s.ocean,.31*_power*_charge);
    gpu_set_blendmode_ext_sepalpha(_blend[0],_blend[1],_blend[2],_blend[3]);
}

function DoG_Vortex(_s,_x,_y,_power,_alpha){
    if(_power<=0)return;
    var _art=_s.art;
    var _spin=4.4*_s.clock;
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(_art.voidSpiral,0,_x,_y,.54*_power,.43*_power,_spin*.62,_s.cyan,.31*_alpha);
    draw_sprite_ext(_art.voidSpiral,0,_x,_y,.43*_power,.34*_power,_spin*.62+140,_s.pink,.44*_alpha);
    for(var _k=0;_k<3;_k++){
        var _c=_k==1?_s.pink:(_k==2?_s.cyan:_s.lilac);
        var _lx=_x,_ly=_y;
        for(var _j=1;_j<=39;_j++){
            var _f=_j/39;
            var _a=_spin+120*_k-520*_f;
            var _r=(96+7*dsin(_a*3+_s.clock*2))*_f*_power;
            var _px=_x+lengthdir_x(_r,_a),_py=_y+lengthdir_y(_r*.81,_a);
            var _opacity=_alpha*(.64+.25*dsin(180*_f));
            DoG_Line(_lx,_ly,_px,_py,7,_c,.28*_opacity);
            DoG_Line(_lx,_ly,_px,_py,2,_c,_opacity);
            _lx=_px;_ly=_py;
        }
    }
    draw_sprite_ext(_art.flash,0,_x,_y,.67*_power,.55*_power,_spin*.22,_s.ice,.81*_alpha);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

function DoG_Between(_s){
    var _t=_s.age,_power=1-DoG_Smooth(_t/14);
    if(_power>0){
        DoG_Portal(_s,_s.sx,_s.sy,1,_power);
        // BrightFlash has opaque black corners, just like the other glow maps.
        var _blend=gpu_get_blendmode_ext_sepalpha();
        gpu_set_blendmode(bm_add);
        draw_sprite_ext(_s.art.flash,0,_s.sx,_s.sy,1.83,.4,0,_s.ice,_power*.76);
        gpu_set_blendmode_ext_sepalpha(_blend[0],_blend[1],_blend[2],_blend[3]);
    }
    DoG_StellarVeil(_s);
    var _u=DoG_Smooth((_t-_s.shiftStart+18)/85);
    DoG_CleaveSky(_s);
    var _cx=CAMERA_X+display_get_gui_width()/GUI_SCALE/2;
    var _cy=CAMERA_Y+display_get_gui_height()/GUI_SCALE/2;
    var _prev=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    for(var _i=0;_i<69;_i++){
        var _a=137.51*_i+_t*.37,_p=frac(_i*.71+_t*.006);
        var _r=14+_p*_p*359;
        draw_sprite_ext(_s.art.streak,0,_cx+lengthdir_x(_r,_a),_cy+lengthdir_y(_r,_a),
            .18,.04+_p*_p*.54*_u,_a-90,_i mod 2?_s.cyan:_s.pink,_p*_u);
    }
    gpu_set_blendmode_ext_sepalpha(_prev[0],_prev[1],_prev[2],_prev[3]);
}
