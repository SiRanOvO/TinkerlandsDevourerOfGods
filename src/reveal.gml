// One radius function in both directions. The fully covered interval
// bypasses all world and HUD drawing, including the gaps between lines.
function DoG_Iris(_w,_h,_u){
    if(_u<=0)return;
    var _x=_w*.5,_y=_h*.5;
    var _r=2+(sqrt(_x*_x+_y*_y)+4)*sqr(_u)*(1.55-.55*_u);
    var _px=_x+_r,_py=_y;
    draw_set_alpha(1);draw_set_color(c_black);
    for(var _i=1;_i<=96;_i++){
        var _ax=_x+_r*dcos(_i*3.75),_ay=_y+_r*dsin(_i*3.75);
        draw_triangle(_x,_y,_px,_py,_ax,_ay,false);
        _px=_ax;_py=_ay;
    }
}

function DoG_ChallengeLine(_s,_text,_time,_y,_size,_alpha,_urgent){
    if(_time<=0 || _alpha<=0)return;
    var _run=DoG_Run(_s,_text),_w=display_get_gui_width();
    var _cap=_w*(_urgent?.84:.66);
    var _scale=_s.textScale(_size);
    if(_run.width*_scale>_cap){
        _size*=_cap/(_run.width*_scale);
        _scale=_s.textScale(_size);
    }
    var _beat=_time*.245,_tick=floor(_beat);
    var _mix=DoG_Smooth(_beat-_tick);
    var _energy=1-DoG_Smooth((_time-8)/65);
    var _jitter=(_urgent?.49+.62*_energy:0)*_size;
    for(var _i=0;_i<array_length(_run.glyphs);_i++){
        var _g=_run.glyphs[_i];
        if(_g.letter==" ")continue;
        var _f=_g.at/_run.width;
        var _x=_w*.5+(_g.at-_run.width*.5)*_scale;
        var _dy=0;
        var _tone=merge_color(_s.ice,_s.lilac,.15+.24*_f);
        if(_urgent){
            // Independent short impulses with no drifting baseline.
            var _r=143*_tick+97*_i+40*dsin(_tick*113+_i*79);
            var _next=143*(_tick+1)+97*_i+40*dsin((_tick+1)*113+_i*79);
            _x+=.63*_jitter*lerp(dcos(_r),dcos(_next),_mix);
            _dy=_jitter*lerp(dsin(_r),dsin(_next),_mix);
            var _flicker=.5+.5*dsin(_time*3.35-247*_f);
            _tone=merge_color(_s.aqua,_s.magenta,_flicker);
            _tone=merge_color(_tone,c_white,.22+.60*(1-DoG_Smooth(_time/20)));
        }
        var _gx=round(_x),_gy=round(_y+_dy);
        GUI.DrawText(_gx,_gy,_g.letter,5,_tone,_alpha,_size);
    }
}

function DoG_Challenge(_s,_t){
    var _c=_s.intro,_z=GUI_SCALE,_x=display_get_gui_width()*.5,_y=display_get_gui_height()*.5;
    var _line=_s.lines[0][_s.cn?1:0],_cut=string_pos("|",_line);
    var _first=string_copy(_line,1,_cut-1),_reply=string_delete(_line,1,_cut);
    var _time=_t-_c.shout;
    var _fade=DoG_Smooth((_c.quoteEnd-_t)/23);
    var _low=DoG_Smooth((_t-_c.quote)/12)*(1-.36*DoG_Smooth(_time/18))*_fade;
    DoG_ChallengeLine(_s,_first,_t-_c.quote,_y-19*_z,1.34*_z,_low,false);
    if(_time<=0)return;
    var _echo=1-DoG_Smooth(_time/18);
    if(_echo>0){
        var _blend=gpu_get_blendmode_ext_sepalpha();
        gpu_set_blendmode(bm_add);
        draw_sprite_ext(_s.art.flash,0,_x,_y+11*_z,(.58+1.7*(1-_echo))*_z,.22*_z,0,_s.violet,.28*_echo);
        for(var _i=0;_i<2;_i++){
            var _side=_i==0?-1:1;
            var _dx=(41+166*(1-_echo))*_z;
            draw_sprite_ext(_s.art.streak,0,_x+_side*_dx,_y+11*_z,.32*_z,1.19*_z,90,_i?_s.magenta:_s.aqua,_echo);
        }
        gpu_set_blendmode_ext_sepalpha(_blend[0],_blend[1],_blend[2],_blend[3]);
    }
    var _size=(1.32+.69*DoG_Smooth(_time/7)+.16*dsin(min(1,_time/15)*180))*_z;
    DoG_ChallengeLine(_s,_reply,_time,_y+11*_z,_size,DoG_Smooth(_time/5)*_fade,true);
}

