// Keep the dying worm's momentum, including a partially emerged charge.
function DoG_BeginDeath(_s){
    DoG_Cease(_s);
    _s.mode="death";_s.age=0;_s.orbs=[];
    _s.line=-1;_s.hitGlow=0;_s.burst=0;_s.broken=0;
    var _head=_s.chain[0];
    var _speed=point_distance(_head.oldx,_head.oldy,_head.px,_head.py)/_s.moveTime;
    _s.glide=_speed;
    _s.finalJaw=_s.jaw;
    _s.panX=0;_s.panY=0;
    _s.finishX=_s.hx;_s.finishY=_s.hy;
    if(instance_exists(_s.emitter))instance_destroy(_s.emitter);
    _s.emitter=noone;
    var _n=array_length(_s.chain),_count=0;
    for(var _i=_n-1;_i>=0;_i--){
        var _b=_s.chain[_i];
        DoG_Remove(_b);
        if(_i>0 && _b.shown && _b.fade>.08)_count++;
        else if(_i>0)_b.shown=false;
    }
    // Infernum's five lines are successive. The first three intentionally
    // repeat. Break only the plates that were through the gate at impact.
    _s.voiceAt=[120,170,220,320,390];
    _s.detonate=482;
    _s.severed=_count>0 && _count<_n-1;
    _s.visibleTail=_count;
    _s.finalPlate=0;
    _s.chain[0].breakAt=_s.detonate;
    var _index=0;
    for(var _i=_n-1;_i>=1;_i--){
        var _b=_s.chain[_i];
        if(!_b.shown)continue;
        var _f=_index/max(1,_count-1);
        _b.breakAt=_f<.84?lerp(_s.voiceAt[0],380,_f/.84):lerp(410,469,(_f-.84)/.16);
        _s.finalPlate=_b.breakAt;
        _index++;
    }
}

// Keep a low forward speed while the tail is breaking. Integrate the
// original tangent in small steps so a slow frame never clips a bend.
function DoG_DeathTick(_s,_p,_dt){
    var _start=_s.age-_dt;
    for(var _t=_start;_t<min(_s.age,_s.detonate);_t+=1){
        var _h=min(1,min(_s.age,_s.detonate)-_t);
        var _goal=lerp(3.6,1.9,clamp((_t-15)/195,0,1));
        _s.glide=lerp(_s.glide,_goal,1-power(.92,_h));
        var _a=point_direction(_s.hx,_s.hy,_p.x,_p.y-6);
        var _maxTurn=1.146*_h;
        var _brake=1-DoG_Smooth((_t-408)/72);
        _s.dir+=clamp(angle_difference(_a,_s.dir),-_maxTurn,_maxTurn)*_brake;
        DoG_Travel(_s,_s.glide*_h*_brake);
    }
    _s.jaw=lerp(_s.finalJaw,5,DoG_Smooth(_s.age/57));
    _s.finishX=_s.hx;_s.finishY=_s.hy;
    // Only ease the airborne layer back in at the edges. Do not attach
    // the actual camera, player position or map to the dying head.
    var _offX=_s.hx-CAMERA_X-display_get_gui_width()/GUI_SCALE*.5;
    var _offY=_s.hy-CAMERA_Y-display_get_gui_height()/GUI_SCALE*.5;
    // A killing blow can land while the crown is outside the frame.
    // Ease only the dying layer back in sooner. Keep the real tangent,
    // slide and camera independent of the presentation offset.
    var _outside=max((abs(_offX)-235)/86,(abs(_offY)-124)/62);
    var _catch=DoG_Smooth(_outside)*DoG_Smooth(_s.age/6)*(1-DoG_Smooth((_s.age-22)/22));
    var _follow=1-power(.92-.082*_catch,_dt);
    _s.panX=lerp(_s.panX,clamp(_offX,-207,207)-_offX,_follow);
    _s.panY=lerp(_s.panY,clamp(_offY,-85,90)-_offY,_follow);
    for(var _i=array_length(_s.chain)-1;_i>0;_i--){
        var _b=_s.chain[_i];
        if(!_b.shown)continue;
        if(_s.age<_b.breakAt)break;
        if(_start<_b.breakAt){
            // Pin the explosion to the point of rupture. Otherwise the
            // star dust would be towed along by the still-moving head.
            _b.ashX=_b.px+_s.panX;_b.ashY=_b.py+_s.panY;_b.ashDir=_b.dir;
            _s.broken++;
        }
    }
}

