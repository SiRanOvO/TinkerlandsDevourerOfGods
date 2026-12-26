function DevourerOfGods_Texture(_w,_h,_ox,_oy,_frames,_encoded) {
    var _packed=buffer_base64_decode(_encoded),_pixels=buffer_decompress(_packed);
    buffer_delete(_packed);
    var _surface=surface_create(_w,_h),_sprite=-1;
    for(var _i=0;_i<_frames;_i++){
        buffer_set_surface(_pixels,_surface,_i*_w*_h*4);
        if(_i==0)_sprite=sprite_create_from_surface(_surface,0,0,_w,_h,false,false,_ox,_oy);
        else sprite_add_from_surface(_sprite,_surface,0,0,_w,_h,false,false);
    }
    surface_free(_surface);buffer_delete(_pixels);
    return _sprite;
}

function DoG_Line(_x1,_y1,_x2,_y2,_w,_color,_alpha){
    draw_set_color(_color);draw_set_alpha(_alpha);
    draw_line_width(_x1,_y1,_x2,_y2,_w);
}

// BloomCircle is a luminance texture (including opaque black corners).
function DoG_Bloom(_art,_x,_y,_size,_tone,_opacity) {
    var _blend=gpu_get_blendmode_ext_sepalpha();
    // Light adds RGB only. Adding its opaque source alpha too leaves a
    // square when this pass is later composited over an intake.
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    draw_sprite_ext(_art.glow,0,_x,_y,_size,_size,0,_tone,_opacity);
    gpu_set_blendmode_ext_sepalpha(_blend[0],_blend[1],_blend[2],_blend[3]);
}

// The exit's dark aperture silhouettes the entering plates. Keep the
// large transparent halo without bleaching the spiral arms at the center.
function DoG_Portal(_s,_x,_y,_radius,_opacity) {
    if(_radius<=0 || _opacity<=0)return;
    var _a=_radius,_art=_s.art,_rot=3.55*_s.clock;
    var _k=(512*3.5/3/320)*_a;
    var _prev=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(_art.spiral,0,_x,_y,_k,_k*.86,_rot,_s.lilac,.23*_opacity);
    gpu_set_blendmode_ext_sepalpha(_prev[0],_prev[1],_prev[2],_prev[3]);
    draw_set_color(_s.navy);draw_set_alpha(.94*_opacity);
    draw_ellipse(_x-100*_a,_y-84*_a,_x+100*_a,_y+84*_a,false);
    DoG_Vortex(_s,_x,_y,_a,_opacity);
    for(var _i=0;_i<14;_i++){
        var _u=frac((_i*19+_s.clock)/74),_d=(145-64*_u)*_a;
        var _v=_i*137+_rot*.67+_u*65;
        var _tone=_i mod 2?_s.pink:_s.cyan;
        var _xx=_x+lengthdir_x(_d,_v),_yy=_y+lengthdir_y(_d*.78,_v);
        draw_sprite_ext(_art.streak,0,_xx,_yy,.23,.24,_v,_tone,_a*_opacity*dsin(_u*180));
    }
}

// A shared, short cold flash expires even when the hosts are gone.
function DoG_Armor(_s){
    return merge_color(merge_color(c_white,_s.ice,.045*_s.hitGlow),_s.aqua,.28*_s.air);
}

