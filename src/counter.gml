// The final wheel hands off to a stationary perpendicular tear. The
// return attack owns no new damage type and never extends the HP floor.
function DoG_CounterDistance(_s,_t){
    return _s.rate*_t+16*(1-sqr(max(0,1-_t/5)));
}

function DoG_ReturnStep(_s,_p,_dt){
    // The outer update already advanced the clock and state age. Sample
    // a fast turn and the player's matching fraction of the same sweep.
    var _n=ceil(_dt),_step=_dt/_n;
    _s.age-=_dt;
    for(var _i=0;_i<_n;_i++){
        var _end=(_i+1)/_n;
        _s.age+=_step;
        var _target=_p;
        if(_end<1)_target={x:lerp(_s.prevX,_p.x,_end),y:lerp(_s.prevY+6,_p.y,_end)};
        DoG_Move(_s,_target,_step);
        DoG_Snap(_s);
        DoG_CheckSpan(_s,_p,_i/_n,_end);
    }
}

function DoG_FinalHunt(_s,_p,_dt,_range,_facing,_high){
    if(_high){
        // Keep the original airborne coast and its fixed counterplay window.
        var _cruise=3.55+(1-_s.hp/_s.maxhp)*1.55+min(2.2,max(0,_range-280)*.009);
        var _goal=(_cruise-.2*max(0,-_facing))*.84;
        _s.speed=lerp(_s.speed,_goal,1-power(_s.speed>_goal?.948:.84,_dt));
        if(!_s.runIn && _range<112 && _facing>.69){
            _s.runIn=true;_s.passEnd=_s.distance+_range+138;
        }
        if(_s.runIn && _s.distance>=_s.passEnd){
            _s.runIn=false;_s.bend=-_s.bend;_s.turnRate=0;
        }
        if(_s.runIn){
            _s.turnRate*=power(.66,_dt);
            _s.dir+=_s.turnRate*_dt;
            DoG_Travel(_s,_s.speed*_dt);
        }else DoG_Steer(_s,_p.x,_p.y-6+44*dsin(_s.age*1.4),_s.speed,128+max(0,_s.speed-7)*7,_dt);
        if(_s.age>=129)DoG_Hunt(_s,false);
        return;
    }
    if(_s.runIn && _s.distance>=_s.passEnd){
        _s.runIn=false;_s.turnRate=0;_s.bend=-_s.bend;
    }
    var _toward=point_direction(_s.hx,_s.hy,_p.x,_p.y-6);
    var _aimed=_range<237 && abs(angle_difference(_s.dir,_toward))<=3.6;
    if(!_s.runIn && (_aimed || _range<86)){
        // If the player crosses inside the turn, carry the existing
        // tangent. Only a nearly aligned head closes that last angle.
        if(_aimed)_s.dir=_toward;
        _s.turnRate=0;_s.runIn=true;
        var _ahead=(_p.x-_s.hx)*dcos(_s.dir)-(_p.y-6-_s.hy)*dsin(_s.dir);
        var _through=_s.distance+max(0,_ahead);
        _s.snapAt=_ahead>0?_through-39*_s.bodyScale:-1;
        _s.driveEnd=_through+98;
        _s.passEnd=_through+(_s.returnLap mod 2==0?235:345);
        _s.returnLap++;
    }
    var _pressure=DoG_Smooth((_facing-.55)/.40)*DoG_Smooth((370-_range)/145);
    if(_s.runIn)_pressure=1-DoG_Smooth((_s.distance-_s.driveEnd)/(_s.passEnd-_s.driveEnd));
    var _goal=9+5.4*_pressure;
    _s.speed=lerp(_s.speed,_goal,1-power(_s.speed>_goal?.913:.77,_dt));
    _s.burst=lerp(_s.burst,.64*_pressure,1-power(.67,_dt));
    if(_s.runIn)DoG_Travel(_s,_s.speed*_dt);
    else DoG_Steer(_s,_p.x,_p.y-6,_s.speed,90+5*max(0,_s.speed-8),_dt);

    // Let an incoming bite play out before lifting the contact band.
    if(_s.age>=262 && _range>93 && (_s.runIn?_s.distance>=_s.driveEnd:_facing<.5))
        DoG_Hunt(_s,true);
}

// Gameplay keeps the frozen gate on the world grid. The optical tear
// outlives the rush and uses its own axis, even once the head has turned.
function DoG_SplitSky(_s){
    DoG_ClearTear(_s);
    _s.tear={opened:_s.clock,axis:_s.dir,age:0,copy:-1,actor:method(_s.player,asset_get_index("entity_draw"))};
}

function DoG_RestoreView(_s){
    var _r=_s.recoil;
    if(is_undefined(_r))return;
    _s.recoil=undefined;
    if(view_get_camera(0)==_r.camera && camera_get_view_x(_r.camera)==_r.x+_r.dx &&
        camera_get_view_y(_r.camera)==_r.y+_r.dy)camera_set_view_pos(_r.camera,_r.x,_r.y);
}

function DoG_FreeEcho(_cut){
    if(surface_exists(_cut.copy))surface_free(_cut.copy);
    _cut.copy=-1;
}

function DoG_ClearTear(_s){
    if(is_undefined(_s.tear))return;
    DoG_RestoreView(_s);
    DoG_FreeEcho(_s.tear);
    _s.tear=undefined;
}

