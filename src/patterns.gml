// Each travelling bolt owns its origin, direction and lifetime. The
// lavender thread is a guide only. Its moving tip is the entire hurt area.
// Keep the chosen damage on the bolt even when the firing state ends.
function DoG_Bolt(_s,_x,_y,_d,_v,_delay,_reach,_cue,_damage){
    array_push(_s.bolts,{ox:_x,oy:_y,px:_x,py:_y,dir:_d,v:_v,age:-_delay,
        span:_reach,damage:_damage,dx:dcos(_d),dy:-dsin(_d),cue:_cue});
}

function DoG_Barrage(_s,_p,_number){
    var _base=(_s.cycle*37+_s.nextBolt*93+_s.passCount*12) mod 360;
    for(var _i=0;_i<_number;_i++){
        var _a=_base+360*_i/_number+4*dsin(137*_i);
        var _r=237+24*dsin(91*_i+_base);
        var _x=_p.x+lengthdir_x(_r,_a),_y=_p.y-6+lengthdir_y(_r,_a);
        DoG_Bolt(_s,_x,_y,_a+180,11.4+1.6*dcos(107*_i),49,520,_i==0,_s.damage.beam);
    }
    DoG_Play(_s.audio,"warn",.34,false);
}

function DoG_BoltStep(_s,_p,_dt){
    for(var _i=array_length(_s.bolts)-1;_i>=0;_i--){
        var _b=_s.bolts[_i],_prev=_b.age;
        _b.age+=_dt;
        if(_b.age<0)continue;
        if(_prev<0 && _b.cue)DoG_Play(_s.audio,"thin",.36,false);
        var _travel=_b.v*_b.age;
        if(_travel>=_b.span){
            array_delete(_s.bolts,_i,1);
            continue;
        }
        var _f=clamp(-_prev/_dt,0,1);
        var _rx=_b.px-lerp(_s.prevX,_p.x,_f),_ry=_b.py-lerp(_s.prevY,_p.y-6,_f);
        _b.px=_b.ox+_b.dx*_travel;_b.py=_b.oy+_b.dy*_travel;
        var _vx=_b.px-_p.x-_rx,_vy=_b.py-_p.y+6-_ry;
        var _t=DoG_Nearest(_rx,_ry,_vx,_vy);
        if(point_distance(0,0,_rx+_vx*_t,_ry+_vy*_t)<=6){
            if(_p.canBeDamaged){
                DoG_Source(_s,_p);
                DoG_Hurt(_s,_p,_b.damage,_s.emitter,_b.px,_b.py);
            }
            array_delete(_s.bolts,_i,1);
        }
    }
}

function DoG_BoltArt(_s){
    var _a=_s.art;
    for(var _i=0;_i<array_length(_s.bolts);_i++){
        var _b=_s.bolts[_i],_t=_b.age,_x=_b.px,_y=_b.py,_r=_b.dir;
        if(_t<0){
            var _charge=1-DoG_Smooth(-_t/50);
            var _k=1-DoG_Smooth(-_t/9);
            var _p=.14+.24*_charge;
            var _length=_b.span;
            var _cx=_x+_b.dx*_length*.5,_cy=_y+_b.dy*_length*.5;
            // Carry the energy out behind the source rather than moving
            // the tip's launch point or giving a trailing line a hitbox.
            var _wide=(2.15-1.05*_k)/440;
            draw_sprite_ext(_a.rayLight,0,_cx,_cy,_wide*2.64,_length/16,_r+90,_s.violet,_p*.44);
            draw_sprite_ext(_a.rayLight,0,_cx,_cy,_wide,_length/16,_r+90,_s.lilac,_p*1.08);
            draw_sprite_ext(_a.plume,0,_x,_y,1.97,.28,_r,_s.lilac,_p*1.55);
            draw_sprite_ext(_a.plume,0,_x+_b.dx*_length,_y+_b.dy*_length,1.72,.25,_r+180,_s.lilac,_p);
            for(var _j=0;_j<4;_j++){
                var _v=frac(_j*.25+_t*.018);
                var _z=_v*_length*.92;
                draw_sprite_ext(_a.plume,0,_x+_b.dx*_z,_y+_b.dy*_z,.34,.16,_r,
                    _s.pink,_charge*.77*dsin(_v*180));
            }
            draw_sprite_ext(_a.flare,0,_x,_y,.38+.45*_charge,.38+.45*_charge,_r,_s.magenta,.45+.55*_charge);
        }else{
            var _fade=DoG_Smooth((_b.span-_t*_b.v)/46);
            var _len=min(58,5+_t*_b.v);
            DoG_Comet(_s,_x,_y,_r,_len,.86,_s.pink,_fade);
            DoG_Bloom(_a,_x,_y,.37,_s.violet,.69*_fade);
            draw_sprite_ext(_a.spark,0,_x,_y,.41,.32,_r,_s.magenta,.92*_fade);
            draw_sprite_ext(_a.flare,0,_x,_y,.74,.59,_r,_s.ice,_fade);
            draw_sprite_ext(_a.flare,0,_x,_y,.38,.42,_r+45,c_white,_fade);
        }
    }
    for(var _i=0;_i<array_length(_s.lenses);_i++)DoG_Eye(_s,_s.lenses[_i]);
}