function DoG_Head(_s,_x,_y,_r,_size,_a) {
    var _shadow=_s.mode=="unseal";
    var _m=_s.star;
    var _art=_s.art,_two=_shadow || _s.phase==2,_tint=_shadow?_s.intro.crown:DoG_Armor(_s);
    var _rim=_shadow?_s.ice:_tint,_light=_shadow?_s.intro.halo:1;
    // A short recessed collar joins the emerging head to the portal until
    // the first live segment crosses the lip. The collar has no hitbox.
    if (_s.mode=="rush" && _s.distance<_s.front+55){
        var _offset=min(_s.distance,_s.front);
        var _neckX=_x+dsin(_r)*_offset, _neckY=_y+dcos(_r)*_offset;
        var _cover=1-_s.chain[1].fade;
        draw_sprite_ext(_two?_art.plate2:_art.plate,0,_neckX,_neckY,_size,_size,_r,_tint,.74*_a*_cover*(1-_m));
        if(_m>0)DoG_PhantomPlate(_s,false,_neckX,_neckY,_r,_m*_cover*_a,1);
        DoG_Bloom(_art,_neckX,_neckY,.65,_s.cyan,.57*_a*_cover);
    }
    var _phantom=.43*_s.bodyScale;
    var _lit=_s.mode=="rush" && !is_undefined(_s.realm);
    var _open=_shadow?_s.intro.jaw:_s.jaw,_sine=dsin(_open);
    var _ash=_s.mode=="death"?DoG_DissolveStep(_s,_s.chain[0]):-1;
    var _span=(_two?42:28)+24*_sine;
    var _dx=_span*dcos(_open)*_size;
    var _dy=((_two?44:8)+_sine*((_two?30:-6)-_span))*_size;
    var _pulse=.79+.2*dsin(_s.clock*4);
    // Offsets rotate with the jaw. The crown conceals the two hinge seams.
    for(var _sign=-1;_sign<=1;_sign+=2) {
        var _jx=_x-_dx*_sign*dcos(_r)-_dy*dsin(_r);
        var _jy=_y+_dx*_sign*dsin(_r)-_dy*dcos(_r);
        if(_s.burst>0 && _m<1)DoG_DashJaw(_s,_jx,_jy,_r+_open*_sign,_sign,_size,_a*(1-_m));
        draw_sprite_ext(_two?_art.jaw2:_art.jaw,0,_jx,_jy,_size*_sign,_size,_r+_open*_sign,_tint,_a*(1-_m));
        draw_sprite_ext(_two?_art.jaw2Glow:_art.jawGlow,0,_jx,_jy,_size*_sign,_size,_r+_open*_sign,_rim,_a*_pulse*_light*(1-_m));
        if(_m>0){
            var _reach=(58+_sine*(30-_span))*_phantom;
            var _bx=_x-_span*dcos(_open)*_phantom*_sign*dcos(_r)-_reach*dsin(_r);
            var _by=_y+_span*dcos(_open)*_phantom*_sign*dsin(_r)-_reach*dcos(_r);
            if(_s.burst>0)DoG_DashJaw(_s,_bx,_by,_r+_open*_sign,_sign,_phantom,_a*_m);
            if(_ash>=0)DoG_Dissolve(_s,_art.antiJawAsh,_ash,_bx,_by,_phantom*_sign,_phantom,_r+_open*_sign,_a);
            else draw_sprite_ext(_art.antiJaw,0,_bx,_by,_phantom*_sign,_phantom,_r+_open*_sign,c_white,_a*_m);
            if(_lit)draw_sprite_ext(_art.antiJawRim,0,_bx,_by,_phantom*_sign,_phantom,_r+_open*_sign,c_white,_a);
        }
    }
    if(_ash>=0){
        DoG_Dissolve(_s,_art.antiHeadAsh,_ash,_x,_y,_phantom,_phantom,_r,_a);
        return;
    }
    draw_sprite_ext(_two?_art.head2:_art.head,0,_x,_y,_size,_size,_r,_tint,_a*(1-_m));
    draw_sprite_ext(_two?_art.head2C:_art.headC,0,_x,_y,_size,_size,_r,_rim,_a*_light*(1-_m));
    draw_sprite_ext(_two?_art.head2P:_art.headP,0,_x,_y,_size,_size,_r,_tint,_a*_light*(1-_m));
    if(_m>0){
        draw_sprite_ext(_art.antiHead,0,_x,_y,_phantom,_phantom,_r,c_white,_a*_m);
        draw_sprite_ext(_art.antiHeadLit,0,_x,_y,_phantom,_phantom,_r,_s.ice,_a*_m*_pulse);
        if(_lit)draw_sprite_ext(_art.antiHeadRim,0,_x,_y,_phantom,_phantom,_r,c_white,.78*_a);
        DoG_Bloom(_art,_x,_y,.66,_s.aqua,_a*_m*.49);
    }
}

