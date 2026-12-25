// The next charge is visible behind the previous pass. Its origin
// and time survive the handover. The first pass has a shorter lead-in.
function DoG_ChargeTime(_s){
    if(_s.realm.released<0)return 12+93*_s.age/_s.lock;
    return _s.clock-_s.realm.beat;
}

function DoG_CoreRadius(_t){
    // Two pressure pulses: a small recoil that never dies away,
    // followed by a broad plateau until the release frame.
    if(_t<17)return lerp(.10,.19,DoG_Smooth((_t-12)/5));
    if(_t<35)return lerp(.19,.078,DoG_Smooth((_t-17)/13));
    if(_t<45)return lerp(.285,.48,DoG_Smooth((_t-35)/10));
    if(_t<70)return lerp(.48,.405,DoG_Smooth((_t-45)/17));
    if(_t<81)return lerp(.72,1,DoG_Smooth((_t-70)/11));
    return lerp(1,.92,DoG_Smooth((_t-81)/20));
}

function DoG_StarWave(_s,_x,_y,_time,_size,_alpha){
    if(_time<0 || _time>=25)return;
    var _art=_s.art,_u=_time/25;
    var _travel=1-power(1-_u,3);
    var _scale=_size*(.29+.99*_travel);
    var _energy=_alpha*(1-DoG_Smooth((_u-.18)/.82));
    draw_sprite_ext(_art.pressureWave,0,_x,_y,_scale,_scale,16+_u*11,_s.ice,.31*_energy);
    for(var _i=0;_i<14;_i++){
        var _a=_i*137.5+_size*87;
        var _r=_size*(18+(22+_i*53 mod 81)*_travel);
        var _px=_x+lengthdir_x(_r,_a),_py=_y+lengthdir_y(_r,_a);
        var _k=(_i mod 3==0?1:.79)*_energy;
        draw_sprite_ext(_art.plume,0,_px,_py,.23*_size,.27,_a,_s.lilac,.69*_k);
        var _orb=.31+.11*dsin(_i*81);
        draw_sprite_ext(_art.spark,0,_px,_py,_orb,_orb*.8,_a,c_white,_k);
        draw_sprite_ext(_art.flare,0,_px,_py,.43,.23,_a,c_white,.83*_k);
    }
}

