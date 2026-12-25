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

// A fan of thin apertures radiates out from the counter portal. This
// geometry is decoration only. The head will pierce the central seam.
function DoG_Fracture(_s){
    var _t=(_s.mode=="rush"?_s.lock:0)+_s.age;
    var _x=_s.gx,_y=_s.gy,_a=1-DoG_Smooth((_t-45)/26);
    var _u=DoG_Smooth(_t/12);
    DoG_Bloom(_s.art,_x,_y,1.8*_u,_s.violet,.86*_a);
    for(var _i=-4;_i<=4;_i++){
        var _n=abs(_i);
        var _k=DoG_Smooth((_t-1-_n*1.9)/10);
        if(_k<=0)continue;
        var _d=_s.dir+_i*23+4*dsin(137*_i);
        var _r=(_n==0?455:(_n mod 2==0?342:181+48*dsin(_i*241)))*_k;
        var _w=(_n mod 2==0?9.2:3.2)*_k*(1-.48*DoG_Smooth((_t-24)/18));
        var _dx=dcos(_d),_dy=-dsin(_d);
        var _ex=_x+_r*_dx,_ey=_y+_r*_dy;
        var _mx=_x+_r*.45*_dx,_my=_y+_r*.45*_dy;
        var _lx=_mx+_w*_dy,_ly=_my-_w*_dx;
        var _rx=_mx-_w*_dy,_ry=_my+_w*_dx;
        var _tone=_n mod 2==0?_s.lilac:_s.pink;
        draw_set_color(_s.abyss);draw_set_alpha(.88*_a);
        draw_triangle(_x,_y,_lx,_ly,_rx,_ry,false);
        draw_triangle(_ex,_ey,_rx,_ry,_lx,_ly,false);
        DoG_Line(_x,_y,_lx,_ly,1.9,_tone,.82*_a);
        DoG_Line(_lx,_ly,_ex,_ey,1.2,_s.ice,.83*_a);
        DoG_Line(_x,_y,_rx,_ry,1.9,_s.ice,.73*_a);
        DoG_Line(_rx,_ry,_ex,_ey,1.2,_tone,.80*_a);
        var _v=.22+frac(.015*_t+_i*.39)*.56;
        var _px=_x+_r*_dx*_v,_py=_y+_r*_dy*_v;
        draw_sprite_ext(_s.art.streak,0,_px,_py,.23,_r*.0025,_d-90,_s.lilac,.73*_a);
        draw_sprite_ext(_s.art.flare,0,_px,_py,.58,.83,_d-90,_s.ice,_a*_k);
    }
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