function DoG_Pieces(_s){
    var _form=_s.star;
    var _art=_s.art,_two=_s.phase==2,_size=.5*_s.bodyScale,_tint=DoG_Armor(_s);
    var _left=CAMERA_X-74,_right=CAMERA_X+display_get_gui_width()/GUI_SCALE+74;
    var _top=CAMERA_Y-74,_bottom=CAMERA_Y+display_get_gui_height()/GUI_SCALE+74;
    var _panX=_s.mode=="death"?_s.panX:0,_panY=_s.mode=="death"?_s.panY:0;
    for(var _i=array_length(_s.chain)-1;_i>=0;_i--){
        var _b=_s.chain[_i];
        var _x=round(_b.px+_panX),_y=round(_b.py+_panY),_r=_b.dir-90;
        if(_s.mode=="death" && _b.shown && _i>0 && _s.age>=_b.breakAt){
            _x=_b.ashX;_y=_b.ashY;
        }
        if (!_b.shown || _x<_left || _x>_right || _y<_top || _y>_bottom)continue;
        var _alpha=_b.fade;
        if(_s.mode=="vanish")_alpha*=1-DoG_Smooth((_s.age-.39*_i)/31);
        if(_s.mode=="beams" || _s.mode=="circle" || _s.mode=="field")
            _alpha*=1-.18*DoG_Smooth(_s.orbitTime/62);
        if(_s.mode!="death")_alpha*=1-.29*_s.air;
        var _touch=1-DoG_Smooth((_s.clock-_b.lastHit)/8);
        if(_touch>0 && _s.mode!="death" && _s.mode!="bank"){
            draw_sprite_ext(_art.ring,0,_x,_y,.82-.42*_touch,.68-.30*_touch,_r,_s.ice,.75*_touch);
            draw_sprite_ext(_art.flare,0,_x,_y,.85*_touch,1.38*_touch,_r,_s.ice,.97*_touch);
        }
        if(_s.mode=="bank" && _two)_alpha*=.73+.27*DoG_Smooth(_s.age/29);
        if(_s.mode=="death"){
            var _age=_s.age-_b.breakAt;
            if(_age>=0){
                if(_i>0){
                    DoG_Splinters(_s,_b,_i,_age);
                    DoG_AfterDust(_s,_b,_i);
                }
                continue;
            }
            if(_i>0 && _age> -5)draw_sprite_ext(_art.spark,0,_x,_y,.83,.83,_r,_s.ice,1+_age/5);
        }
        if(_alpha<=0)continue;
        var _phantom=_alpha*_form;
        if(_i>0 && _form==1){
            DoG_PhantomPlate(_s,_b.last,_x,_y,_r,_phantom,_i);
            continue;
        }
        if(_i>0)_alpha*=1-_form*_form;
        var _pulse=.56+.4*dsin(_s.clock*5-_i*24);
        if (_i==0){
            if(_s.mode!="death" && _s.endAt-_s.distance<78)
                DoG_EnteringHead(_s,_x,_y,_r,_size,_alpha);
            else DoG_Head(_s,_x,_y,_r,_size,_alpha);
        }
        else if (_b.last) {
            draw_sprite_ext(_two?_art.tail2:_art.tail,0,_x,_y,_size,_size,_r,_tint,_alpha);
            draw_sprite_ext(_two?_art.tail2C:_art.tailC,0,_x,_y,_size,_size,_r,_tint,_alpha*_pulse);
            draw_sprite_ext(_two?_art.tail2P:_art.tailP,0,_x,_y,_size,_size,_r,_tint,_alpha);
        } else {
            draw_sprite_ext(_two?_art.plate2:_art.plate,0,_x,_y,_size,_size,_r,_tint,_alpha);
            if(_two)draw_sprite_ext(_art.plate2C,0,_x,_y,_size,_size,_r,c_white,_alpha);
            draw_sprite_ext(_two?_art.plate2P:_art.plateGlow,0,_x,_y,_size,_size,_r,_tint,_alpha*_pulse);
        }
        if(_i>0 && _phantom>0)DoG_PhantomPlate(_s,_b.last,_x,_y,_r,_phantom,_i);
        var _hot=_b.last||_i==0;
        var _energy=(_hot?.32:.18)*_alpha*_pulse;
        var _tone=_two?merge_color(_s.pink,_s.aqua,_form):_s.cyan;
        if(_energy>.065)DoG_Bloom(_art,_x,_y,_hot?.42:.29,_tone,_energy);
        if (_hot || _pulse>.83) {
            var _k=_hot?.35:.18;
            draw_sprite_ext(_art.spark,0,_x,_y,_k,_k,_r,_s.ice,_alpha*_pulse);
        }
    }
}

