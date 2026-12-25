// The player in this world is the sole target. Wait for a clear angle to fire.
function DoG_Orb(_s,_x,_y,_angle,_speed,_ttl){
    var _o={px:_x,py:_y,dir:_angle,speed:_speed,life:_ttl,age:0,flame:false,ring:0,radius:9};
    array_push(_s.orbs,_o);
    return _o;
}

// The advancing head occupies the middle of this volley.
function DoG_BreathVolley(_s){
    var _x=_s.hx+lengthdir_x(27*_s.bodyScale,_s.dir);
    var _y=_s.hy+lengthdir_y(27*_s.bodyScale,_s.dir);
    var _aim=_s.launchDir;
    for(var _side=-1;_side<=1;_side+=2){
        for(var _j=0;_j<2;_j++){
            var _orb=DoG_Orb(_s,_x,_y,_aim+_side*(20+10*_j),max(7.4,_s.speed)+4.35,76);
            _orb.flame=true;
        }
    }
    _s.jaw=31;_s.heat=0;
    DoG_Play(_s.audio,"bolt",.59,false);
}

function DoG_Fan(_s) {
    // In the second form the first crown brackets the charge at +/-15
    // degrees. The later shot covers the original line, not a new target.
    for(var _i=0;_i<12;_i++){
        var _a=_s.dir+15+_i*30;
        var _fast=DoG_Orb(_s,_s.gx+lengthdir_x(61,_a),_s.gy+lengthdir_y(61,_a),_a,3.1,119);
        _fast.ring=1;
        var _slow=DoG_Orb(_s,_s.gx+lengthdir_x(51,_a-15),_s.gy+lengthdir_y(51,_a-15),_a-15,2.32,131);
        _slow.ring=2;
        _slow.age=-14;
        _fast.radius=11;_slow.radius=11;
    }
}

function DoG_Orbs(_s,_p,_dt){
    for(var _i=array_length(_s.orbs)-1;_i>=0;_i--){
        var _o=_s.orbs[_i];
        var _step=_dt;
        if(_o.age<0){
            var _hold=min(_step,-_o.age);
            _o.age+=_hold;_step-=_hold;
            if(_step<=0)continue;
        }
        var _accel=.13;
        var _speed=_o.flame?_o.speed:_o.speed*(1+_accel*((2*_o.age+_step)/_o.life-1));
        var _dx=lengthdir_x(_speed*_step,_o.dir),_dy=lengthdir_y(_speed*_step,_o.dir);
        _o.px+=_dx;_o.py+=_dy;_o.age+=_step;
        if(_o.age>=_o.life){array_delete(_s.orbs,_i,1);continue;}
        var _rx=_o.px-_p.x,_ry=_o.py-_p.y+6;
        var _vx=(_p.x-_s.prevX)*_step/_dt-_dx,_vy=(_p.y-6-_s.prevY)*_step/_dt-_dy;
        var _v=DoG_Nearest(_rx,_ry,_vx,_vy);
        if(_o.age>(_o.flame?4:10) && _o.life-_o.age>10 && point_distance(0,0,_rx+_vx*_v,_ry+_vy*_v)<_o.radius){
            if(_p.canBeDamaged){
                DoG_Source(_s,_p);
                var _damage=_o.flame?_s.damage.flame:_s.damage.star;
                var _hit=DoG_Hurt(_s,_p,_damage,_s.emitter,_o.px,_o.py);
                if(_hit && _o.flame && !_p.isDead)DoG_Ignite(_s);
            }
            array_delete(_s.orbs,_i,1);
        }
    }
    if(instance_exists(_s.emitter) && _s.mode!="beams"){
        instance_destroy(_s.emitter);_s.emitter=noone;
    }
}

