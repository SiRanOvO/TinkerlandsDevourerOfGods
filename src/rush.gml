// Two spatially distinct sources. The breach stays at the lock point;
// the shock front travels with the head. Cosmetic events never deal damage.
function DoG_Breach(_s) {
    var _pre=_s.mode=="gate",_art=_s.art;
    var _u=_pre?clamp(_s.age/_s.lock,0,1):1;
    var _wind=_u*_u*(3-2*_u);
    if(_pre)_wind*=1-.62*DoG_Mouth(_s,_s.age);
    if(_pre && _s.gateKind=="counter")_wind*=.62;
    var _t=_pre?0:clamp(_s.entry?(_s.clock-_s.intro.full+2)/17:(_s.clock-_s.launchAt)/13,0,1);
    var _life=1-_t;
    var _x=_s.gx,_y=_s.gy,_dir=_s.dir;
    var _hot=_s.star>.5?_s.ice:(_s.phase==2?_s.pink:_s.cyan);
    var _cold=_s.phase==2?_s.cyan:_s.pink;
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    if(_pre){
        // Telegraph the bite from inside the opening.
        for(var _j=0;_j<3;_j++) {
            var _p=frac(_u*1.36+_j/3);
            var _k=2.7-1.8*_p;
            var _rot=_s.clock*(3+_wind*6)+_j*120;
            draw_sprite_ext(_art.swipe,0,_x,_y,_k,_k,_rot,_j==0?_hot:_cold,.38*dsin(_p*180)*_wind);
        }
        for(var _j=0;_j<20;_j++){
            var _p=frac(_u*1.6+_j*.618);
            var _r=56+129*(1-_p);
            var _v=_j*137.5+_s.clock*.36;
            var _xx=_x+lengthdir_x(_r,_v),_yy=_y+lengthdir_y(_r,_v);
            draw_sprite_ext(_art.streak,0,_xx,_yy,.27,.32+_wind*.34,_v-90,_j mod 2?_hot:_cold,_p*_wind);
        }
        var _mouthX=_x,_mouthY=_y;
        for(var _j=-1;_j<=1;_j+=2){
            var _gap=_j*26*(1-_wind);
            var _cx=_mouthX+lengthdir_x(_gap,_dir+90);
            var _cy=_mouthY+lengthdir_y(_gap,_dir+90);
            draw_sprite_ext(_art.spark,0,_cx,_cy,.82,.82,_dir,_j==1?_s.pink:_s.cyan,_wind);
        }
        draw_sprite_ext(_art.flash,0,_mouthX,_mouthY,_wind*.76,_wind*.76,_dir,_s.ice,.64*_wind);
    }else{
        // Burst, shock wave and shards travel at different speeds.
        var _progress=1-_life*_life*_life;
        var _size=.24+1.72*_progress;
        draw_sprite_ext(_art.flash,0,_x,_y,2.55*_size,1.25*_size,_dir,_hot,_life*_life*.33);
        draw_sprite_ext(_art.flash,0,_x,_y,1.1*_size,1.6*_size,_dir+90,c_white,.31*_life*_life*_life);
        draw_sprite_ext(_art.ring,0,_x,_y,_size*2.16,_size*2.16,0,_hot,(_s.entry?.50:.46)*_life);
        if(_s.entry || _s.rebirth){
            var _shock=.25+3.9*sqrt(_t);
            var _rim=_life*DoG_Smooth(_t*6);
            draw_sprite_ext(_art.hoop,0,_x,_y,_shock*.70,_shock,_dir-90,_cold,.72*_rim);
            draw_sprite_ext(_art.ring,0,_x,_y,_shock*1.7,_shock*1.19,_dir,_s.ice,(_s.entry?.21:.36)*_rim);
        }
        draw_sprite_ext(_art.swipe,0,_x,_y,_size*1.22,_size*1.22,_t*190,_cold,.46*_life);
        // The initial rift throws its own fragments from each moving lip.
        var _count=_s.entry?0:22;
        for(var _i=0;_i<_count;_i++){
            var _v=_i*137.5+_dir+_t*17;
            var _r=25+(83+(_i*57 mod 124))*_progress;
            var _xx=_x+lengthdir_x(_r,_v),_yy=_y+lengthdir_y(_r,_v);
            var _tint=_i mod 2==0?_s.ice:_cold;
            draw_sprite_ext(_art.plume,0,_xx,_yy,.37+.51*_life,.081+(_i mod 3)*.04,_v,_tint,.83*_life);
            if(_i mod 4==1)draw_sprite_ext(_art.flare,0,_xx,_yy,.82*_life,.82*_life,_t*230+_v,c_white,_life);
        }
        if(!_s.entry && _life>0){
            // The lips part along the launch axis behind the jaw.
            for(var _side=-1;_side<=1;_side+=2){
                var _along=34+127*_progress,_apart=_side*(16+28*_progress);
                var _lipX=_x+lengthdir_x(_along,_dir)+lengthdir_x(_apart,_dir+90);
                var _lipY=_y+lengthdir_y(_along,_dir)+lengthdir_y(_apart,_dir+90);
                draw_sprite_ext(_art.flash,0,_lipX,_lipY,1.7+.55*_progress,.068,_dir,_hot,.79*_life);
                draw_sprite_ext(_art.plume,0,_lipX,_lipY,2.9,.22,_dir,_cold,.88*_life);
            }
        }
        var _hx=_s.hx,_hy=_s.hy,_a=_s.burst;
        for(var _j=-1;_j<=1;_j+=2){
            for(var _i=0;_i<9;_i++){
                var _gap=27+_i*2+4*dsin(_s.clock*11+_i*109);
                var _dist=frac(_i*.345+_s.clock/26)*144;
                var _xx=_hx-lengthdir_x(_dist,_dir)+lengthdir_x(_j*_gap,_dir+90);
                var _yy=_hy-lengthdir_y(_dist,_dir)+lengthdir_y(_j*_gap,_dir+90);
                var _opacity=_a*clamp((_s.distance-_dist)/40,0,1);
                if(_s.entry)
                    draw_sprite_ext(_art.streak,0,_xx,_yy,.25+(_i mod 3)*.16,.81+(_i mod 4)*.13,_dir-90,_i mod 3==1?_cold:_hot,_opacity);
                else draw_sprite_ext(_art.plume,0,_xx,_yy,.52+(_i mod 4)*.155,.21+(_i mod 3)*.09,_dir,
                    _i mod 3==1?_cold:_hot,.67*_opacity);
            }
        }
        for(var _j=0;_j<3;_j++){
            var _dist=18+_j*58;
            var _cx=_hx-lengthdir_x(_dist,_dir),_cy=_hy-lengthdir_y(_dist,_dir);
            var _w=.47+_j*.115;
            var _a1=_a*(.88-.19*_j)*clamp((_s.distance-_dist)/30,0,1);
            draw_sprite_ext(_art.hoop,0,_cx,_cy,_w,_w,_dir-90,_j==1?_cold:_hot,_a1);
        }
        draw_sprite_ext(_art.bow,0,_hx,_hy,.73,.62,_dir-90,_hot,_a*.32);
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    if(!_pre && _s.rebirth && _s.age<24){
        // Dark facets against the first flash let the eye follow the break.
        var _u=_s.age/24;
        for(var _j=0;_j<17;_j++){
            var _v=_j*137.5+_dir;
            var _r=(42+(_j*53 mod 79))*(.31+_u*(2-_u));
            var _px=_x+lengthdir_x(_r,_v),_py=_y+lengthdir_y(_r,_v);
            var _k=(5+_j mod 9)*(1-_u*.72);
            var _dx=lengthdir_x(_k,_v+_u*211),_dy=lengthdir_y(_k,_v+_u*211);
            draw_set_color(_s.abyss);draw_set_alpha(.87*(1-_u));
            draw_triangle(_px+_dx,_py+_dy,_px-_dx+_dy*.68,_py-_dy-_dx*.68,_px-_dx-_dy*.32,_py-_dy+_dx*.32,false);
            DoG_Line(_px+_dx,_py+_dy,_px-_dx+_dy*.68,_py-_dy-_dx*.68,
                1.35,_j mod 2?_hot:_s.ice,1-_u);
        }
    }
}

function DoG_DashJaw(_s,_x,_y,_dir,_sign,_size,_a){
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    var _intensity=_a*_s.burst;
    if(_s.mode=="flank" || _s.mode=="dive"){_size*=.71;_intensity*=.72;}
    draw_sprite_ext(_s.art.dashJaw,0,_x,_y,_sign*_size*1.62,_size*1.62,_dir,(_s.star>.5 || _s.mode=="flank" || _s.mode=="dive")?_s.ocean:_s.pink,.52*_intensity);
    draw_sprite_ext(_s.art.dashJaw,0,_x,_y,_sign*_size*1.28,_size*1.28,_dir,_s.cyan,.74*_intensity);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

// Render just the entering head in portal-local coordinates. The near
// edge can occlude a mandible without cutting across another turn.
function DoG_EnteringHead(_s,_x,_y,_r,_size,_alpha){
    if(!surface_exists(_s.lipSurface))_s.lipSurface=surface_create(192,192);
    var _old=gpu_get_blendmode_ext_sepalpha();
    var _d=_s.intakeDir,_nx=dcos(_d),_ny=-dsin(_d);
    var _to=(_s.sx-_x)*_nx+(_s.sy-_y)*_ny;
    surface_set_target(_s.lipSurface);
    draw_clear_alpha(c_black,0);
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_inv_src_alpha,bm_one,bm_inv_src_alpha);
    DoG_Head(_s,96,96,_r,_size,_alpha);
    gpu_set_blendmode_ext_sepalpha(bm_zero,bm_inv_src_alpha,bm_zero,bm_inv_src_alpha);
    // Feather only the last few pixels of the disappearing armour.
    for(var _i=0;_i<4;_i++){
        var _u=_to+2*_i-3;
        var _px=96+_u*_nx,_py=96+_u*_ny;
        draw_set_alpha(1/(4-_i));
        draw_triangle(_px-330*_ny,_py+330*_nx,_px+330*_ny,_py-330*_nx,
            _px+400*_nx,_py+400*_ny,false);
    }
    surface_reset_target();
    gpu_set_blendmode_ext(bm_one,bm_inv_src_alpha);
    draw_surface_ext(_s.lipSurface,_x-96,_y-96,1,1,0,c_white,1);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    var _v=DoG_Smooth((72-_to)/36)*DoG_Smooth((_to+38)/30);
    draw_sprite_ext(_s.art.spark,0,_s.sx,_s.sy,.55,2,_d,_s.ice,.88*_v);
    draw_set_alpha(1);
}

function DoG_ReceiveGate(_s){
    var _left=_s.endAt-_s.distance;
    if(_left>=213)return;
    var _light=DoG_Smooth((213-_left)/86);
    var _opening=DoG_Smooth((163-_left)/94);
    var _closing=DoG_Smooth((34+_left+_s.fromLag)/58);
    var _p=_light*_closing;
    var _x=_s.sx,_y=_s.sy;
    if(!is_undefined(_s.realm)){
        DoG_Throat(_s,_x,_y,_p*_opening,false);
        return;
    }
    DoG_Bloom(_s.art,_x,_y,.7,_s.violet,.85*_p);
    draw_sprite_ext(_s.art.flare,0,_x,_y,1.22,1.98,_s.intakeDir,_s.ice,_p);
    if(_opening>0)DoG_Rend(_s,_x,_y,_opening,_opening*_closing,.94,-21,_p);
}

function DoG_ExitWake(_s){
    var _t=_s.wakeAge/8;
    var _k=.63+.39*_t;
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(_s.art.hoop,0,_s.wakeX,_s.wakeY,_k,_k,_s.wakeDir-90,_s.ice,.44*sqr(1-_t));
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    for(var _j=-1;_j<=1;_j+=2){
        var _v=_s.wakeDir+90;
        var _x=_s.wakeX+lengthdir_x(_j*36*_k,_v);
        var _y=_s.wakeY+lengthdir_y(_j*36*_k,_v);
        draw_sprite_ext(_s.art.streak,0,_x,_y,.27,1.35*(1-_t),_s.wakeDir-90,_s.cyan,.76*(1-_t));
    }
}