// The dashes occupy the same fixed normal, center and finite reach as the
// live beam. Neither the player's later movement nor the camera re-aims it.
function DoG_BeamGuide(_s,_r,_x,_y,_along,_tick,_key,_warn){
    var _left=_warn-_tick;
    var _p=DoG_Smooth(_tick/_warn),_glint=DoG_Smooth(1-_left/14);
    var _tone=_r.heavy?_s.magenta:_s.cyan;
    var _shift=_key*7.7+_tick*.21;
    var _wheel=_s.stage=="wheel";
    if(!_wheel){
        _shift+=.48*min(_tick,_s.trackFor)+.08*max(0,_tick-_s.trackFor);
        _glint=DoG_Smooth(1-_left/16);
    }
    var _step=_r.heavy?23:19,_drift=_shift mod _step;
    var _start=max(-_s.reach,_along-389),_stop=min(_s.reach,_along+389);
    var _w=(_r.heavy?_r.half*.5:4.6)*(1+.15*_glint);
    var _len=_step*(.61+.25*_p);
    var _locked=DoG_Smooth((_tick-_s.trackFor+5)/10);
    var _alpha=DoG_Smooth(_tick/(_wheel?12:5))*(.26+.07*_locked+.08*_glint);
    if(_wheel && !_r.heavy && array_length(_s.volley)>1)_alpha*=lerp(.50,.94,DoG_Smooth(1-_left/20+.8));
    if(!_wheel)_alpha*=1-(_r.heavy?.31:.43)*DoG_Smooth(1-_left/8);
    if(_r.heavy){
        // Broad, low pink haze behind the dashes remains visible when the
        // blue wall fires. It has no black core until the collision starts.
        _alpha*=1.31;
        var _band=2*_r.half/440*lerp(1.42,.88,_glint);
        draw_sprite_ext(_s.art.rayLight,0,_x,_y,_band*1.21,2*_s.reach/16,_r.a,_s.magenta,.62*_alpha);
        for(var _side=-1;_side<=1;_side+=2){
            var _off=_side*_r.half*(.93+1.18*(1-_glint));
            draw_sprite_ext(_s.art.rayLight,0,_x+_off*_r.nx,_y+_off*_r.ny,.007,
                2*_s.reach/16,_r.a,_s.pink,_alpha*(.21+.42*_glint));
        }
    }
    var _color=merge_color(_tone,_s.ice,.04+.22*_locked);
    for(var _u=floor((_start-_drift)/_step)*_step+_drift;_u<_stop;_u+=_step){
        var _lo=max(_start,_u),_hi=min(_stop,_u+_len);
        if(_lo>=_hi)continue;
        var _d=(_lo+_hi)*.5,_px=_x-_r.ny*_d,_py=_y+_r.nx*_d;
        var _light=.89+.08*dsin(_tick*2.1-abs(_d)*.78+_key*71);
        var _a=_alpha*_light;
        draw_sprite_ext(_s.art.dashGuide,0,_px,_py,_w*.066,(_hi-_lo)/56,_r.a,_tone,.11*_a);
        draw_sprite_ext(_s.art.dashGuide,0,_px,_py,_w/48,(_hi-_lo)/64,_r.a,_color,_a);
    }
}

