function DoG_GateAim(_s,_p,_dt){
    if(_s.locked)return;
    if(_s.gateKind=="chain"){
        // Read velocity only until the committed final approach.
        var _lastX=_s.lockX,_lastY=_s.lockY;
        var _travel=DoG_PassTime(_s,point_distance(_s.gx,_s.gy,_lastX,_lastY));
        // The exponential target filter adds just under four ticks of
        // latency. Include it and the remaining locked interval once.
        DoG_Predict(_s,_p,_travel+_s.lock-_s.freezeAt+3,87);
        var _f=1-power(.79,_dt);
        _s.lockX=lerp(_lastX,_s.lockX,_f);_s.lockY=lerp(_lastY,_s.lockY,_f);
    }else{
        _s.lockX=_p.x;_s.lockY=_p.y-6;
    }
    if(point_distance(_s.gx,_s.gy,_s.lockX,_s.lockY)>1)
        _s.dir=point_direction(_s.gx,_s.gy,_s.lockX,_s.lockY);
    if(_s.age>=_s.freezeAt){
        if(_s.gateKind=="chain"){
            // A slow frame may have crossed the scheduled lock. Preserve
            // the full final window from the actual direction commitment.
            _s.lock+=_s.age-_s.freezeAt;
            _s.freezeAt=_s.age;
        }
        _s.locked=true;
    }
}

// The gap in the rim and its stream of sparks both point into the dash.
function DoG_GateTell(_s){
    var _t=_s.age,_d=_s.dir;
    var _k=DoG_Smooth((_t-6)/(_s.freezeAt-6));
    var _colour=_s.locked?_s.ice:_s.lilac;
    var _length=clamp(.74*point_distance(_s.gx,_s.gy,_s.lockX,_s.lockY),110,296);
    for(var _i=0;_i<21;_i++){
        var _u=frac(_i*.61+_t*.032);
        var _v=(_i mod 2==1?1:-1)*(19-15*_k)*(.7+.29*dsin(_i*33))*(1-_u);
        var _along=(43+_length*_u)*(.6+.40*_k);
        var _x=_s.gx+lengthdir_x(_along,_d)+lengthdir_x(_v,_d+90);
        var _y=_s.gy+lengthdir_y(_along,_d)+lengthdir_y(_v,_d+90);
        var _p=(.34+.60*_k)*dsin(180*_u)*DoG_Smooth(_t/16);
        draw_sprite_ext(_s.art.plume,0,_x,_y,.13+.16*_k,.20,_d,_colour,.64*_p);
        if(_i mod 3==0)draw_sprite_ext(_s.art.flare,0,_x,_y,.36,.29,_d,c_white,_p);
    }
    if(_s.locked){
        var _x=_s.gx+lengthdir_x(61,_d),_y=_s.gy+lengthdir_y(61,_d);
        draw_sprite_ext(_s.art.flare,0,_x,_y,.89,1.91,_d-90,_s.aqua,1-DoG_Smooth((_t-_s.freezeAt)/10));
    }
}

// Double-ended slices cross the original gate. The short cuts are
// decoration only. A single bright knot runs down each main blade.
function DoG_Fracture(_s){
    var _cut=_s.tear,_t=_cut.age,_out=_t-_s.lock;
    var _x=_s.gx,_y=_s.gy,_axis=_cut.axis,_art=_s.art;
    var _vertical=abs(dsin(_axis))>.5;
    var _view=view_get_camera(0);
    var _w=camera_get_view_width(_view),_h=camera_get_view_height(_view);
    var _span=_vertical?_w:_h;
    var _angle=[0,40,80,-60,-20,20,60,-80,-40];
    var _filter=gpu_get_texfilter();
    gpu_set_texfilter(true);
    for(var _i=8;_i>=0;_i--){
        var _age=_t-_i;
        if(_age<0)continue;
        var _thin=abs(_angle[_i]) mod 40!=0;
        var _close=_i==0?78:(_thin?59-_i:76-_i*.44);
        var _fade=1-DoG_Smooth((_out-_close+(_thin?14:17))/(_thin?14:17));
        if(_fade<=0)continue;
        var _d=_axis+_angle[_i];
        var _length=_i==0?(_vertical?_h*1.24:_w*1.10):_w*(_thin?.62+.05*dsin(_i*77):.76);
        var _grow=DoG_Smooth((_age+1)/14);
        var _extent=(_i==0?1:.10+.90*_grow)*_length;
        var _width=_span*(_vertical?.045:.053)*(_thin?.19:(_i==0?1:.80));
        _width*=.07+.93*DoG_Smooth((_age+1)/12);
        var _bright=DoG_Smooth((_age+2)/19);
        var _alpha=_thin?.57:(_i==0?1:.95);
        _alpha*=(_i==0?.79+.21*_bright:.24+.76*_bright);
        var _tint=merge_color(_s.lilac,c_white,_bright);
        if(_age<9)DoG_Line(_x-_extent*dcos(_d),_y+_extent*dsin(_d),
            _x+_extent*dcos(_d),_y-_extent*dsin(_d),_i==0?1.2:.72,_s.ice,_alpha*(1-_grow));
        draw_sprite_ext(_art.tear,0,_x,_y,_extent/768,_width*_fade/48,_d,_tint,_alpha*_fade);
        if(_thin)continue;
        // One outward sweep stops in a cold diamond. No looping arrows.
        var _r=_i==0?(_vertical?.31:.39):(.40+.072*dsin(151*_i));
        var _v=_length*(_r-1.19*sqr(1-clamp(_age/26,0,1)));
        var _px=_x+lengthdir_x(_v,_d),_py=_y+lengthdir_y(_v,_d);
        var _opacity=_fade*DoG_Smooth((_age-4)/13)*(1-.55*DoG_Smooth((_out-1)/23));
        var _hot=1-.32*DoG_Smooth((_age-26)/7);
        DoG_Bloom(_art,_px,_py,.38*_hot,_s.violet,_opacity);
        var _blend=gpu_get_blendmode_ext_sepalpha();
        gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
        draw_sprite_ext(_art.flash,0,_px,_py,.44*_hot,.129*_hot,_d,_s.lilac,.82*_opacity);
        draw_sprite_ext(_art.flash,0,_px,_py,.24*_hot,.081*_hot,_d,c_white,.95*_opacity);
        draw_sprite_ext(_art.flare,0,_px,_py,.58*_hot,1.08*_hot,_d-90,_s.ice,_opacity);
        gpu_set_blendmode_ext_sepalpha(_blend[0],_blend[1],_blend[2],_blend[3]);
    }
    gpu_set_texfilter(_filter);
    var _shock=DoG_Smooth((_t-8)/2)*(1-DoG_Smooth((_t-10)/18));
    if(_shock>0){
        DoG_Bloom(_art,_x,_y,2.35,_s.lilac,.95*_shock);
        var _blend=gpu_get_blendmode_ext_sepalpha();
        gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
        draw_sprite_ext(_art.flash,0,_x,_y,1.57,.64,_axis,_s.lilac,.83*_shock);
        draw_sprite_ext(_art.flash,0,_x,_y,1.13,.24,_axis+90,_s.ice,.90*_shock);
        draw_sprite_ext(_art.flash,0,_x,_y,.92,.29,_axis,c_white,.91*_shock);
        gpu_set_blendmode_ext_sepalpha(_blend[0],_blend[1],_blend[2],_blend[3]);
    }
}

