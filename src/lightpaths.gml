// A plume ends at its origin. Positive scale always extends backwards,
// including downward and diagonal shots. The hit point stays at x,y.
function DoG_Comet(_s,_x,_y,_dir,_length,_w,_color,_alpha){
    if(_length<=0 || _alpha<=0)return;
    var _a=_s.art;
    var _scale=_length/96;
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    draw_sprite_ext(_a.plume,0,_x,_y,_scale*1.09,_w*1.94,_dir,_color,.33*_alpha);
    draw_sprite_ext(_a.plume,0,_x,_y,_scale,_w,_dir,_color,.84*_alpha);
    draw_sprite_ext(_a.plume,0,_x,_y,_scale*.77,_w*.46,_dir,_s.lilac,.94*_alpha);
    draw_sprite_ext(_a.plume,0,_x,_y,_scale*.51,_w*.24,_dir,_s.ice,_alpha);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

function DoG_Eye(_s,_m){
    var _x=_m.px,_y=_m.py,_r=_m.dir,_t=_m.age;
    var _f=DoG_Smooth(_t/13)*DoG_Smooth((97-_t)/12);
    var _tense=DoG_Smooth((_t-31)/20);
    var _blast=DoG_Smooth((_t-78)/7);
    var _a=_s.art;
    var _k=_f*(.89+.22*_blast);
    var _open=_k*(1-.19*_tense+.42*_blast);
    // The dark opening points at the saved fan. Light runs around its
    // lips until lock, then contracts and discharges with the first bolt.
    DoG_Bloom(_a,_x,_y,.83,_s.violet,.75*_f);
    draw_sprite_ext(_a.littleGate,floor(_t/3) mod 12,_x,_y,_open,_k,_r,c_white,_f);
    var _focus=(_tense*.28+.27+.30*_blast)*_f;
    DoG_Bloom(_a,_x,_y,_focus,_s.magenta,.86*_f);
    draw_sprite_ext(_a.spark,0,_x,_y,_focus*.76,_focus*1.36,_r,_s.lilac,_f);
    draw_sprite_ext(_a.flare,0,_x,_y,1.41*_focus,.92*_focus,_r,_s.ice,_f);
    for(var _i=0;_i<8;_i++){
        var _u=frac(.618*_i+.022*_t);
        var _d=_r+137*_i+2*_t;
        var _dist=1.65-_u*.65;
        var _dx=18*_open*_dist*dcos(_d),_dy=-26*_k*_dist*dsin(_d);
        var _xx=_x+_dx*dcos(_r)+_dy*dsin(_r),_yy=_y-_dx*dsin(_r)+_dy*dcos(_r);
        var _color=_i mod 2?_s.pink:_s.aqua;
        draw_sprite_ext(_a.plume,0,_xx,_yy,.15,.23,_d+90+_r,_color,dsin(180*_u)*_f);
    }
}

// Twin swept edges flare from the jaw hinges and bow around the armour.
// The displaced rear points are eased toward the shoulders, so that the
// pressure fan trails off into the previous heading during a bank.
function DoG_Wings(_s){
    var _swoop=_s.dive=="run",_gate=_s.mode=="rush";
    var _chase=(_s.mode=="hunt" || DoG_Pursuing(_s)) && _s.runIn;
    if(!_chase && !_swoop && !_gate)return;
    if(_gate && _s.entry)return;
    if(_gate && !is_undefined(_s.realm)){DoG_Thrust(_s);return;}
    var _strength=_chase?DoG_Smooth((_s.speed-5.45)/2.7)*DoG_Smooth((_s.passEnd-_s.distance)/116):_s.burst;
    if(_strength<=.02)return;
    var _scale=_s.bodyScale*(_s.phase==1?1:1.27);
    var _reach=(_chase?131:(_gate?137:183))*_scale;
    if(_gate)_reach=min(_reach,_s.distance+15);
    var _d=_s.dir,_dx=dcos(_d),_dy=-dsin(_d);
    var _a=_s.art,_hot=_swoop?_s.aqua:(_s.star>.5?_s.aqua:_s.pink);
    var _cold=_swoop?_s.ocean:(_s.phase==1?_s.magenta:_s.lilac);
    var _bend=0;
    if(_s.chain[3].shown)_bend=clamp(angle_difference(_s.chain[3].dir,_d),-27,27);
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    for(var _side=-1;_side<=1;_side+=2){
        var _wing=(18+6*dsin(_s.jaw))*_scale;
        var _lastX=_s.hx+17*_scale*_dx-_side*_dy*_wing;
        var _lastY=_s.hy+17*_scale*_dy+_side*_dx*_wing;
        draw_sprite_ext(_a.flare,0,_lastX,_lastY,.92,.45,_d,_s.ice,.97*_strength);
        for(var _j=1;_j<=14;_j++){
            var _u=_j/14,_t=_u*_u;
            var _rad=_side*(_wing+_scale*(12*(1-sqr(1-_u))+8*dsin(169*_u)));
            var _angle=_d+_bend*.6*_t;
            var _lag=17*_scale-_reach*_u;
            var _px=_s.hx+lengthdir_x(_lag,_angle)-_dy*_rad;
            var _py=_s.hy+lengthdir_y(_lag,_angle)+_dx*_rad;
            var _v=_strength*(1-_u)*(.92+.08*dsin(_s.clock*10-113*_u));
            DoG_Line(_lastX,_lastY,_px,_py,2+10*(1-_u)*_scale,_cold,.19*_v);
            DoG_Line(_lastX,_lastY,_px,_py,1+4.1*(1-_u)*_scale,_hot,.77*_v);
            DoG_Line(_lastX,_lastY,_px,_py,1.45,_s.ice,.93*_v);
            _lastX=_px;_lastY=_py;
        }
        for(var _n=0;_n<11;_n++){
            var _u=frac(_n*.618+_s.clock*(_swoop?.064:.052));
            var _r=_side*(_wing+(7+_n*1.26)*_scale+.091*_u*_reach);
            var _lag=3-_reach*_u*.74;
            var _px=_s.hx+_lag*_dx-_dy*_r,_py=_s.hy+_lag*_dy+_dx*_r;
            var _alpha=_strength*dsin(180*_u)*(_gate?.67:1);
            var _aim=_d+_side*(3+4*dcos(_n*33));
            draw_sprite_ext(_a.plume,0,_px,_py,.51+.48*_u,.23+(_n mod 3)*.11,_aim,
                _n mod 3==0?_s.ice:_hot,.91*_alpha);
            if(_n mod 3==1)draw_sprite_ext(_a.flare,0,_px,_py,.49,.28,_aim,_s.ice,_alpha);
        }
    }
    draw_set_alpha(1);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

// The damage stripe always extends to +/- half. Collapse the light
// outside it rapidly, give the purple shoulder a beat, then let go.
function DoG_FlareWall(_s,_r,_x,_y,_t){
    var _extra=1;
    if(_t<2)_extra=lerp(1,.86,DoG_Smooth(_t/2));
    else if(_t<6)_extra=lerp(.86,.50,DoG_Smooth((_t-2)/4));
    else if(_t<10)_extra=lerp(.50,.45,DoG_Smooth((_t-6)/4));
    else _extra=lerp(.45,.32,DoG_Smooth((_t-10)/3));
    var _span=2*_s.reach/16,_w=_r.half;
    var _hot=1-DoG_Smooth((_t-1)/6);
    var _tone=merge_color(_s.cyan,_s.lilac,1-_hot);
    _tone=merge_color(_tone,_s.magenta,DoG_Smooth((_t-5)/7));
    var _size=2*_w/440;
    draw_sprite_ext(_s.art.rayLight,0,_x,_y,_size*(1+1.34*_extra),_span,_r.a,_tone,.72+.21*_extra);
    // The accent is emitted outwards once and then pulled back onto
    // the dangerous edge. Never sweep a second dark stripe through it.
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_one,bm_zero,bm_one);
    for(var _j=-1;_j<=1;_j+=2){
        var _d=_j*_w*(1+.18*_extra);
        var _px=_x+_d*_r.nx,_py=_y+_d*_r.ny;
        draw_sprite_ext(_s.art.rayLight,0,_px,_py,_size*(.21+.57*_extra),_span,_r.a,_tone,.38+.13*_extra);
        draw_sprite_ext(_s.art.rayLight,0,_px,_py,_size*(.10+.08*_extra),_span,_r.a,_s.ice,.20+.17*_hot);
        if(_t>=9)continue;
        for(var _i=0;_i<19;_i++){
            var _along=(_i-9)*43+22*dsin(141*_i)+_j*(3*_t+2*_i);
            var _off=_j*(9+_i mod 11)*_extra;
            var _xx=_px-_r.ny*_along+_r.nx*_off,_yy=_py+_r.nx*_along+_r.ny*_off;
            var _a=(1-DoG_Smooth((_t-2)/7))*(.39+.23*_hot+.18*dsin(117*_i+_t*11));
            draw_sprite_ext(_s.art.plume,0,_xx,_yy,.37+(_i mod 5)*.13,.32,_r.a-90*_j,_s.ice,_a);
            if(_i mod 4==0)draw_sprite_ext(_s.art.flare,0,_xx,_yy,.64,.38,_r.a-90,_s.ice,_a);
        }
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}