// Calamity's laser wall uses a continuous soft profile with an inset
// shadow. Width at half intensity is 440 source pixels, the mask is 450.
function DoG_Ray(_s,_r,_x,_y,_time,_group){
    var _k=2*_r.half/440,_span=2*_s.reach/16;
    if(_time>=_group.live){
        // The first harmless frame loses the solid mask. Only spectral
        // light remains and its two edges meet on the original axis.
        var _t=(_time-_group.live)/_group.tail;
        var _scale=1-DoG_Smooth(_t);
        var _fade=(_r.heavy?.63:.35)*(1-_t);
        if(!is_undefined(_s.realm) && _s.mode=="gate" && _s.locked)_fade*=.32;
        var _tint=_r.heavy?_s.magenta:_s.ice;
        draw_sprite_ext(_s.art.rayLight,0,_x,_y,_k*.72*_scale,_span,_r.a,_tint,_fade);
        if(_r.heavy)draw_sprite_ext(_s.art.rayLight,0,_x,_y,_k*.24*_scale,_span,_r.a,_s.lilac,.77*_fade);
        return;
    }
    if(_r.heavy){
        DoG_FlareWall(_s,_r,_x,_y,_time);
        return;
    }
    // A brief lilac edge goes cold, letting the incoming pink cut read
    // independently. The depth of the live mark never depends on bloom.
    var _first=1-DoG_Smooth((_time-1)/6);
    var _color=merge_color(_s.ice,make_color_rgb(255,180,244),_first);
    var _level=.50+.27*_first;
    if(_s.stage=="wheel" && array_length(_s.volley)>1)_level*=.91;
    draw_sprite_ext(_s.art.rayLight,0,_x,_y,_k*(.83+.28*_first),_span,_r.a,_color,_level);
}

// One unbroken profile across the entire lane. Every shot holds a fixed
// heading. Only the harmless wake survives into the following pulse.
function DoG_Pinwheel(_s,_g,_t){
    var _art=_s.art,_x=_g.px,_y=_g.py;
    var _index=floor(max(0,_t)/_g.period),_age=max(0,_t) mod _g.period;
    var _light=DoG_Smooth((_t+_s.warn)/21);
    var _ahead=_t<0?0:1;
    var _scale=2*DoG_PulseHalf(0)/440,_span=2*_s.reach/16;
    for(var _i=(_g.oriented?6:0);_i>=_ahead;_i--){
        if(_index+_i>=_g.shots)continue;
        var _a=_g.axis+(_index+_i)*_g.angleStep;
        var _hot=clamp(1-(_i-(_t<0?0:_age/_g.period))/6,0,1);
        var _energy=(.046+.21*sqr(_hot))*(_i==0?1:DoG_Smooth((_t+_s.warn-10)/14));
        draw_sprite_ext(_art.rayLight,0,_x,_y,_scale*(1.25+.34*_hot),_span,_a,_s.magenta,_light*_energy);
        if(_hot>.72)draw_sprite_ext(_art.rayLight,0,_x,_y,_scale*.65,_span,_a,_s.magenta,_light*.23*_hot);
    }
    if(_t<0)return;
    for(var _j=1;_j>=0;_j--){
        var _slot=_index-_j;
        if(_slot<0 || _slot>=_g.shots)continue;
        var _elapsed=_age+_j*_g.period;
        var _fade=1-DoG_Smooth((_elapsed-_g.exposure)/11);
        var _angle=_g.axis+_slot*_g.angleStep;
        var _heat=DoG_Smooth((_elapsed-1)/8);
        var _live=_elapsed<_g.exposure;
        var _half=_live?_g.rays[0].half:DoG_PulseHalf(_elapsed);
        var _width=2*_half/450*_fade;
        var _tint=merge_color(_s.aqua,_s.magenta,_heat);
        draw_sprite_ext(_art.rayLight,0,_x,_y,_width*2.18,_span,_angle,_tint,.26*_fade);
        draw_sprite_ext(_art.rayLight,0,_x,_y,_width*1.43,_span,_angle,_tint,.77*_fade);
        draw_sprite_ext(_art.rayLight,0,_x,_y,_width*1.1,_span,_angle,_s.ice,.44*_fade);
        draw_sprite_ext(_art.pulseCore,0,_x,_y,_width,_span,_angle,c_white,_live?1:.76*_fade);
    }
    // The next charge crosses the active core at the fixed world pivot.
    if(_index+1<_g.shots){
        var _next=_g.axis+(_index+1)*_g.angleStep;
        draw_sprite_ext(_art.rayLight,0,_x,_y,_scale*.68,_span,_next,_s.magenta,.13+.12*_age/_g.period);
    }
}