function DoG_DissolveStep(_s,_b){
    var _edge=DoG_Smooth((_s.age-_b.breakAt+19)/19);
    return floor(18*_edge)-1;
}

function DoG_Dissolve(_s,_sprite,_frame,_x,_y,_sx,_sy,_dir,_alpha){
    var _c=merge_color(_s.cyan,_s.ice,.5+.5*dsin(_s.age*2.25));
    var _metal=merge_color(c_white,_s.cyan,.46*_frame/17);
    draw_sprite_ext(_sprite,2*_frame,_x,_y,_sx,_sy,_dir,_metal,_alpha);
    draw_sprite_ext(_sprite,2*_frame+1,_x,_y,_sx,_sy,_dir,_c,_alpha);
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(_sprite,2*_frame+1,_x,_y,_sx,_sy,_dir,_c,.52*_alpha);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

// An expanding cluster at the moving fracture front leaves violet dust
// in the now-empty piece of the curve. No new damage or projectile hosts.
function DoG_AfterDust(_s,_b,_i){
    var _age=_s.age-_b.breakAt;
    if(_age<0 || _age>100)return;
    var _x=_b.ashX,_y=_b.ashY;
    for(var _j=0;_j<19;_j++){
        var _a=71*_i+137.5*_j;
        var _u=clamp(_age/(58+(_j*11+_i*7) mod 42),0,1);
        var _r=(5+(_i*13+_j*19) mod 34)*sqrt(_u);
        var _xx=_x+lengthdir_x(_r,_a),_yy=_y+lengthdir_y(_r,_a)-17*_u*_u;
        var _size=(.09+.15*sqr(dsin(_a+_age*4)))*(1-.61*_u);
        var _tone=_j mod 5==0?_s.ice:(_j mod 3==0?_s.aqua:_s.cyan);
        draw_sprite_ext(_s.art.flare,0,_xx,_yy,_size,_size,_a,_tone,1-_u);
    }
}

// Small solid armor splinters separate from a bright core and fall away.
function DoG_Splinters(_s,_b,_i,_age){
    if(_age<0 || _age>=22)return;
    var _u=_age/22,_a=(1-_u*_u)*_b.fade;
    var _x=_b.ashX,_y=_b.ashY,_art=_s.art;
    var _energy=_i mod 2?_s.cyan:_s.aqua;
    if(_u<.54){
        var _k=1-_u/.54;
        draw_sprite_ext(_art.spark,0,_x,_y,1.4*_k,1.4*_k,_b.ashDir,_energy,_k*_a);
        draw_sprite_ext(_art.flare,0,_x,_y,1.9*_k,1.3*_k,_b.ashDir,_s.ice,_a);
    }
    for(var _j=0;_j<6;_j++){
        var _v=_j*137.5+_i*71+_b.ashDir;
        var _d=4+(21+((_i+_j*11) mod 27))*_u*(2-_u);
        var _px=_x+lengthdir_x(_d,_v),_py=_y+lengthdir_y(_d,_v)+14*_u*_u;
        var _turn=_v+_u*(_j mod 2?221:-197);
        var _w=(3+_j mod 5)*(1-_u*.58);
        var _dx=lengthdir_x(_w,_turn),_dy=lengthdir_y(_w,_turn);
        draw_set_alpha(_a);draw_set_color(_s.abyss);
        draw_triangle(_px+_dx,_py+_dy,_px-_dx+_dy*.8,_py-_dy-_dx*.8,_px-_dx-_dy*.8,_py-_dy+_dx*.8,false);
        draw_set_color(merge_color(_j mod 3?_s.aqua:_energy,_s.ice,1-_u));
        draw_triangle(_px+_dx,_py+_dy,_px-_dx+_dy*.45,_py-_dy-_dx*.45,_px-_dx*.6,_py-_dy*.6,false);
        if(_j mod 3==0)draw_sprite_ext(_art.flare,0,_px,_py,.32,.32,_turn,_energy,_a);
    }
}

function DoG_LastWords(_s){
    // Reprise the fight's floating taunt. Each shout is a new beat; the
    // two unfinished lines lose both scale and tremor before the flash.
    var _t=_s.age,_i=array_length(_s.voiceAt)-1;
    while(_i>=0 && _t<_s.voiceAt[_i])_i--;
    if(_i<0)return;
    var _from=_s.voiceAt[_i],_until=_i<4?_s.voiceAt[_i+1]:_s.detonate-19;
    if(_t>=_until)return;
    var _age=_t-_from;
    var _alpha=sqrt(DoG_Smooth(_age/7)*DoG_Smooth((_until-_t)/(_i<2?10:18)));
    var _size=_i<3?1.32+.09*_i:(_i==3?1.29:1.13);
    var _shake=_i<3?.82+.22*_i:(_i==3?.46:.15);
    var _text=_s.lastWords[_s.cn?1:0][_i];
    DoG_Gradient(_s,_text,display_get_gui_width()*.5,display_get_gui_height()*.225,
        _size*GUI_SCALE,_alpha,false,_age,0,_shake);
}

function DoG_FinalBurst(_s){
    var _x=_s.finishX+_s.panX,_y=_s.finishY+_s.panY;
    var _elapsed=_s.age-_s.detonate;
    if(_elapsed< -38)return;
    var _art=_s.art,_t=DoG_Smooth(_elapsed/66);
    var _old=gpu_get_blendmode_ext_sepalpha();gpu_set_blendmode(bm_add);
    var _charge=DoG_Smooth((_elapsed+38)/38);
    var _spin=_s.age*2.75;
    if(_elapsed<0) {
        for(var _i=0;_i<27;_i++){
            var _a=_spin+137.51*_i,_dist=16+(1-_charge)*(60+(_i*43 mod 150));
            var _px=_x+lengthdir_x(_dist,_a),_py=_y+lengthdir_y(_dist,_a);
            draw_sprite_ext(_art.streak,0,_px,_py,.34,.37,_a+90,_i mod 2?_s.aqua:_s.cyan,_charge);
        }
    }
    var _life=1-_t;
    var _color=merge_color(_s.aqua,_s.ocean,clamp(_t*1.74,0,1));
    if(_charge>0) {
        draw_sprite_ext(_art.glow,0,_x,_y,1.56*_charge,1.56*_charge,0,_color,_life*.62);
        draw_sprite_ext(_art.flash,0,_x,_y,1.84*_charge,.40*_charge,0,_s.ice,_life*_charge);
    }
    if(_elapsed>=0 && _t<1){
        var _radius=.35+9.4*sqrt(_t);
        draw_sprite_ext(_art.ring,0,_x,_y,_radius,_radius,0,_color,_life);
        draw_sprite_ext(_art.ring,0,_x,_y,_radius*.83,_radius*.83,0,_s.cyan,_life);
        draw_sprite_ext(_art.flash,0,_x,_y,4.8,2.15,0,_color,_life*_life);
        for(var _j=0;_j<37;_j++){
            var _a=137.5*_j,_r=(90+(_j*31 mod 217))*sqrt(_t);
            var _xx=_x+lengthdir_x(_r,_a),_yy=_y+lengthdir_y(_r,_a);
            draw_sprite_ext(_art.streak,0,_xx,_yy,.33,.55*_life,_a-90,_j mod 2?_s.ice:_s.cyan,_life);
            draw_sprite_ext(_art.flare,0,_xx,_yy,.42,.42,_a,c_white,_life);
        }
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    // A single soft wash behind the HUD as the shockfront crosses the view.
    if(_elapsed>=0 && _elapsed<47){
        var _wash=DoG_Smooth(_elapsed/15)*(1-DoG_Smooth((_elapsed-15)/32));
        draw_set_color(merge_color(_s.ice,c_white,_wash));draw_set_alpha(_wash*.48);
        draw_rectangle(CAMERA_X-4,CAMERA_Y-4,CAMERA_X+display_get_gui_width()/GUI_SCALE+4,
            CAMERA_Y+display_get_gui_height()/GUI_SCALE+4,false);
    }
}

// A killing hit just beyond a portal only leaves the plates that made
// it across. Give the exposed fracture a fading edge until it breaks.
function DoG_SeveredEdge(_s){
    var _b=_s.chain[_s.visibleTail],_dir=_b.dir+180;
    var _x=_b.px+_s.panX+lengthdir_x(11,_dir);
    var _y=_b.py+_s.panY+lengthdir_y(11,_dir);
    var _a=DoG_Smooth(_s.age/9);
    draw_sprite_ext(_s.art.spark,0,_x,_y,1,.67,_dir+90,_s.cyan,.57*_a);
    for(var _i=0;_i<14;_i++){
        var _f=frac(_i*.618+_s.age/35);
        var _d=_dir+37*dsin(_i*137+_s.age*2);
        var _px=_x+lengthdir_x(8+42*_f,_d);
        var _py=_y+lengthdir_y(8+42*_f,_d);
        draw_sprite_ext(_s.art.streak,0,_px,_py,.21,.19,_d-90,_i mod 2?_s.cyan:_s.ice,_a*sqr(1-_f));
    }
}