// These strips are the actual XNB glyph masks. Color travels across the
// ink, while the bounding boxes and anchor points stay perfectly still.
function DoG_NameRow(_s,_sprite,_cy,_h,_maxWidth,_t,_a,_phase){
    var _w=sprite_get_width(_sprite),_height=sprite_get_height(_sprite);
    var _scale=min(_h/_height,_maxWidth/_w);
    var _left=round((display_get_gui_width()-_w*_scale)*.5);
    var _top=round(_cy-_height*_scale*.5);
    var _extent=1-DoG_Smooth((_t-3)/26);
    var _radius=(.95+14*_extent)*GUI_SCALE;
    var _tone=merge_color(_s.aqua,_s.magenta,.5+.5*dsin(_phase+_t*4));
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    for(var _i=0;_i<4;_i++){
        var _x=_left+lengthdir_x(_radius,90*_i),_y=_top+lengthdir_y(_radius,90*_i);
        draw_sprite_ext(_sprite,0,_x,_y,_scale,_scale,0,_tone,_a*(.095+.28*_extent));
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    for(var _i=0;_i<_w;_i+=4){
        var _angle=459*_i/_w-_t*4.25+_phase;
        var _m=.5+.5*dsin(_angle);
        var _color=merge_color(_s.aqua,_s.magenta,_m);
        var _shine=max(0,dcos(_angle-28));
        _color=merge_color(_color,c_white,.05+.45*sqr(sqr(_shine)));
        var _x0=round(_left+_i*_scale);
        var _span=min(4,_w-_i);
        var _width=round(_left+(_i+_span)*_scale)-_x0;
        draw_sprite_part_ext(_sprite,0,_i,0,_span,_height,_x0,_top,_width/_span,_scale,_color,_a);
    }
}

function DoG_NameCard(_s,_t){
    var _c=_s.intro,_z=GUI_SCALE;
    var _w=display_get_gui_width(),_y=display_get_gui_height()*.5;
    var _a=DoG_Smooth(_t/18)*DoG_Smooth((_c.titleEnd-_c.title-_t)/26);
    var _rank=_s.cn?_s.art.cardrankCN:_s.art.cardrankEN;
    var _name=_s.cn?_s.art.cardnameCN:_s.art.cardnameEN;
    gpu_set_texfilter(true);
    DoG_NameRow(_s,_rank,_y-25*_z,16.5*_z,_w*.46,_t,_a,67);
    DoG_NameRow(_s,_name,_y+12.5*_z,37*_z,_w*.72,_t,_a,0);
    gpu_set_texfilter(false);
}

function DoG_Curtain(_s){
    var _c=_s.intro,_t=_s.age;
    var _w=display_get_gui_width(),_h=display_get_gui_height();
    if(_t<_c.seedAt){
        var _f=DoG_Smooth((_t-_c.lift-5)/(_c.pass-_c.lift-5))*
            (1-DoG_Smooth((_t-_c.returnAt)/(_c.landed-_c.returnAt)));
        if(_f>0){
            DoG_DeepSky(_s,_t,_f);
            // Keep the prop legible until the sky covers the world. Flight
            // has already advanced when the cloud layer reveals the animal.
            DoG_SkyPass(_s,_t,_f);
        }
        return;
    }
    if(_t<_c.covered){
        // Land first. A pinprick grows to about five world pixels, hangs
        // for four ticks and pulls the rest of the field into darkness.
        var _seed=.085*DoG_Smooth((_t-_c.seedAt)/(_c.eclipse-_c.seedAt-4));
        var _u=clamp((_t-_c.eclipse)/(_c.covered-_c.eclipse),0,1);
        DoG_Iris(_w,_h,_seed+.915*_u*(.48+.52*_u));
        return;
    }
    if(_t>=_c.reverse){
        if(_t<_c.revealed)DoG_Iris(_w,_h,(_c.revealed-_t)/(_c.revealed-_c.reverse));
        return;
    }
    draw_set_alpha(1);draw_set_color(c_black);
    draw_rectangle(-1,-1,_w+1,_h+1,false);
    if(_t>=_c.quote && _t<_c.quoteEnd)DoG_Challenge(_s,_t);
    if(_t>=_c.title && _t<_c.titleEnd)DoG_NameCard(_s,_t-_c.title);
}

// The small slit holds its width as the surrounding field pulls inward.
// The large opening accelerates out of this held pose without overshoot.
function DoG_BreakThrough(_s){
    var _c=_s.intro,_t=_s.age;
    var _x=_s.gx,_y=_s.gy;
    // Seven links grow on each side of the impact. The central fissure,
    // outer cracks, first opening and final snap all have separate beats.
    var _f=clamp((_t-_c.fissure)/(_c.spineEnd-_c.fissure),0,1);
    var _peel=DoG_Smooth((_t-_c.fracture)/(_c.narrow-_c.fracture));
    var _burst=clamp((_t-_c.widen)/(_c.full-_c.widen),0,1);
    var _pressure=_peel*(1-_burst);
    var _open=.006*_f+.178*_peel+.816*_burst;
    var _gather=clamp((_t-_c.narrow)/(_c.widen-_c.narrow),0,1);
    var _load=DoG_Smooth(_gather);
    var _tilt=-24;
    if(_load>0 && _burst==0){
        var _k=1-_gather*_gather;
        for(var _i=0;_i<16;_i++){
            var _side=_i mod 2?-1:1;
            var _ang=_tilt+(_side<0?180:0)+52*dsin(_i*115);
            var _d=13+(60+(_i*23 mod 71))*_k;
            var _px=_x+lengthdir_x(_d,_ang),_py=_y+lengthdir_y(_d,_ang);
            var _l=4+17*_load;
            var _tone=_side<0?_s.aqua:_s.magenta;
            DoG_Line(_px,_py,_px+lengthdir_x(_l,_ang),_py+lengthdir_y(_l,_ang),1,_tone,.58*_load);
            draw_sprite_ext(_s.art.flare,0,_px,_py,.24,.24,_ang,_s.ice,_load);
        }
    }
    DoG_Rend(_s,_x,_y,_f,_open,1.12,_tilt,1);
    if(_pressure>0){
        var _k=.26+.18*_f+.24*_pressure;
        DoG_Bloom(_s.art,_x,_y,_k,_s.violet,.42);
    }
    // A single compression glint. It clears the middle before the head exits.
    var _flash=_load*(1-DoG_Smooth(_burst));
    var _hot=.26+.18*_f+.43*_pressure;
    draw_sprite_ext(_s.art.flare,0,_x,_y,_hot,_hot*1.5,_tilt,_s.ice,.8*_f*(1-_burst));
    if(_flash>0){
        var _old=gpu_get_blendmode_ext_sepalpha();
        gpu_set_blendmode(bm_add);
        draw_sprite_ext(_s.art.flash,0,_x,_y,.24+1.03*_flash,.13,_tilt,_s.ice,.68*_flash);
        draw_sprite_ext(_s.art.flash,0,_x,_y,.58,.13,_tilt+90,_s.aqua,.63*_flash);
        gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    }
}

// The ejection origins are the same bank vertices as the opening geometry.
// First a moving ridge of light, then solid fragments with individual inertia.
function DoG_TornEdge(_s,_x,_y,_i,_side,_tilt,_tone,_time){
    var _f=_i-7,_dist=abs(_f);
    var _pulse=1-DoG_Smooth(abs(_time+3.5-.76*_dist)/5);
    var _angle=_tilt+(_side<0?180:0)-_side*_f*7.7;
    if(_pulse>0){
        var _len=12+29*_pulse;
        var _dx=lengthdir_x(_len,_angle),_dy=lengthdir_y(_len,_angle);
        var _w=.098*_pulse;
        draw_set_color(_tone);draw_set_alpha(.54*_pulse);
        draw_triangle(_x-_dy*_w,_y+_dx*_w,_x+_dy*_w,_y-_dx*_w,_x+_dx,_y+_dy,false);
        DoG_Line(_x,_y,_x+_dx*.61,_y+_dy*.61,1.12,_s.ice,.81*_pulse);
        draw_sprite_ext(_s.art.flare,0,_x,_y,.7*_pulse,.7*_pulse,_tilt,_s.ice,_pulse);
    }
    if(_time<0 || _dist>=7)return;
    var _seed=(_i*53+_side*17+91) mod 127;
    var _life=12+_seed mod 9;
    var _u=_time/_life;
    if(_u>=1)return;
    // Fan the inner right side around the jaw so it stays easy to follow.
    if(_side>0 && _dist<3)_angle+=_f<0?26:-32;
    var _v=_angle+10*dsin(_seed*24);
    var _run=(_seed*.83+41)*(1-power(1-_u,3));
    var _xx=_x+lengthdir_x(_run,_v);
    var _yy=_y+lengthdir_y(_run,_v)+23*_u*_u;
    var _alpha=1-DoG_Smooth((_u-.22)/.78);
    var _w=(4+_seed mod 9)*(1-.71*_u);
    var _turn=_v+_side*(100+_seed)*_u;
    var _dx=lengthdir_x(_w,_turn),_dy=lengthdir_y(_w,_turn);
    var _ax=_xx+_dx*1.31,_ay=_yy+_dy*1.31;
    var _bx=_xx-_dx+_dy*.66,_by=_yy-_dy-_dx*.66;
    var _cx=_xx-_dx*.41-_dy*.58,_cy=_yy-_dy*.41+_dx*.58;
    var _trail=min(_run,46*sqr(1-_u));
    var _tx=_xx-lengthdir_x(_trail,_v),_ty=_yy-lengthdir_y(_trail,_v);
    DoG_Line(_tx,_ty,_xx,_yy,1.6,_tone,_alpha*.83);
    draw_set_color(_s.abyss);draw_set_alpha(_alpha);
    draw_triangle(_ax,_ay,_bx,_by,_cx,_cy,false);
    draw_set_color(_tone);draw_set_alpha(_alpha*.52);
    draw_triangle(_ax,_ay,_xx,_yy,_cx,_cy,false);
    DoG_Line(_ax,_ay,_cx,_cy,1.19,_s.ice,_alpha);
    if(_i mod 2==0)draw_sprite_ext(_s.art.flare,0,_xx,_yy,.29,.29,_turn,_s.ice,_alpha);
}
