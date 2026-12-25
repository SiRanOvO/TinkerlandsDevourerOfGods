// All coordinates below are in the room. Screen motion never enters the AI.
function DoG_NextFlank(_s,_p,_series){
    var _side=_s.firstSide*(_series==2?-1:1);
    // The first strike falls steeply, the second rises from the
    // opposite side, the last sweeps across on a shallower diagonal.
    var _bank=_series==3?51:(_series==2?-39:24);
    if(!is_undefined(_s.realm) && (_s.realm.second || _s.mode=="surge"))
        _bank=_series==3?-23:(_series==2?52:-11);
    var _a=_side>0?_bank:180-_bank;
    // If the intake would swallow the cue, choose the opposite bank
    // once, before this point is first shown. Never move a visible star.
    for(var _i=0;_i<2;_i++){
        var _radius=1/sqrt(sqr(dcos(_a)/238)+sqr(dsin(_a)/170));
        var _x=_p.x+lengthdir_x(_radius,_a),_y=_p.y-6+lengthdir_y(_radius,_a);
        if(!_s.returnGate || point_distance(_x,_y,_s.sx,_s.sy)>139)break;
        var _lift=_s.sy>_p.y-6?32:-32;
        _a=_side>0?_lift:180-_lift;
    }
    return [_x,_y];
}

function DoG_Open(_s,_p) {
    _s.mode="gate"; _s.age=0; _s.cycle++;
    _s.entry=false;
    _s.returnGate=false;_s.wakeAge=99;
    for(var _i=0;_i<array_length(_s.chain);_i++)_s.chain[_i].shown=false;
    var _chain=_s.gateKind=="chain",_counter=_s.gateKind=="counter";
    _s.lock=_chain?43+4*_s.series:(_counter?55:(_s.rebirth?47:45));
    var _d=0;
    if(_chain){
        if(_s.series==3 && (is_undefined(_s.realm) || is_undefined(_s.realm.next)))_s.firstSide=abs(_s.vx)>.4?sign(_s.vx):(_s.seed mod 2==1?1:-1);
        if(!is_undefined(_s.realm) && !is_undefined(_s.realm.next)){
            _s.gx=_s.realm.next.px;_s.gy=_s.realm.next.py;
            // 105 ticks *between releases*. In a very long traversal
            // allow time to aim even if the last plate arrived late.
            _s.lock=max(26,_s.realm.beat+105-_s.clock);
        }else{
            var _position=DoG_NextFlank(_s,_p,_s.series);
            _s.gx=_position[0];_s.gy=_position[1];
        }
    }else if(_s.rebirth){
        _s.gx=_s.returnX;_s.gy=_s.returnY;
        _d=point_distance(_s.gx,_s.gy,_p.x,_p.y-6);
    }else{
        var _a=_s.heading+dsin(137*_s.cycle)*5;
        if(_counter){
            _a=_s.lastStrike+90*_s.orbitSign;
            if(abs(dsin(_a))>.5)_a=270;
        }else if(abs(_s.vx)+abs(_s.vy)<.24){
            _a=_s.lastStrike+(_s.cycle mod 2==0?93:-93);
        }
        _d=_counter?(abs(dcos(_a))>.5?269:139):1/sqrt(sqr(dcos(_a)/188)+sqr(dsin(_a)/122));
        _s.gx=_p.x+lengthdir_x(_d,_a);_s.gy=_p.y-6+lengthdir_y(_d,_a);
    }
    _s.cracks=[0,floor(_s.lock*.46),_s.lock-12];
    _s.hx=_s.gx;_s.hy=_s.gy;
    _s.lockX=_p.x;_s.lockY=_p.y-6;
    _s.locked=_counter;
    _s.freezeAt=_counter?0:(_chain?_s.lock-(_s.series==1?10:11):_s.lock);
    _s.dir=point_direction(_s.gx,_s.gy,_p.x,_p.y-6);
    _s.distance=0;_s.endAt=10000000;
    _s.cursor=0; _s.track[0]={px:_s.gx,py:_s.gy};
    _s.spacing=(_s.phase==2?37:26)*_s.bodyScale;
    _s.front=(_s.phase==2?54:35)*_s.bodyScale;
    _s.length=_s.front+(array_length(_s.chain)-2)*_s.spacing+(_s.phase==2?11:3)*_s.bodyScale;
    _s.turnRate=0; _s.burst=0; _s.jaw=0;
    _s.rate=_chain?19.8+(3-_s.series)*1.15:(_counter?17.2:(_s.rebirth?13.2:12.05));
    _s.dashLength=_chain?620:(_counter?_d+224:_d+243);
    _s.fromLag=_s.length;
    _s.bend=_s.cycle mod 2==0?-1:1;
    _s.biteAge=100;_s.nextSnap=0;
}