// Collected light sits between the mandibles. Nothing is drawn on the
// player or along the future shot path.
function DoG_Kindle(_s){
    var _a=DoG_Smooth(_s.heat),_art=_s.art,_dir=_s.dir;
    var _x=_s.hx+lengthdir_x(24*_s.bodyScale,_dir),_y=_s.hy+lengthdir_y(24*_s.bodyScale,_dir);
    DoG_Bloom(_art,_x,_y,.34+.33*_a,_s.cyan,.63*_a);
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    for(var _i=0;_i<9;_i++){
        var _v=frac(_i*.618+_s.clock*.043);
        var _angle=_dir+(_i mod 2?1:-1)*(68+_i*11);
        var _d=5+22*sqr(1-_v);
        draw_sprite_ext(_art.streak,0,_x+lengthdir_x(_d,_angle),_y+lengthdir_y(_d,_angle),
            .17,.18,_angle-90,_s.ice,dsin(180*_v)*_a);
    }
    var _size=.58-.40*_a;
    draw_sprite_ext(_art.ring,0,_x,_y,_size,_size,_dir,_s.cyan,.53*_a);
    draw_sprite_ext(_art.flare,0,_x,_y,.6*_a,1.06*_a,_dir,_s.aqua,_a);
    draw_sprite_ext(_art.spark,0,_x,_y,.17+.31*_a,.17+.31*_a,0,c_white,_a);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

function DoG_DrawIncinerator(_s,_o){
    var _a=clamp((_o.life-_o.age)/12,0,1),_art=_s.art,_d=_o.dir;
    var _x=_o.px,_y=_o.py,_t=_o.age;
    var _travel=_t*_o.speed,_tail=clamp((_travel+20)/99,.2,1);
    var _dx=dcos(_d),_dy=-dsin(_d);
    DoG_Bloom(_art,_x,_y,.55,_s.cyan,.39*_a);
    draw_sprite_ext(_art.firstFlame,floor(_t/2) mod 16,_x,_y,_tail*.91,(.48+.52*_tail)*.72,_d,c_white,.94*_a);
    // BloomRingAngled has a black, opaque background. Only its emitted
    // light contributes. Restore the caller's blend even after the ring fades.
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    // Fan of cinders launched with the shot. The older sparks fall behind.
    for(var _i=0;_i<16;_i++){
        var _u=frac(_i*.618+_t/18);
        var _lag=_u*(76+(_i*13 mod 65));
        if(_lag>_travel)continue;
        var _w=(_i mod 2?1:-1)*(13+(_i*19 mod 28))*sqrt(_u);
        var _px=_x-_dx*_lag-_dy*_w,_py=_y-_dy*_lag+_dx*_w;
        draw_sprite_ext(_art.streak,0,_px,_py,.24,.33*(1-_u)+.08,_d-90,
            _i mod 3?_s.ice:_s.aqua,_a*(1-_u));
        if(_i mod 3==0)draw_sprite_ext(_art.flare,0,_px,_py,.24,.24,_d,_s.ice,_a*(1-_u));
    }
    if(_t<14){
        var _v=_t/14,_size=.3+.46*sqrt(_v);
        draw_sprite_ext(_art.hoop,0,_x-_dx*_travel,_y-_dy*_travel,_size,_size,_d+90,_s.cyan,.66*sqr(1-_v));
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

// The two facets and glint rotate with the bolt. The tail grows out of
// the back point and never extends into the gap ahead of the star.
function DoG_DrawGateStar(_s,_o){
    var _t=_o.age,_dir=_o.dir;
    if(_t<=0)return;
    var _a=DoG_Smooth(_t/5)*DoG_Smooth((_o.life-_t)/10);
    var _x=round(_o.px),_y=round(_o.py),_ux=dcos(_dir),_uy=-dsin(_dir);
    var _scale=_o.radius/9;
    var _tx=_x+6*_scale*_ux,_ty=_y+6*_scale*_uy;
    var _bx=_x-7*_scale*_ux,_by=_y-7*_scale*_uy;
    var _dx=4*_scale*_uy,_dy=-4*_scale*_ux;
    var _length=_o.speed*10.65*DoG_Smooth(_t/12);
    var _trail=merge_color(_s.scarlet,_s.pink,_o.ring==1?.42:.9);
    var _gleam=.5+.5*dsin(_t*7+_dir*3);
    DoG_Comet(_s,_x-2*_ux,_y-2*_uy,_dir,_length*1.32,.79,_trail,_a);
    DoG_Bloom(_s.art,_x,_y,.24,_s.pink,.28*_a);
    draw_set_alpha(_a);draw_set_color(_s.pink);
    draw_triangle(_tx,_ty,_x+_dx,_y+_dy,_bx,_by,false);
    draw_set_color(_s.cyan);
    draw_triangle(_tx,_ty,_x-_dx,_y-_dy,_bx,_by,false);
    var _size=(.38+.065*_gleam)*_scale;
    draw_sprite_ext(_s.art.flare,0,_x,_y,_size,_size,_dir,c_white,_a);
}

function DoG_DrawOrbs(_s) {
    if(_s.mode=="flank" && _s.heat>0)DoG_Kindle(_s);
    if(_s.corrosionUntil>_s.clock || _s.embers>0)DoG_CorrosionLight(_s);
    for(var _i=0;_i<array_length(_s.orbs);_i++){
        var _o=_s.orbs[_i];
        if(_o.ring>0)DoG_DrawGateStar(_s,_o);
        else DoG_DrawIncinerator(_s,_o);
    }
}

function DoG_OrbitStart(_s,_p){
    _s.orbitLocked=false;
    _s.turnIn=0;
    var _bearing=point_direction(_p.x,_p.y-6,_s.hx,_s.hy);
    _s.orbitSign=dsin(_s.dir-_bearing)>0?1:-1;
    _s.orbitX=_p.x;_s.orbitY=_p.y-6;
    _s.orbitArc=0;
}

function DoG_Ring(_s,_p){
    var _prior=_s.mode;
    _s.mode="circle";_s.age=0;_s.orbs=[];_s.orbitTime=0;
    _s.biteAge=100;_s.burst=0;_s.heat=0;_s.runIn=false;
    var _wheel=_s.stage=="wheel",_closing=_s.stage=="closing";
    _s.waves=_closing?4:(_wheel?4:3);
    _s.pattern=_closing?"tight":(_wheel?"wheel":"grid");
    if(!_closing || (_prior!="circle" && _prior!="beams"))DoG_OrbitStart(_s,_p);
    var _windup=_closing?360:(_wheel?1090:(_s.phase==1?758:994));
    _s.formationEnd=max(_s.length+105,_s.distance+_windup);
    _s.nextBolt=0;
    _s.orbitPace=_s.speed;
}

function DoG_OrbitFollow(_s,_p,_dt){
    if(_s.orbitLocked)return;
    var _follow=1-power(.952,_dt);
    _s.orbitX=lerp(_s.orbitX,_p.x,_follow);
    _s.orbitY=lerp(_s.orbitY,_p.y-6,_follow);
}

function DoG_OrbitAdvance(_s,_step){
    // On the second form, take the inner turn first. The following lap
    // expands away from the exit path instead of crossing it again.
    var _start=_s.phase==2?180:28;
    var _spread=dcos(_start+_s.orbitArc/2.82);
    var _rx=278+31*_spread;
    var _ry=163+29*_spread;
    if(_s.stage=="wheel"){
        // Settle on one circle before locking its centre.
        _rx=271+29*_spread*(1-DoG_Smooth(_s.orbitTime/138));_ry=_rx;
    }
    _s.orbitArc+=DoG_OrbitStep(_s,_rx,_ry,_s.orbitSign,_step);
}

function DoG_Circle(_s,_p,_dt){
    _s.orbitTime+=_dt;
    DoG_OrbitFollow(_s,_p,_dt);
    var _first=_s.phase==1;
    var _goal=_first?10:10.65;
    if(_s.stage=="wheel")_goal=lerp(10.4,13.85,DoG_Smooth((_s.orbitTime-90)/216));
    else if(_s.mode=="beams"){
        _goal=lerp(_goal,_first?14.1:13.2,_s.wave==0?DoG_Smooth(_s.age/24):1);
        if(_first && _s.wave==_s.waves-1 && !_s.change)
            _goal=lerp(_goal,8.65,DoG_Smooth(1-(_s.volleyEnd-_s.age)/24));
    }
    _s.speed=lerp(max(5.8,_s.orbitPace),_goal,DoG_Smooth(_s.orbitTime/38));
    _s.jaw=lerp(_s.jaw,4+2*dsin(_s.clock*3),1-power(.80,_dt));
    for(var _left=_dt;_left>0;_left-=1){
        var _step=min(1,_left);
        DoG_OrbitAdvance(_s,_s.speed*_step);
        DoG_CheckSpan(_s,_p,1-_left/_dt,1-(_left-_step)/_dt);
    }
}

// A low cyan-violet ember clings to the actor between pulses.
function DoG_CorrosionLight(_s){
    var _art=_s.art,_px=MY_PLAYER.x,_py=MY_PLAYER.y-7;
    var _hit=_s.embers/15,_age=1-_hit;
    var _level=clamp((_s.corrosionUntil-_s.clock)/40,0,1);
    DoG_Bloom(_art,_px,_py,.30+.08*_hit,_s.violet,.36*_level+.49*_hit);
    for(var _i=0;_i<8;_i++){
        var _f=frac(_s.clock/41+_i*.618);
        var _d=(_i mod 2?1:-1)*(5+5*dsin(_f*180)+6*_age*_hit);
        var _x=round(_px+_d),_y=round(_py+9-24*_f-7*_age*_hit);
        var _a=dsin(180*_f)*max(_level,_hit);
        draw_sprite_ext(_art.flare,0,_x,_y,.17+.15*_hit,.25+.21*_hit,
            _i*39+_s.clock*2,_i mod 3==1?_s.aqua:_s.lilac,_a);
    }
}
