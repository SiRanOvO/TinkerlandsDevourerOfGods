// Five shots, timed in unpaused 60 Hz simulation units. The live boss
// remains behind the entry plane until the last opening frame.
function DoG_BeginOverture(_s){
    // At 60 Hz the relic takes 1.5 s to rise, then hovers for 0.6 s.
    // Give the beam a separate 86-tick hold before the camera moves.
    var _hit=139,_lift=_hit+86,_pass=_lift+47;
    var _music=_pass+202;
    _s.intro={
        cast:13, apex:103, hit:_hit, lift:_lift, pass:_pass, returnAt:_music,
        landed:_music+38, seedAt:_music+50, eclipse:_music+64, covered:_music+89,
        quote:_music+102, shout:_music+152, quoteEnd:_music+255,
        title:_music+267, titleEnd:_music+379, reverse:_music+392, revealed:_music+426,
        fissure:_music+456, fork:_music+501, spineEnd:_music+548, outerFork:_music+583,
        fracture:_music+652, narrow:_music+685, widen:_music+704, full:_music+711,
        baseHeight:42, beamSpan:52, anchored:false, fixed:false,
        shakeAt:-1, crown:_s.ice, halo:1, jaw:8
    };
    var _c=_s.intro;
    _s.lock=_c.full;
    // The supplied Phase 1 recording starts on the camera return. Its
    // two accents fall at +152 (the retort) and +711 (the breach).
    _s.cracks=[_c.fissure,_c.fork,_c.outerFork];
    _c.fromY=(_s.cy-CAMERA_Y)*GUI_SCALE/display_get_gui_height();
    _c.held=_s.player.equippedItem;
    // The entry sits clear of the player's health panel in the upper left.
    _c.x=.235;_c.y=.315;
}

function DoG_OpeningStep(_s){
    var _c=_s.intro,_t=_s.age;
    // Only retire this token's transient display. Keep the inventory icon,
    // original pose, use duration and all other actions untouched.
    if(_t>=_c.cast && _t<_c.hit && _s.player.showItem==_s.icon)
        _s.player.showItem=_s.art.vacant;
    var _w=display_get_gui_width()/GUI_SCALE,_h=display_get_gui_height()/GUI_SCALE;
    // The item leaves the native raised pose on a fixed vertical axis.
    // Neither aiming nor walking afterwards can drag the beam sideways.
    if(_t<_c.cast){
        _c.siteX=round(_s.player.x);
        _c.groundY=round(_s.player.y-_c.baseHeight);
    }
    if(_t>=_c.lift && _t<_c.landed+3){
        // The downward pan is visible through the receding star layer.
        // Re-project the current player every step, including while walking.
        var _rise=sqr(clamp((_t-_c.lift)/(_c.pass-_c.lift),0,1));
        _rise*=1-DoG_Smooth((_t-_c.returnAt)/(_c.landed-_c.returnAt));
        var _base=_s.player.y-6-_c.fromY*_h;
        camera_set_view_pos(view_get_camera(0),CAMERA_X,round(_base-_rise*_h*.61));
    }
    if(_c.fixed)return;
    // Project the framing point only until the first visible crack. From
    // that moment the whole tear and its exit plane stay in world space.
    if(!_c.anchored){
        _s.gx=CAMERA_X+_c.x*_w;_s.gy=CAMERA_Y+_c.y*_h;
        _s.hx=_s.gx;_s.hy=_s.gy;
        _s.track[0].px=_s.gx;_s.track[0].py=_s.gy;
        _c.anchored=_t>=_c.fissure;
    }
    // Commit while the narrow lips are under tension. Keep the same
    // fourteen-tick warning even with the new fast separation.
    if(_t>=_c.full-14){
        _c.fixed=true;
        var _p=_s.player;
        var _span=point_distance(_s.gx,_s.gy,_p.x,_p.y-6);
        _s.dir=point_direction(_s.gx,_s.gy,_p.x,_p.y-6);
        _s.snapAt=max(0,_span-28*_s.bodyScale);
        _s.dashLength=_span+138;
    }
}

function DoG_OpeningShake(_s){
    var _c=_s.intro;
    if(_c.shakeAt<0)_c.shakeAt=_s.age;
    var _t=_s.clock-_c.full;
    var _power=variable_global_get("__USER_OPTIONS").screenshake;
    if(_t>=12 || _power<=0)return;
    var _amp=3.65*_power*sqr(1-_t/12);
    var _dx=_amp*dcos(_s.launchDir)*dcos(53*_t);
    var _dy=-_amp*dsin(_s.launchDir)*dcos(53*_t-21);
    camera_set_view_pos(view_get_camera(0),CAMERA_X+round(_dx),CAMERA_Y+round(_dy));
}

