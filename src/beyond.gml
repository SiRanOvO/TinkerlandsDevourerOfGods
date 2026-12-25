// A moving, world-registered field. A swifter foreground layer makes
// strafing visible even with the original floor completely out of view.
function DoG_NebulaSheet(_s,_width,_height,_zoom,_wind,_depth,_tint,_level){
    var _w=_width*_zoom,_h=_height*_zoom;
    var _u=(_s.clock*_wind+CAMERA_X*_depth)/_w;
    var _v=(CAMERA_Y*_depth+_s.clock*.073)/_h;
    var _left=floor(CAMERA_X-8-(_u-floor(_u))*_w);
    var _top=floor(CAMERA_Y-8-(_v-floor(_v))*_h);
    for(var _i=0;_i<2;_i++)for(var _j=0;_j<2;_j++){
        draw_sprite_ext(_s.art.darkMatter,0,_left+_i*_w,_top+_j*_h,_w/576,_h/320,0,_tint,_level);
    }
}

function DoG_Beyond(_s){
    var _m=_s.realm,_p=MY_PLAYER,_art=_s.art;
    var _w=display_get_gui_width()/GUI_SCALE+24,_h=display_get_gui_height()/GUI_SCALE+24;
    var _x=CAMERA_X+_w/2-12,_y=CAMERA_Y+_h/2-12;
    var _t=_s.clock-_m.started;
    var _deep=make_color_rgb(10,4,33);
    draw_set_alpha(1);draw_set_color(_deep);
    draw_rectangle(CAMERA_X-16,CAMERA_Y-16,CAMERA_X+_w,CAMERA_Y+_h,false);
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    var _pass=_s.mode=="rush" || _s.mode=="slip";
    var _pressure=0,_impulse=0;
    if(_s.mode=="gate")_pressure=DoG_Smooth(1-(_s.lock-_s.age)/33);
    if(_pass){
        var _dt=_s.clock-_m.released;
        _pressure=1-DoG_Smooth((_dt-7)/30);
        _impulse=dsin(180*clamp(_dt/22,0,1))*(1-DoG_Smooth(_dt/22));
    }
    var _dx=_pass?lengthdir_x(-32*_impulse,_s.launchDir):0;
    var _dy=_pass?lengthdir_y(-32*_impulse,_s.launchDir):0;
    var _drift=dsin(_t*.8)*49;
    var _force=.5+.5*dsin(_t*2.5);
    var _sky=.83-.55*_pressure;
    // Twist the horizon after the third intake. The second sweep
    // crosses the original axis and tightens into the final double cut.
    var _rise=_m.second?1:(_s.mode=="surge"?DoG_Smooth(_s.age/44):0);
    draw_sprite_ext(_art.gas2,0,_x+_drift+_dx,_y-122+_dy,1.94,.54,-11+33*_rise,merge_color(_s.violet,_s.ocean,_rise),.79*_sky);
    draw_sprite_ext(_art.gas1,0,_x-162-_drift+_dx,_y+139+_dy,2.8,1.25,17-39*_rise,_s.magenta,(.37+.20*_rise)*_sky);
    draw_sprite_ext(_art.gas1,0,_x+193+_drift*.68+_dx,_y+81+_dy,1.91,1.03,-26,_s.ocean,.52*_sky);
    DoG_NebulaSheet(_s,_w,_h,1.29,.19,.13,make_color_rgb(99,29,168),.54*_sky);
    DoG_NebulaSheet(_s,_w,_h,1.04,.55,.38,make_color_rgb(107,31,151),(.24+.07*_force)*_sky);
    for(var _i=0;_i<191;_i++){
        var _depth=.21+(_i mod 5)*.17;
        var _u=.57431*_i-(_t*.26+CAMERA_X)*_depth/_w;
        var _v=.23877*_i+dsin(_i*67)*.28-CAMERA_Y*_depth/_h;
        var _px=round(_x+_w*(_u-floor(_u)-.5)),_py=round(_y+_h*(_v-floor(_v)-.5));
        var _b=(.37+.35*dcos(_i*137+_t*(1.2+_depth)))*(.94-.46*_pressure);
        if(_impulse>0 && _i mod 4==1){
            _px+=_dx*_depth;_py+=_dy*_depth;
            draw_sprite_ext(_art.plume,0,_px,_py,.94*_depth*_impulse,.19,_s.launchDir+180,_s.lilac,_impulse*.47);
        }
        var _color=_i mod 5==0?_s.aqua:(_i mod 2?_s.lilac:_s.pink);
        if(_i mod 12==0){
            draw_sprite_ext(_art.spark,0,_px,_py,.42,.42,0,_color,_b*.58);
            draw_sprite_ext(_art.flare,0,_px,_py,.22,.27,0,_s.ice,_b);
        }else{
            draw_set_alpha(_b);draw_set_color(_color);draw_point(_px,_py);
        }
    }
    // A wake, not a targeting marker. It is behind the actor and all casts.
    var _speed=point_distance(0,0,_s.vx,_s.vy);
    var _x1=_p.x,_y1=_p.y-6;
    draw_sprite_ext(_art.glow,0,_x1,_y1,1.18,.94,0,_s.ocean,.25);
    draw_sprite_ext(_art.glow,0,_x1,_y1,.32,.48,0,_s.lilac,.54);
    if(_speed>.12){
        for(var _j=0;_j<12;_j++){
            var _u=frac(_j*.618+_t/23);
            var _px=_x1-_s.vx*25*_u+7*dsin(73*_j),_py=_y1-_s.vy*25*_u+5*dcos(95*_j);
            draw_sprite_ext(_art.flare,0,_px,_py,.26,.26,_t,_j mod 2?_s.cyan:_s.pink,.82*(1-_u));
        }
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    draw_set_alpha(1);draw_set_color(c_white);
    var _actor=_m.actor;
    _actor();
}

// The cracks begin at the actor, unlike a charge gate whose position
// must stay frozen. An irregular inner edge swallows the bright centre.
function DoG_CrackCrown(_s,_x,_y,_radius,_time,_energy){
    var _art=_s.art;
    var _k=_radius/111;
    var _r=.19*_time;
    draw_sprite_ext(_art.rupture,0,_x,_y,_k,_k,_r,c_white,_energy);
    for(var _j=0;_j<47;_j++){
        var _d=137.507*_j+_r;
        var _r0=_radius*(.78+.39*dsin(_j*129)+.11*dsin(_time*7+_j));
        var _px=_x+lengthdir_x(_r0,_d),_py=_y+lengthdir_y(_r0,_d);
        var _v=.51+.33*dcos(97*_j+_time*16);
        var _sz=.66+(_j mod 6)*.38;
        var _dx=_sz*dcos(_d+_j*13),_dy=-_sz*dsin(_d+_j*13);
        draw_set_color(_j mod 3==0?_s.pink:_s.ice);draw_set_alpha(_v*_energy);
        draw_triangle(_px+_dx,_py+_dy,_px-_dy,_py+_dx,_px+_dy,_py-_dx,false);
    }
}

function DoG_Seam(_s){
    var _v=_s.realm,_t=_s.age,_art=_s.art;
    var _x=MY_PLAYER.x,_y=MY_PLAYER.y-8;
    var _w=display_get_gui_width()/GUI_SCALE,_h=display_get_gui_height()/GUI_SCALE;
    var _extent=point_distance(0,0,_w,_h);
    var _out=_s.mode=="unfold";
    var _tone=_out?_s.cyan:_s.magenta;
    var _cut=_v.transfer,_open=_cut+_v.hold;
    var _veil=DoG_Smooth((_t-_cut+4)/4)*(1-DoG_Smooth((_t-_open)/_v.reveal));
    if(_t<_cut){
        var _pull=DoG_Smooth(_t/43);
        var _snap=DoG_Smooth((_t-42)/17);
        var _r=10+17*_pull+_extent*.365*sqr(_snap);
        var _level=DoG_Smooth((_t-12)/24);
        draw_set_alpha(.61*_pull);draw_set_color(_s.abyss);
        draw_rectangle(CAMERA_X-13,CAMERA_Y-13,CAMERA_X+_w+13,CAMERA_Y+_h+13,false);
        var _old=gpu_get_blendmode_ext_sepalpha();
        gpu_set_blendmode(bm_add);
        var _spark=DoG_Smooth((_t-26)/19)*(1-DoG_Smooth((_t-45)/9));
        draw_sprite_ext(_art.glow,0,_x,_y,1.47*_pull,1.47*_pull,_t,_tone,.48*_level);
        draw_sprite_ext(_art.voidSpiral,0,_x,_y,_r*.0049,_r*.0047,_t*3,_tone,.25*_level);
        draw_sprite_ext(_art.ring,0,_x,_y,_r*.016,_r*.016,-_t*2,_s.lilac,.61*_level);
        for(var _i=0;_i<42;_i++){
            var _u=frac(.3819*_i+_t*.025);
            var _d=_i*137.5+_u*_u*32;
            var _dist=(16+144*sqr(1-_u))*(.6+.4*_pull);
            var _px=_x+lengthdir_x(_dist,_d),_py=_y+lengthdir_y(_dist,_d);
            var _a=_level*dsin(180*_u);
            draw_sprite_ext(_art.plume,0,_px,_py,.11+.32*_u,.22,_d+180,_s.lilac,.79*_a);
            if(_i mod 3==2)draw_sprite_ext(_art.flare,0,_px,_py,.67,.58,_d,_s.ice,_a);
        }
        draw_sprite_ext(_art.flash,0,_x,_y,.68*_pull,1.88*_pull,0,_s.ice,.48*_spark);
        draw_sprite_ext(_art.flash,0,_x,_y,1.04*_pull,.23*_pull,_t*3,c_white,.74*_spark);
        gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
        if(_t>25)DoG_CrackCrown(_s,_x,_y,_r,_t,DoG_Smooth((_t-25)/19));
        if(_snap>.01){
            draw_set_color(_s.abyss);draw_set_alpha(DoG_Smooth((_t-52)/7));
            draw_circle(_x,_y,_r*.63,false);
            draw_sprite_ext(_art.ring,0,_x,_y,_r*.017,_r*.017,0,_tone,.39*_snap);
            draw_sprite_ext(_art.spark,0,_x,_y,2.7*_snap,2.7*_snap,0,_s.lilac,1-_snap);
            draw_sprite_ext(_art.flare,0,_x,_y,2.2*_snap,2.2*_snap,_t*6,c_white,1-_snap);
        }
    }
    if(_veil>0){
        draw_set_color(c_black);draw_set_alpha(_veil);
        draw_rectangle(CAMERA_X-16,CAMERA_Y-16,CAMERA_X+_w+16,CAMERA_Y+_h+16,false);
    }
    if(_t>=_open){
        var _k=DoG_Smooth((_t-_open)/_v.reveal);
        for(var _i=0;_i<37;_i++){
            var _d=_i*137.5,_r=14+(90+_i*5)*_k;
            draw_sprite_ext(_art.plume,0,_x+lengthdir_x(_r,_d),_y+lengthdir_y(_r,_d),.44,.26,
                _d,_i mod 2?_s.lilac:_tone,dsin(180*_k));
        }
    }
}

// The opening stays fixed. A separate shock expands into the room
// while the source rapidly gives the foreground to the travelling jaw.
function DoG_Throat(_s,_x,_y,_power,_source){
    if(_power<=0)return;
    var _t=_s.clock-_s.launchAt,_art=_s.art,_d=_s.launchDir;
    var _blast=_source?1-DoG_Smooth((_t-3)/12):0;
    var _radius=51*(_source?1:.91),_scale=_radius/92;
    var _tone=_source?_s.violet:_s.ocean;
    var _old=gpu_get_blendmode_ext_sepalpha();
    var _move=1-power(1-min(1,_t/21),2.4);
    var _w=.33+3.15*_move;
    if(_source && _t<22){
        // A large, translucent front passes over the field once. The
        // second rim trails the first instead of flashing in place.
        var _impact=(1-DoG_Smooth((_t-4)/18))*DoG_Smooth((_t+1)/4);
        gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
        draw_sprite_ext(_art.pressureWave,0,_x,_y,_w,_w,_d+11,_s.magenta,.98*_impact);
        draw_sprite_ext(_art.ring,0,_x,_y,2.14*_w,2.14*_w,_d,_s.violet,.92*_impact);
        draw_sprite_ext(_art.voidSpiral,0,_x,_y,.60*_w,.60*_w,_d+_t*2,_s.violet,.47*_impact);
        for(var _i=0;_i<27;_i++){
            var _u=137.5*_i+_d,_k=.8+.26*dcos(_i*47);
            var _r=61+(92+_i*47 mod 241)*_move;
            var _px=_x+lengthdir_x(_r,_u),_py=_y+lengthdir_y(_r,_u);
            draw_sprite_ext(_art.plume,0,_px,_py,.93*_k,.18*_k,_u,_s.lilac,.88*_impact);
        }
        gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    }
    // The torn shadow sweeps out of the portal, leaving the still open
    // violet lip behind. The far intake is kept in a lower light range.
    if(_blast>0){
        var _scale1=.82+.32*_move;
        var _flare=merge_color(make_color_rgb(138,58,202),_s.ice,DoG_Smooth(_t/4));
        draw_sprite_ext(_art.rupture,0,_x,_y,_scale1,_scale1,_d+18,_flare,_blast);
        draw_set_alpha(_blast);draw_set_color(_s.abyss);
        draw_circle(_x,_y,88*_scale1,false);
    }
    draw_set_alpha(.95*_power);draw_set_color(_s.abyss);
    draw_circle(_x,_y,_radius,false);
    draw_sprite_ext(_art.rupture,0,_x,_y,_scale,_scale,_d+14,_tone,_power*.49*(1-_blast));
    var _hot=_source?DoG_Smooth(_t/5)*(1-DoG_Smooth((_t-5)/8)):0;
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    draw_sprite_ext(_art.ring,0,_x,_y,_scale*2.24,_scale*2.24,0,_tone,.84*_power);
    draw_sprite_ext(_art.voidSpiral,0,_x,_y,.25,.25,_d+(_source?_t:-_t)*4,_tone,.69*_power);
    draw_sprite_ext(_art.glow,0,_x,_y,.91,.91,0,_tone,.55*_power);
    if(_source && _t<18){
        var _star=.43*(1-DoG_Smooth((_t-6)/11));
        draw_sprite_ext(_art.chargeStar,0,_x,_y,_star,_star,_d,c_white,.97);
        draw_sprite_ext(_art.flash,0,_x,_y,1.57,1.57,_d,_s.lilac,_hot);
        for(var _i=0;_i<17;_i++){
            var _dir=_d+_i*137.5+5;
            var _l=29+(_i*47 mod 67);
            draw_sprite_ext(_art.plume,0,_x,_y,_l/88,.37,_dir,_s.ice,_hot);
        }
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    draw_set_alpha(1);
}