function DoG_Lag(_s,_index){
    if(_index==0)return 0;
    if(_s.chain[_index].last)return _s.length;
    return _s.front+(_index-1)*_s.spacing;
}

function DoG_Travel(_s,_step) {
    var _px=_s.hx,_py=_s.hy,_previous=_s.distance;
    _s.hx+=lengthdir_x(_step,_s.dir);
    _s.hy+=lengthdir_y(_step,_s.dir);
    _s.distance+=_step;
    // Insert every crossed distance tick, even in the fastest portal pull.
    // Each plate can address two samples directly.
    var _capacity=array_length(_s.track);
    while((_s.cursor+1)*_s.pitch<=_s.distance){
        _s.cursor++;
        var _f=(_s.cursor*_s.pitch-_previous)/_step;
        _s.track[_s.cursor mod _capacity]={px:lerp(_px,_s.hx,_f),py:lerp(_py,_s.hy,_f)};
    }
    for (var _j=0;_j<array_length(_s.chain);_j++) {
        var _part=_s.chain[_j];
        var _lag=DoG_Lag(_s,_j);
        var _at=_s.distance-_lag;
        _part.was=_part.shown;
        // The back of the helmet still crosses the intake plane after
        // the head centre has passed. It has no contact in that interval.
        _part.shown=_at>=0 && _at<=_s.endAt+(_j==0?38:0) && _lag<=_s.fromLag
            && (_s.mode!="death" || _part.was);
        if (!_part.shown) continue;
        _part.oldx=_part.px;_part.oldy=_part.py;
        if (_j==0) {
            _part.px=_s.hx; _part.py=_s.hy; _part.dir=_s.dir;
        } else {
            var _index=_at/_s.pitch,_i=floor(_index);
            var _before=_s.track[_i mod _capacity],_after=_s.track[(_i+1) mod _capacity];
            _part.px=lerp(_before.px,_after.px,_index-_i);
            _part.py=lerp(_before.py,_after.py,_index-_i);
            var _next=_s.chain[_j-1];
            var _tangent=point_direction(_before.px,_before.py,_after.px,_after.py);
            _part.dir=_tangent;
            if (_next.shown) {
                var _chord=point_direction(_part.px,_part.py,_next.px,_next.py);
                _part.dir+=.54*angle_difference(_chord,_tangent);
            }
        }
        if (!_part.was) { _part.oldx=_part.px;_part.oldy=_part.py; }
        var _lip=(_s.phase==2?58:43)*_s.bodyScale;
        _part.fade=_j==0?1-DoG_Smooth((_at-_s.endAt-16)/22):
            clamp(min(_at/_lip,(_s.endAt-_at)/32),0,1);
    }
}


function DoG_To(_s,_x,_y) {
    var _d=point_distance(_s.hx,_s.hy,_x,_y);
    if(_d>.001)_s.dir=point_direction(_s.hx,_s.hy,_x,_y);
    DoG_Travel(_s,_d);
}

function DoG_First(_s,_p) {
    DoG_Open(_s,_p);
    _s.mode="unseal"; _s.entry=true;
    _s.rate=11.35;
    _s.cx=_p.x; _s.cy=_p.y-6;
    DoG_BeginOverture(_s);
    DoG_OpeningStep(_s);
}

function DoG_Hunt(_s,_barrage) {
    var _carry=DoG_Pursuing(_s);
    _s.afterWall=_s.mode=="beams";
    _s.mode=_barrage?"drift":"hunt";
    _s.age=0;_s.burst=0;_s.heat=0;_s.nextBolt=0;
    if(!_carry){
        _s.turnRate=0;_s.runIn=false;_s.snapAt=-1;
    }
    _s.salvoAt=_s.clock+(_barrage?12:(_s.phase==1?42:57));
}

function DoG_Steer(_s,_tx,_ty,_speed,_radius,_dt) {
    var _want=point_direction(_s.hx,_s.hy,_tx,_ty);
    var _delta=angle_difference(_want,_s.dir);
    if(abs(_delta)>156)_delta=(_s.turnRate==0?_s.bend:sign(_s.turnRate))*abs(_delta);
    var _turn=57.29578*_speed/_radius;
    _s.turnRate=lerp(_s.turnRate,clamp(_delta*.11,-_turn,_turn),min(1,_dt*.19));
    _s.dir+=_s.turnRate*_dt;
    DoG_Travel(_s,_speed*_dt);
}