function DoG_RelicPoint(_s,_time){
    var _c=_s.intro;
    var _v=clamp((_time-_c.cast)/(_c.apex-_c.cast),0,1);
    var _travel=1-sqr(1-_v)*(1+1.25*_v);
    var _y=lerp(_c.groundY+_c.baseHeight-22,_c.groundY-_c.beamSpan,_travel);
    var _hover=max(0,_time-_c.apex);
    _y-=1.6*dsin(_hover*5)*DoG_Smooth(_hover/10);
    return [_c.siteX,round(_y)];
}

// Keep the original skyward beam. The lower branch and contact patch
// share the same fixed point on the terrain.
function DoG_Signal(_s,_x,_y,_age){
    if(_age<=0)return;
    var _art=_s.art;
    var _intensity=DoG_Smooth(_age/5);
    var _wide=DoG_Smooth((_age-4)/23);
    var _top=lerp(_y,CAMERA_Y-260,DoG_Smooth(_age/7));
    var _length=_y-_top;
    var _ground=_s.intro.groundY;
    var _bottom=lerp(_y,_ground,DoG_Smooth(_age/6));
    var _land=DoG_Smooth((_age-5)/5);
    var _aura=.71+.29*_wide;
    if(_land>0)draw_sprite_ext(_art.landingLight,0,_x,_ground,1,1,0,c_white,_land);
    draw_sprite_ext(_art.shaftAura,0,_x,(_top+_bottom)*.5,_aura,(_bottom-_top)/4,0,c_white,_intensity);

    var _swell=DoG_Smooth((_age-53)/31);
    var _size=2+_wide*(6+.77*dsin(_age*5)+1.42*_swell);
    var _blend=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    var _outer=.93+.67*_wide,_inner=.38+.33*_wide;
    draw_sprite_part_ext(_art.glow,0,0,0,200,100,_x-100*_outer,_top,_outer,_length/100,_s.violet,.38*_intensity);
    draw_sprite_part_ext(_art.glow,0,0,0,200,100,_x-100*_inner,_top,_inner,_length/100,_s.aqua,.35*_intensity);
    var _lower=(_bottom-_y)/100;
    draw_sprite_part_ext(_art.glow,0,0,100,200,100,_x-100*_outer,_y,_outer,_lower,_s.violet,.38*_intensity);
    draw_sprite_part_ext(_art.glow,0,0,100,200,100,_x-100*_inner,_y,_inner,_lower,_s.aqua,.35*_intensity);
    for(var _i=0;_i<9;_i++){
        var _u=_i/8;
        var _w=_size*(1.4+5.7*_u);
        draw_set_color(_i mod 2==0?_s.aqua:_s.violet);
        draw_set_alpha((.05-.039*_u)*_intensity);
        draw_triangle(_x-_w*1.65,_top,_x+_w*1.65,_top,_x,_y,false);
    }
    DoG_Line(_x,_bottom,_x,_top,_size*2.3,_s.aqua,.38*_intensity);
    DoG_Line(_x,_bottom,_x,_top,_size*1.37,_s.ice,.98*_intensity);
    DoG_Line(_x,_bottom,_x,_top,_size*.65,c_white,_intensity);
    for(var _j=0;_j<34;_j++){
        var _u=frac(_j*.618+_age*(.016+(_j mod 5)*.0032));
        var _px=_x+dsin(_j*137+_age*6)*(6+31*_u)*(1+.80*_wide);
        var _py=_y-_u*253;
        var _tone=_j mod 3?_s.aqua:_s.pink;
        var _a=_intensity*dsin(180*_u);
        draw_sprite_ext(_art.streak,0,_px,_py,.14,.19+.38*_u,0,_tone,.89*_a);
        if(_j mod 5==0)draw_sprite_ext(_art.flare,0,_px,_py,.48,.48,0,_s.ice,_a);
    }
    // A short flash travels sideways on the floor. Dust lifts from that
    // single contact patch, independent of the actor and the trajectory.
    if(_land>0){
        var _fall=clamp((_age-6)/32,0,1);
        var _spread=1-sqr(1-_fall);
        draw_sprite_ext(_art.flash,0,_x,_ground,1.04+.25*_spread,.12,0,_s.ice,.53*_land);
        draw_sprite_ext(_art.spark,0,_x,_ground,.85,.34,0,_s.aqua,.92*_land);
        draw_sprite_ext(_art.ring,0,_x,_ground,1.64*_spread,.44*_spread,0,_s.aqua,.45*_land*(1-_fall));
        for(var _n=0;_n<22;_n++){
            var _v=_n*137.5+22;
            var _u=frac(_n*.51+(_age-6)*.026);
            var _r=8+(20+(_n*17 mod 33))*_u;
            var _dx=_x+lengthdir_x(_r,_v),_dy=_ground+lengthdir_y(_r*.21,_v)-sqr(_u)*28;
            var _tone=_n mod 3?_s.aqua:_s.lilac;
            draw_sprite_ext(_art.flare,0,_dx,_dy,.26,.32,_v,_tone,_land*dsin(180*_u));
        }
    }
    var _wave=clamp(_age/22,0,1);
    draw_sprite_ext(_art.ring,0,_x,_y,2.45*_wave,.83*_wave,0,_s.aqua,1-_wave);
    draw_sprite_ext(_art.flash,0,_x,_y,1.47,.37,0,_s.ice,.45*(1-_wave));
    gpu_set_blendmode_ext_sepalpha(_blend[0],_blend[1],_blend[2],_blend[3]);
}