function DoG_TearActor(_s){
    // Native actor is in front of the decorative cut. Real attacks and
    // the flying head are still drawn over the actor at the point of contact.
    draw_set_alpha(1);draw_set_color(c_white);
    var _actor=_s.tear.actor;
    _actor();
}

function DoG_HitFlecks(_s){
    var _t=_s.inkAge/12,_x=_s.inkX,_y=_s.inkY;
    for(var _i=0;_i<9;_i++){
        var _d=_s.inkDir+_i*137.5;
        var _r=(12+_i*2.2)*sqrt(_t);
        var _px=_x+lengthdir_x(_r,_d),_py=_y+lengthdir_y(_r,_d);
        draw_sprite_ext(_s.art.streak,0,_px,_py,.22,.15*(1-_t),_d-90,_i mod 2?_s.pink:_s.ice,1-_t);
    }
    draw_sprite_ext(_s.art.flare,0,_x,_y,1-_t,1-_t,_s.inkDir,_s.ice,sqr(1-_t));
}

// Let the planet's ground, native hazards and controls remain visible.
// Two bands of nebulae slide past one another behind the spoken lines.
function DoG_StellarVeil(_s){
    var _t=_s.age,_a=DoG_Smooth((_t-42)/146)*(1-DoG_Smooth((_t-242)/69));
    if(_a<=0)return;
    var _w=display_get_gui_width()/GUI_SCALE,_h=display_get_gui_height()/GUI_SCALE;
    var _x=CAMERA_X+_w*.5,_y=CAMERA_Y+_h*.5,_k=_w/640;
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(_s.art.gas1,0,_x-_w*.26+_t*.20,_y+_h*.19,1.65*_k,.73*_k,27,_s.violet,.45*_a);
    draw_sprite_ext(_s.art.gas2,0,_x+_w*.29-_t*.24,_y-_h*.19,1.21*_k,.73*_k,32,_s.ocean,.62*_a);
    draw_sprite_ext(_s.art.gas2,0,_x-_w*.28,_y-_h*.31,.94*_k,.31*_k,-25,_s.cyan,.33*_a);
    for(var _i=0;_i<177;_i++){
        var _z=_i mod 4+1;
        var _xx=_x+(_w*(frac(.618*_i+_t*.00006*_z)-.5));
        var _yy=_y+_h*(frac(.3277*_i+_t*.00012*_z+.063*dsin(165*_i))-.5);
        var _tone=_i mod 4==0?_s.lilac:(_i mod 3==0?_s.aqua:_s.ice);
        var _b=.58+.37*dcos(121*_i+_t*2.8);
        if(_i mod 11==0){
            draw_sprite_ext(_s.art.spark,0,_xx,_yy,.42,.42,0,_tone,.42*_b*_a);
            draw_sprite_ext(_s.art.flare,0,_xx,_yy,.43,.43,0,_tone,_b*_a);
        }else{
            draw_set_alpha(_a*_b);draw_set_color(_tone);
            draw_point(round(_xx),round(_yy));
        }
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

function DoG_Narrate(_s){
    var _t=_s.age;
    if(_t<48 || _t>=258)return;
    var _i=_t>=151?1:0;
    var _first=_i==0?48:151,_last=_i==0?148:258;
    var _a=DoG_Smooth((_t-_first)/13)*DoG_Smooth((_last-_t)/20);
    var _line=_s.monologue[_i][_s.cn?1:0];
    var _size=(_i==0?1.34:1.5)*GUI_SCALE;
    DoG_Gradient(_s,_line,display_get_gui_width()*.5,display_get_gui_height()*.33,_size,_a,false,_t-_first,0,0);
}