function DoG_ChargeStar(_s,_x,_y,_t,_scale){
    var _a=_s.art,_k=_scale*DoG_CoreRadius(_t);
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    if(!is_undefined(_s.realm)){
        // The actor can run beyond the frame after the seed is planted.
        // Spill light inward from that exact world position. Distant
        // wisps are an ambient cue, never a second marker or a copied star.
        var _hw=display_get_gui_width()/(GUI_SCALE*2),_hh=display_get_gui_height()/(GUI_SCALE*2);
        var _cx=CAMERA_X+_hw,_cy=CAMERA_Y+_hh;
        var _outside=max(abs(_x-_cx)-_hw,abs(_y-_cy)-_hh);
        if(_outside> -38){
            var _bias=point_direction(_x,_y,_cx,_cy);
            var _edge=DoG_Smooth((_outside+38)/47);
            var _spill=_edge*(.16+.47*_k);
            var _long=1.54+clamp(_outside/53,0,3.8);
            draw_sprite_ext(_a.glow,0,_x,_y,_long,_long*.81,_bias,_s.violet,_spill);
            for(var _j=0;_j<21;_j++){
                var _f=frac(_j*.618-_t*.018+4);
                var _u=_bias+70*dsin(137*_j);
                var _r=24+_f*(113+max(0,_outside)*1.42);
                var _px=_x+lengthdir_x(_r,_u),_py=_y+lengthdir_y(_r,_u);
                draw_sprite_ext(_a.plume,0,_px,_py,.39+.32*_f,.26,_u+180,_s.lilac,
                    _spill*dsin(174*_f));
            }
        }
    }
    DoG_StarWave(_s,_x,_y,_t-12,.48*_scale,.64);
    DoG_StarWave(_s,_x,_y,_t-35,1.03*_scale,.91);
    DoG_StarWave(_s,_x,_y,_t-70,1.32*_scale,.97);
    draw_sprite_ext(_a.glow,0,_x,_y,.42+1.31*_k,.42+1.31*_k,0,_s.violet,.16+.43*_k);
    if(_t>=35){
        // Let the uneven web reach into the fog. No rotating opaque rim.
        draw_sprite_ext(_a.chargeStar,0,_x,_y,1.13*_k,1.14*_k,_s.clock*.92,_s.violet,.58);
        var _lens=DoG_Smooth((_t-68)/11)*_scale;
        draw_sprite_ext(_a.glow,0,_x,_y,1.63*_lens,.043,0,_s.lilac,.57*_lens);
        draw_sprite_ext(_a.glow,0,_x,_y,.052,1.62*_lens,0,_s.lilac,.54*_lens);
    }
    draw_sprite_ext(_a.chargeStar,0,_x,_y,_k,_k,0,c_white,1);
    draw_sprite_ext(_a.flare,0,_x,_y,.64+1.33*_k,.64+1.8*_k,0,_s.ice,1);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

function DoG_Forecast(_s){
    var _v=_s.realm;
    if(is_undefined(_v))return;
    if(_s.mode=="gate"){
        DoG_ChargeStar(_s,_s.gx,_s.gy,DoG_ChargeTime(_s),1);
        DoG_GateTell(_s);
    }else if(!is_undefined(_v.next)){
        DoG_ChargeStar(_s,_v.next.px,_v.next.py,DoG_ChargeTime(_s),1);
    }
    if(array_length(_s.volley)>0)DoG_Lasers(_s);
}

// The outer shock is anchored in the room. A darker, rippled inner
// face opens behind the jaw. Neither element follows the projectile.
function DoG_BreakStar(_s){
    var _t=_s.clock-_s.launchAt;
    if(_t>=20)return;
    var _x=_s.gx,_y=_s.gy,_art=_s.art;
    var _u=clamp(_t/18,0,1),_out=1-power(1-_u,3);
    var _k=.79;
    var _shock=(.61+1.52*_out)*_k;
    var _high=1-DoG_Smooth((_t-4)/15);
    var _crown=(.66+.115*DoG_Smooth(_t/5))*_k;
    var _a=_high*.81;
    var _dark=make_color_rgb(135,67,213);
    var _flare=merge_color(_dark,_s.ice,.84*DoG_Smooth(_t/5));
    draw_sprite_ext(_art.rupture,0,_x,_y,_crown,_crown*.94,_s.launchDir+21,_flare,_a);
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    var _pulse=.17+.83*DoG_Smooth(_t/3);
    draw_sprite_ext(_art.pressureWave,0,_x,_y,_shock,_shock,_s.launchDir,_s.violet,_pulse*_a);
    draw_sprite_ext(_art.ring,0,_x,_y,2.16*_shock,2.16*_shock,0,_s.lilac,.72*_a*_pulse);
    draw_sprite_ext(_art.flash,0,_x,_y,.56,.56,_s.launchDir,_s.ice,_a*(1-_out));
    // Split the last white core between the banks. The jaw and the
    // aperture remain dark between them on the first frame.
    if(_t<7){
        var _flarePower=1-DoG_Smooth((_t-1)/6);
        for(var _side=-1;_side<=1;_side+=2){
            var _arc=_s.launchDir+_side*(86+4*_t);
            var _lip=(39+4*_t)*_k;
            var _bx=_x+lengthdir_x(_lip,_arc),_by=_y+lengthdir_y(_lip,_arc);
            draw_sprite_ext(_art.chargeStar,0,_bx,_by,.46*_k,.30*_k,_s.launchDir,_s.ice,.91*_flarePower);
        }
    }
    for(var _j=0;_j<26;_j++){
        var _angle=_s.launchDir+_j*137.5;
        var _r=(51+(35+_j*43 mod 132)*_out)*_k;
        var _px=_x+lengthdir_x(_r,_angle),_py=_y+lengthdir_y(_r,_angle);
        var _c=_j mod 3==0?_s.aqua:_s.lilac;
        draw_sprite_ext(_art.plume,0,_px,_py,(.24+.7*_out)*_k,.46,_angle,_c,_pulse*_a);
        if(_j mod 3==0)draw_sprite_ext(_art.flare,0,_px,_py,.53,.36,_angle,c_white,_pulse*_a);
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

// The neck eats the bank's light as it passes. Thin swept streamers
// stretch back to the stationary lip, release, and break into flecks.
function DoG_Thrust(_s){
    var _a=_s.art,_d=_s.launchDir,_dx=dcos(_d),_dy=-dsin(_d);
    var _t=_s.clock-_s.launchAt;
    var _release=DoG_Smooth((_t-6)/13);
    var _tail=min(_s.distance,261-97*_release);
    var _hot=1-DoG_Smooth((_t-3)/13);
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    for(var _side=-1;_side<=1;_side+=2){
        var _claw=22+6*dsin(_s.jaw);
        var _x=_s.hx+_dx*21-_dy*_side*_claw;
        var _y=_s.hy+_dy*21+_dx*_side*_claw;
        var _tint=_side>0?_s.lilac:_s.cyan;
        draw_sprite_ext(_a.flash,0,_x,_y,.42,.29,_d,_s.ice,.72*_hot);
        draw_sprite_ext(_a.plume,0,_x,_y,min(1.64,_tail/96),.84,_d,_tint,_s.burst);
        for(var _j=0;_j<15;_j++){
            var _u=frac(_j*.618+_t*.048);
            var _end=18-_tail*_u;
            var _wave=dsin(260*_u+_j*97+_t*5);
            var _w=_side*(_claw+_u*(3+12*_wave+13*_j/15)+6*dsin(171*_u));
            var _px=_s.hx+_dx*_end-_dy*_w,_py=_s.hy+_dy*_end+_dx*_w;
            var _opacity=_s.burst*(.45+.5*_hot)*dsin(168*_u);
            var _span=min(.52+.5*_hot+.6*_u,(_tail+_end)/95);
            draw_sprite_ext(_a.plume,0,_px,_py,_span,.12+.075*(_j mod 3),_d+_wave*3,_tint,_opacity);
            if(_j mod 4==1)draw_sprite_ext(_a.flare,0,_px,_py,.51,.23,_d,c_white,_opacity);
        }
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}