function DoG_Cast(_s){
    var _c=_s.intro,_t=_s.age,_art=_s.art;
    if(_t<_c.cast)return;
    var _p=DoG_RelicPoint(_s,_t),_x=_p[0],_y=_p[1];
    var _rise=clamp((_t-_c.cast)/(_c.hit-_c.cast),0,1);
    var _gather=DoG_Smooth((_t-_c.apex)/(_c.hit-_c.apex));
    var _power=DoG_Smooth((_t-_c.cast)/(_c.apex-_c.cast));
    var _ignite=DoG_Smooth((_t-_c.hit)/8);
    DoG_Bloom(_art,_x,_y,.32+1.17*_power,_s.violet,.34);
    if(_t>_c.cast && _t<_c.apex){
        for(var _side=-1;_side<=1;_side+=2){
            var _px=_x,_py=_y;
            for(var _j=1;_j<=10;_j++){
                var _at=max(_c.cast,_t-_j*1.17);
                var _b=DoG_RelicPoint(_s,_at);
                var _dx=_side*dsin(18*_at)*5;
                DoG_Line(_px,_py,_b[0]+_dx,_b[1],1.45,_side<0?_s.aqua:_s.magenta,(1-_j/11)*(1-_power));
                _px=_b[0]+_dx;_py=_b[1];
            }
        }
    }
    if(_power>0){
        for(var _i=0;_i<24;_i++){
            var _u=frac(_i*.618+_t*.022);
            var _a=_i*137.5+_u*74+_t*1.4;
            var _r=15+62*(1-_u)*(1-.39*_gather*(1-_ignite));
            var _px=_x+lengthdir_x(_r,_a),_py=_y+lengthdir_y(_r*.67,_a);
            var _alpha=dsin(180*_u)*_power;
            draw_sprite_ext(_art.flare,0,_px,_py,.32,.32,_a,_i mod 2?_s.pink:_s.ice,_alpha);
        }
        // Both sheets store intensity in RGB with opaque black corners.
        var _blend=gpu_get_blendmode_ext_sepalpha();
        gpu_set_blendmode(bm_add);
        draw_sprite_ext(_art.hoop,0,_x,_y,.43*_power,.17*_power,14,_s.aqua,.51*_power);
        draw_sprite_ext(_art.swipe,0,_x,_y,.63*_power,.63*_power,-_t*5.5,_s.lilac,.22*_power);
        gpu_set_blendmode_ext_sepalpha(_blend[0],_blend[1],_blend[2],_blend[3]);
    }
    DoG_Signal(_s,_x,_y,_t-_c.hit);
    var _frame=floor(71*_rise);
    if(_rise>=1){
        var _since=_t-_c.hit;
        _frame=72+floor(_since*(.72+.16*_since/(_since+12))) mod 36;
    }
    var _k=1+.065*_gather+.105*_ignite;
    draw_sprite_ext(_art.relic,_frame,_x,_y,_k,_k,0,c_white,1);
    if(_power>0){
        draw_sprite_ext(_art.spark,0,_x,_y,.45,.45,0,_s.pink,.89*_power);
        draw_sprite_ext(_art.flare,0,_x,_y,.48+.68*_ignite,.48+.68*_ignite,_t*4,_s.ice,_power);
    }
}

function DoG_Intro(_s){
    if(_s.age<_s.intro.pass)DoG_Cast(_s);
    if(_s.age>=_s.intro.fissure)DoG_BreakThrough(_s);
}