function DoG_Lasers(_s) {
    var _viewX=CAMERA_X+display_get_gui_width()/GUI_SCALE*.5;
    var _viewY=CAMERA_Y+display_get_gui_height()/GUI_SCALE*.5;
    var _filter=gpu_get_texfilter();
    gpu_set_texfilter(true);
    // Draw the next charge first so a live ray always stays on top.
    for(var _i=array_length(_s.volley)-1;_i>=0;_i--){
        var _group=_s.volley[_i],_tick=DoG_VolleyTime(_s)-_group.delay;
        var _hitAge=_tick-_group.warn;
        if(_tick<0 || _hitAge>=_group.live+_group.tail)continue;
        if(_group.wheel){
            DoG_Pinwheel(_s,_group,_hitAge);
            continue;
        }
        for(var _j=0;_j<array_length(_group.rays);_j++){
            var _r=_group.rays[_j];
            var _x=_group.px+_r.nx*_r.offset,_y=_group.py+_r.ny*_r.offset;
            if(abs((_viewX-_x)*_r.nx+(_viewY-_y)*_r.ny)>397)continue;
            if(_hitAge>=0)DoG_Ray(_s,_r,_x,_y,_hitAge,_group);
            else{
                var _along=(_viewY-_y)*_r.nx-(_viewX-_x)*_r.ny;
                DoG_BeamGuide(_s,_r,_x,_y,_along,_tick,_j+_i*5,_group.warn);
            }
        }
    }
    // Put all narrow cores above the combined bloom. Every crossing
    // keeps both directions visible, even at the focus of the fan.
    for(var _i=0;_i<array_length(_s.volley);_i++){
        var _group=_s.volley[_i],_time=DoG_VolleyTime(_s)-_group.delay-_group.warn;
        if(_group.wheel || _time<0 || _time>=_group.live)continue;
        for(var _j=0;_j<array_length(_group.rays);_j++){
            var _r=_group.rays[_j],_k=2*_r.half/450;
            var _x=_group.px+_r.nx*_r.offset,_y=_group.py+_r.ny*_r.offset;
            if(_r.heavy){
                draw_sprite_ext(_s.art.pulseCore,0,_x,_y,_k,2*_s.reach/16,_r.a,c_white,.95);
                continue;
            }
            draw_sprite_ext(_s.art.rayShade,0,_x,_y,_k*.53,2*_s.reach/16,_r.a,_s.dark,.33);
            draw_sprite_ext(_s.art.rayShade,0,_x,_y,_k*.32,2*_s.reach/16,_r.a,_s.abyss,.78);
        }
    }
    gpu_set_texfilter(_filter);
}