// Enter along a circular turn and its straight tangent. Pick the side
// with the shorter route that leaves a clear approach to the lip. Unlike
// interpolating Bezier time, changing the entry angle cannot create a cusp.
function DoG_IntakeArc(_s,_sense,_radius){
    var _angle=_s.dir-90*_sense;
    var _cx=_s.hx-lengthdir_x(_radius,_angle);
    var _cy=_s.hy-lengthdir_y(_radius,_angle);
    var _d=point_distance(_cx,_cy,_s.sx,_s.sy);
    if(_d<=_radius+12)return;
    var _leg=sqrt(_d*_d-_radius*_radius);
    var _dir=point_direction(_cx,_cy,_s.sx,_s.sy)+_sense*point_direction(0,0,_leg,-_radius);
    var _sweep=_sense*angle_difference(_dir,_s.dir);
    if(_sweep<0)_sweep+=360;
    var _turn=_sweep*_radius/57.29578;
    var _total=_turn+_leg;
    if(!is_undefined(_s.arc) && _total>=_s.arc.total)return;
    _s.arc={cx:_cx,cy:_cy,angle:_angle,radius:_radius,sense:_sense,turn:_turn,total:_total,moved:0};
    _s.intakeDir=_dir;
}

function DoG_Close(_s,_p,_change){
    _s.mode="bank";_s.age=0;_s.change=_change;_s.burst=0;
    _s.biteAge=100;_s.returnGate=false;
    _s.orbs=[];_s.volley=[];_s.lenses=[];_s.bolts=[];
    _s.pullSpeed=_change?16.8:(_s.phase==2?16:14);
    if(!_change && _s.gateKind=="normal"){
        // Cut out along the last pass. An intake on the far side of the
        // player used to force a long, harmless U-turn after every pattern.
        var _hook=_s.dir+_s.bend*21;
        _s.sx=_s.hx+lengthdir_x(182,_hook);
        _s.sy=_s.hy+lengthdir_y(182,_hook);
    }else{
        var _side=_s.hx>_p.x?-1:1;
        _s.sx=_p.x+_side*143;_s.sy=_p.y-91;
    }
    // Both placements leave a tangent onto the intake.
    var _radius=_s.phase==1?101:124;
    _s.arc=undefined;
    DoG_IntakeArc(_s,-1,_radius);
    DoG_IntakeArc(_s,1,_radius);
    _s.endAt=_s.distance+_s.arc.total;
    _s.bankSpeed=max(2,_s.speed);
}

function DoG_Bank(_s,_dt){
    var _path=_s.arc,_f=_path.moved/_path.total;
    var _roll=_s.change?10.6:8.7;
    _s.speed=lerp(_s.bankSpeed,_roll,DoG_Smooth(_f*2.8))+
             (_s.pullSpeed-_roll)*.48*DoG_Smooth((_f-.58)/.42);
    _path.moved+=_s.speed*_dt;
    var _left=_path.total-_path.moved;
    var _x=_s.sx-lengthdir_x(_left,_s.intakeDir);
    var _y=_s.sy-lengthdir_y(_left,_s.intakeDir);
    if(_path.moved<_path.turn){
        var _d=_path.angle+_path.sense*57.29578*_path.moved/_path.radius;
        _x=_path.cx+lengthdir_x(_path.radius,_d);
        _y=_path.cy+lengthdir_y(_path.radius,_d);
    }
    _s.endAt=_s.distance+point_distance(_s.hx,_s.hy,_x,_y)+_left;
    DoG_To(_s,_x,_y);
    if(_left<=0){
        _s.dir=_s.intakeDir;
        _s.mode="sink";_s.age=0;_s.bankSpeed=_s.speed;
    }
}

function DoG_ReceiveAt(_s){
    _s.returnGate=true;
    _s.endAt=_s.dashLength+62;
    _s.intakeDir=_s.dir;
    _s.sx=_s.gx+lengthdir_x(_s.endAt,_s.dir);
    _s.sy=_s.gy+lengthdir_y(_s.endAt,_s.dir);
    var _n=min(array_length(_s.chain)-1,1+floor((_s.endAt-_s.front)/_s.spacing));
    _s.fromLag=DoG_Lag(_s,_n);
}