// Time samples of a damped rebound in the local longitudinal and lateral axes.
function DoG_KickSample(_t,_keys){
    for(var _i=1;_i<array_length(_keys);_i++){
        var _b=_keys[_i];
        if(_t>_b[0])continue;
        var _a=_keys[_i-1];
        var _f=(_t-_a[0])/(_b[0]-_a[0]);
        return [lerp(_a[1],_b[1],_f),lerp(_a[2],_b[2],_f)];
    }
    return [0,0];
}

function DoG_TearStep(_s){
    var _cut=_s.tear;
    var _gate=_s.mode=="gate";
    _cut.age=_gate?_s.clock-_cut.opened:_s.lock+_s.clock-_s.launchAt;
    var _t=_cut.age;
    if(_t>=_s.lock+78){DoG_ClearTear(_s);return;}
    if(_t>=35 && _cut.copy!=-1)DoG_FreeEcho(_cut);
    var _level=variable_global_get("__USER_OPTIONS").screenshake;
    if(_level<=0)return;
    var _offset;
    if(_t>=10 && _t<28){
        _offset=DoG_KickSample(_t-10,[[0,1.8,-.60],[2,-1.2,.4],[4,.85,.22],[7,-.52,-.26],
            [10,.30,.14],[14,-.14,.06],[18,0,0]]);
    }else if(!_gate && _t<_s.lock+8){
        _offset=DoG_KickSample(_t-_s.lock,[[0,-.90,0],[2,.45,0],[5,-.18,0],[8,0,0]]);
        _level*=1-.84*clamp(_s.struck/10,0,1);
    }else return;
    var _camera=view_get_camera(0),_d=_cut.axis;
    var _k=camera_get_view_height(_camera)*.01*_level;
    var _dx=round(_k*(lengthdir_x(_offset[0],_d)+lengthdir_x(_offset[1],_d+90)));
    var _dy=round(_k*(lengthdir_y(_offset[0],_d)+lengthdir_y(_offset[1],_d+90)));
    if(_dx==0 && _dy==0)return;
    var _x=camera_get_view_x(_camera),_y=camera_get_view_y(_camera);
    _s.recoil={camera:_camera,x:_x,y:_y,dx:_dx,dy:_dy};
    camera_set_view_pos(_camera,_x+_dx,_y+_dy);
}

// Take one clean world-only copy. Each ghost samples that original, never
// another ghost. Native GUI, hotbar, cursor and map render in a later pass.
function DoG_Echo(_s){
    var _cut=_s.tear,_t=_cut.age-10;
    var _level=variable_global_get("__USER_OPTIONS").screenshake;
    if(_t<0 || _t>=25 || _level<=0)return;
    var _target=surface_get_target();
    if(!surface_exists(_target))return;
    var _w=surface_get_width(_target),_h=surface_get_height(_target);
    if(surface_exists(_cut.copy) && (surface_get_width(_cut.copy)!=_w || surface_get_height(_cut.copy)!=_h))
        DoG_FreeEcho(_cut);
    if(!surface_exists(_cut.copy))_cut.copy=surface_create(_w,_h);
    if(!surface_exists(_cut.copy))return;
    surface_copy_part(_cut.copy,0,0,_target,0,0,_w,_h);
    var _cam=view_get_camera(0);
    var _vw=camera_get_view_width(_cam),_vh=camera_get_view_height(_cam);
    var _d=_cut.axis+90,_size=abs(dcos(_d))>.5?_vw:_vh;
    var _fade=1-_t/25;
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode_ext_sepalpha(bm_src_alpha,bm_inv_src_alpha,bm_zero,bm_one);
    for(var _i=3;_i>0;_i--){
        for(var _sign=-1;_sign<=1;_sign+=2){
            var _n=_sign*_i*_fade*_level;
            var _slide=_n*_size*.019;
            var _scale=1+_n*.01;
            var _x=_s.gx+(CAMERA_X-_s.gx)*_scale+lengthdir_x(_slide,_d);
            var _y=_s.gy+(CAMERA_Y-_s.gy)*_scale+lengthdir_y(_slide,_d);
            draw_surface_ext(_cut.copy,_x,_y,_scale*_vw/_w,_scale*_vh/_h,0,
                _sign==1?_s.ice:make_color_rgb(255,217,247),(.146+.025*_i)*sqrt(_fade));
        }
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

// A head above the frame still casts light into the entry side. This
// light follows the jaw, never the aim point, and has no contact area.
function DoG_ReturnLight(_s){
    var _ahead=(MY_PLAYER.x-_s.hx)*dcos(_s.dir)-(MY_PLAYER.y-6-_s.hy)*dsin(_s.dir);
    var _power=DoG_Smooth((_ahead-36)/109)*(1-DoG_Smooth((_ahead-275)/124));
    if(_power<=0)return;
    var _focusX=_s.hx+lengthdir_x(34,_s.dir),_focusY=_s.hy+lengthdir_y(34,_s.dir);
    DoG_Bloom(_s.art,_focusX,_focusY,2.25,_s.ocean,.64*_power);
    DoG_Bloom(_s.art,_focusX,_focusY,1.06,_s.aqua,.51*_power);
}