function DoG_World(_s) {
    if(!is_undefined(_s.realm) && _s.realm.away)DoG_Beyond(_s);else DoG_Sky(_s);
    if(_s.mode=="fold" || _s.mode=="unfold"){DoG_Seam(_s);return;}
    if(_s.mode=="surge"){DoG_Forecast(_s);return;}
    if(_s.mode=="unseal"){DoG_Intro(_s);return;}
    if(_s.mode=="shift"){DoG_Between(_s);return;}
    if(!is_undefined(_s.tear))DoG_Fracture(_s);
    if(_s.mode=="gate"){
        if(!is_undefined(_s.realm)){DoG_Forecast(_s);return;}
        DoG_Gate(_s,1.03,26);
        if(_s.gateKind=="counter"){
            DoG_Breach(_s);
            DoG_Echo(_s);
            DoG_TearActor(_s);
        }else{
            var _warm=12+93*_s.age/_s.lock;
            DoG_ChargeStar(_s,_s.gx,_s.gy,_warm,_s.rebirth?.92:.79);
        }
        return;
    }
    if(_s.mode=="death" && _s.severed && _s.age<21){
        var _fade=1-DoG_Smooth(_s.age/21);
        DoG_Rend(_s,_s.gx,_s.gy,_fade,_fade,1.03,26,_fade);
    }
    var _source=_s.distance<_s.fromLag+105 && _s.mode!="death";
    if(_source){
        var _v=1-DoG_Smooth((_s.distance-_s.fromLag-50)/55);
        _v*=1-.38*DoG_Smooth((_s.distance-310)/390);
        var _size=_s.entry?1.12:1.03;
        var _seal=DoG_Smooth((_s.distance-_s.fromLag-34)/71);
        if(!is_undefined(_s.realm))DoG_Throat(_s,_s.gx,_s.gy,_v*(1-_seal),true);
        else if(abs(_s.gx-MY_PLAYER.x)<470 && abs(_s.gy-MY_PLAYER.y)<325)
            DoG_Rend(_s,_s.gx,_s.gy,1-_seal*.30,1-_seal,_size,_s.entry?-24:26,_v);
    }
    var _fall=_s.mode=="bank" || _s.mode=="sink";
    if(_fall){
        var _size=_s.mode=="bank"?DoG_Aperture(_s.age):1;
        DoG_Portal(_s,_s.sx,_s.sy,_size,1);
    }
    if(_s.returnGate && (_s.mode=="rush" || _s.mode=="slip"))DoG_ReceiveGate(_s);
    if(_s.wakeAge<8)DoG_ExitWake(_s);
    if(!is_undefined(_s.tear))DoG_TearActor(_s);
    if(_s.mode=="rush"){
        if(_s.entry || _s.gateKind=="counter")DoG_Breach(_s);
        else if(is_undefined(_s.realm))DoG_BreakStar(_s);
    }
    if(_s.stage=="finish" && _s.mode=="hunt")DoG_ReturnLight(_s);
    DoG_Wings(_s);
    DoG_Pieces(_s);
    if(_s.dive=="draw")DoG_Wind(_s);
    if(_s.biteAge<16)DoG_BiteSpray(_s);
    if(_s.inkAge<12)DoG_HitFlecks(_s);
    DoG_BoltArt(_s);
    if(_source && is_undefined(_s.realm) && _s.distance<_s.fromLag)DoG_Bloom(_s.art,_s.gx,_s.gy,.62,_s.cyan,.28);
    if(_fall)DoG_Bloom(_s.art,_s.sx,_s.sy,.56,_s.pink,.32*(_s.mode=="bank"?DoG_Aperture(_s.age):1));
    if(!is_undefined(_s.realm))DoG_Forecast(_s);
    if(_s.mode=="beams")DoG_Lasers(_s);
    if(_s.mode=="death"){
        if(_s.severed && _s.age<120)DoG_SeveredEdge(_s);
        DoG_FinalBurst(_s);
    }
}