function DoG_Chase(_s,_p,_dt,_range) {
    var _calm=_s.mode=="drift";
    var _facing=dcos(angle_difference(_s.dir,point_direction(_s.hx,_s.hy,_p.x,_p.y-6)));
    if(_s.phase==1){
        DoG_FirstChase(_s,_p,_dt,_range,_calm,_facing);
        return;
    }
    if(_s.stage=="finish"){
        DoG_ClosePursuit(_s,_p,_dt,_range,_facing,_calm);
        if(!_calm && _s.age>=262)DoG_Hunt(_s,true);
        else if(_calm && _s.age>=129)DoG_Hunt(_s,false);
        return;
    }
    DoG_SecondChase(_s,_p,_dt,_range,_facing);
}

function DoG_ClosePursuit(_s,_p,_dt,_range,_facing,_calm){
    var _fury=1-_s.hp/_s.maxhp;
    // Bank at a lower speed, then accelerate on a straight approach. Carry
    // exit velocity into the next movement instead of snapping to cruise.
    var _cruise=(_calm?3.55:5.30)+_fury*1.55+min(2.2,max(0,_range-280)*.009);
    var _aligned=DoG_Smooth((_facing-.65)/.32);
    var _lunge=(_calm?0:3.84)*_aligned*DoG_Smooth((310-_range)/119);
    var _goal=_cruise+_lunge-(_calm?.2:.66)*max(0,-_facing);
    if(_s.stage=="finish")_goal*=.84;
    _s.speed=lerp(_s.speed,_goal,1-power(_s.speed>_goal?.948:.84,_dt));
    var _speed=_s.speed;
    var _radius=(_calm?128:88)+max(0,_speed-7)*7;
    // In pursuit, carry a near miss past the player before turning back.
    // Turning inside the minimum radius can trap the head in a tight orbit.
    if(!_s.runIn && ((!_calm && _range<208 && _facing>.94) || (_range<112 && (!_calm || _facing>.69)))){
        _s.runIn=true;
        _s.passEnd=_s.distance+_range+(_calm?138:239);
    }
    if (_s.runIn && _s.distance>=_s.passEnd){
        _s.runIn=false;_s.bend=-_s.bend;_s.turnRate=0;
    }
    if (_s.runIn){
        _s.turnRate*=power(.66,_dt);
        _s.dir+=_s.turnRate*_dt;
        DoG_Travel(_s,_speed*_dt);
    }else{
        var _lift=_calm?44*dsin(_s.age*1.4):0;
        DoG_Steer(_s,_p.x,_p.y-6+_lift,_speed,_radius,_dt);
    }
}

// Enter the tangent gradually. Steering at a short chord behind an
// outbound head used to kink the same spot for an entire body length.
function DoG_OrbitStep(_s,_rx,_ry,_sense,_step){
    var _dt=_step/max(.01,_s.speed);
    _s.turnIn+=_dt;
    var _theta=point_direction(0,0,(_s.hx-_s.orbitX)/_rx,(_s.hy-_s.orbitY)/_ry);
    var _cx=_rx*dcos(_theta),_cy=-_ry*dsin(_theta);
    var _tx=-_sense*_rx*dsin(_theta),_ty=-_sense*_ry*dcos(_theta);
    var _dl=point_distance(0,0,_tx,_ty);
    var _lead=lerp(114,58,DoG_Smooth(_s.turnIn/28))/_dl;
    var _target=point_direction(_s.hx,_s.hy,_s.orbitX+_cx+_tx*_lead,_s.orbitY+_cy+_ty*_lead);
    var _delta=angle_difference(_target,_s.dir);
    if(abs(_delta)>146)_delta=_sense*abs(_delta);
    var _curvature=_rx*_ry/(_dl*_dl*_dl);
    var _limit=57.29578*_s.speed/lerp(109,83,DoG_Smooth(_s.turnIn/31));
    var _want=clamp(_delta*.16+_sense*57.29578*_s.speed*_curvature,-_limit,_limit);
    var _take=lerp(.14,.34,DoG_Smooth(_s.turnIn/18));
    _s.turnRate=lerp(_s.turnRate,_want,1-power(1-_take,_dt));
    _s.dir+=_s.turnRate*_dt;
    DoG_Travel(_s,_step);
    var _next=point_direction(0,0,(_s.hx-_s.orbitX)/_rx,(_s.hy-_s.orbitY)/_ry);
    return clamp(_sense*angle_difference(_next,_theta),0,12);
}