function DoG_BeginField(_s,_p){
    _s.mode="field";_s.age=0;
    _s.pattern=_s.special mod 3==2?"wall":"fan";
    _s.nextBolt=0;_s.lenses=[];
    _s.orbitTime=0;
}

// A wall of projectiles crosses once. Alternating rows leave openings,
// and a later wall cannot displace the origin of a previous row.
function DoG_BoltWall(_s,_p){
    var _theta=_s.nextBolt*90+(_s.cycle mod 2==0?45:0);
    var _dx=dcos(_theta),_dy=-dsin(_theta);
    for(var _i=-5;_i<=5;_i++){
        var _side=_i mod 2==0?1:-1;
        var _x=_p.x-260*_dx*_side-58*_i*_dy;
        var _y=_p.y-6-260*_dy*_side+58*_i*_dx;
        DoG_Bolt(_s,_x,_y,_theta+(_side>0?0:180),8.8,52,570,_i==0,_s.damage.wall);
    }
    DoG_Play(_s.audio,"warn",.4,false);
}

function DoG_LensRing(_s,_p){
    for(var _j=0;_j<6;_j++){
        var _a=60*_j+_s.nextBolt*23+_s.cycle*11;
        array_push(_s.lenses,{px:_p.x+lengthdir_x(217,_a),py:_p.y-6+lengthdir_y(217,_a),
            dir:_a+180,age:0,first:_j==0});
    }
    DoG_Play(_s.audio,"ice2",.29,false);
}

function DoG_FieldStep(_s,_p,_dt){
    var _range=point_distance(_s.hx,_s.hy,_p.x,_p.y-6);
    var _facing=dcos(angle_difference(_s.dir,point_direction(_s.hx,_s.hy,_p.x,_p.y-6)));
    DoG_Stalk(_s,_p,_dt,_range,_facing);
    var _fans=_s.pattern=="fan";
    if(_s.nextBolt<(_fans?3:4) && _s.age>=5+_s.nextBolt*(_fans?87:69)){
        if(_fans)DoG_LensRing(_s,_p);else DoG_BoltWall(_s,_p);
        _s.nextBolt++;
    }
    for(var _i=array_length(_s.lenses)-1;_i>=0;_i--){
        var _m=_s.lenses[_i],_t=_m.age;
        _m.age+=_dt;
        if(_t<51){
            _m.dir=point_direction(_m.px,_m.py,_p.x,_p.y-6);
            if(_m.age>=51){
                for(var _j=-1;_j<=1;_j++)
                    DoG_Bolt(_s,_m.px,_m.py,_m.dir+_j*21,8.7,34,432,_m.first && _j==0,_s.damage.star);
                if(_m.first)DoG_Play(_s.audio,"warn",.33,false);
            }
        }
        if(_m.age>=97)array_delete(_s.lenses,_i,1);
    }
    if(_s.age<(_fans?319:330) || _s.runIn)return;
    if(!_fans){
        // The last wall's gap is also the next head's approach. No
        // reset, portal or spectator lap between the two mobile attacks.
        DoG_Hunt(_s,false);
        return;
    }
    _s.gateKind="normal";
    DoG_Close(_s,_p,false);
}