function DoG_Move(_s,_p,_dt) {
    _s.moveTime=_dt;
    var _range=point_distance(_s.hx,_s.hy,_p.x,_p.y-6);
    var _wantOpen=(_s.phase==2?6:0)+3*dsin(_s.clock*4);
    var _facing=dcos(angle_difference(_s.dir,point_direction(_s.hx,_s.hy,_p.x,_p.y-6)));
    if(_range<46)_wantOpen=_s.phase==2?-18:-12;
    else if(_facing>.68 && _range<160)_wantOpen=_s.phase==2?26:19;
    if(_s.mode=="gate")_wantOpen=5+25*sqr(_s.age/_s.lock);
    _s.jaw=lerp(_s.jaw,_wantOpen,clamp((_range<46?.36:.14)*_dt,0,1));
    if(_s.mode=="dive" || _s.mode=="flank"){
        DoG_Dive(_s,_p,_dt,_range);return;
    }
    if(_s.mode=="field"){DoG_FieldStep(_s,_p,_dt);return;}
    if(_s.mode=="unseal"){
        DoG_OpeningStep(_s);
        _s.jaw=20;
        if(_s.age<_s.lock)return;
        _s.mode="rush";_s.age=_dt;_s.launchDir=_s.dir;
        _s.speed=_s.rate;
    }
    if(_s.mode=="gate"){
        _s.burst=DoG_Smooth((_s.age/_s.lock-.65)/.35);
        DoG_GateAim(_s,_p,_dt);
        if(_s.age<_s.lock)return;
        _s.mode="rush";_s.age=_dt;_s.launchDir=_s.dir;
        _s.launchAt=_s.clock;
        if(!is_undefined(_s.realm)){
            _s.realm.released=_s.clock;_s.realm.beat=_s.clock;
            _s.realm.next=undefined;
            _s.jaw=36;
        }
        _s.snapAt=max(0,point_distance(_s.gx,_s.gy,_s.lockX,_s.lockY)-39*_s.bodyScale);
        _s.speed=_s.rate;
        if(_s.series>1 || !is_undefined(_s.realm)){
            _s.dashLength=max(_s.dashLength,_s.snapAt+176);
            DoG_ReceiveAt(_s);
        }else if(_s.gateKind!="counter")_s.dashLength=max(_s.dashLength,_s.snapAt+235);
        DoG_Travel(_s,0);
        if(!is_undefined(_s.realm) || (_s.series==1 && _s.gateKind!="counter" && _s.gateKind!="return"))
            DoG_Fan(_s);
    }
    if(_s.mode=="rush"){
        _s.burst=clamp((_s.dashLength-_s.distance)/85,0,1);
        if(!is_undefined(_s.realm)){
            // Sweep the entire first stride through normal contact. This
            // is an impulse, not a teleport or an untracked opening pose.
            var _step=DoG_PassDistance(_s,_s.age)-_s.distance;
            _s.speed=_step/_dt;
            DoG_Travel(_s,_step);
            if(_s.age<=12)DoG_ShockRecoil(_s);
        }else DoG_Travel(_s,_s.rate*_dt);
        if(_s.entry && _s.age<=19)DoG_OpeningShake(_s);
        if(_s.distance>=_s.dashLength){
            if(!_s.entry){
                _s.wakeAge=0;_s.wakeDir=_s.dir;
                _s.wakeX=_s.hx-lengthdir_x(67,_s.dir);_s.wakeY=_s.hy-lengthdir_y(67,_s.dir);
            }
            _s.burst=0;
            if(_s.returnGate){
                _s.mode="slip"; _s.age=0;
            }else{
                if(_s.gateKind=="counter")_s.stage="finish";
                DoG_Hunt(_s,false);
            }
        }
        return;
    }
    if(_s.mode=="slip"){
        // All emerged plates travel into the far fissure in order. Interior
        // slots beyond the entry plane stay hidden between the two lunges.
        // Carry speed beyond the far lip. Previously the last plates
        // accelerated so hard that the old body visibly snapped shut.
        DoG_Travel(_s,(_s.rate+_s.age*.10)*_dt);
        if(_s.distance>_s.endAt+_s.fromLag+35){
            if(!is_undefined(_s.realm))DoG_RealmAfterPass(_s,_p);
            else{_s.series--;_s.rebirth=false;DoG_Open(_s,_p);}
        }
        return;
    }
    if(_s.mode=="drift" || _s.mode=="hunt"){DoG_Chase(_s,_p,_dt,_range);return;}
    if(_s.mode=="bank"){DoG_Bank(_s,_dt);return;}
    if(_s.mode=="sink"){
        var _pull=DoG_Smooth(_s.age/(_s.change?35:37));
        var _haul=_s.pullSpeed;
        if(!_s.change)_haul+=15*DoG_Smooth((_s.age-5)/37);
        _s.speed=lerp(_s.bankSpeed,_haul,_pull);
        DoG_Travel(_s,_s.speed*_dt);
        if(_s.distance>_s.endAt+_s.length+25){
            DoG_GateReturn(_s,_p);
        }
    }
}
