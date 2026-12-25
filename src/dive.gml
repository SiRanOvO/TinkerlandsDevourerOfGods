// A feint has a committed destination. The player's velocity may bend
// the wind-up, but cannot drag an attack after the jaws close on its line.
function DoG_DiveStart(_s,_flank){
    _s.mode=_flank?"flank":"dive";
    _s.age=0;_s.dive="leave";_s.aimTime=0;
    _s.locked=false;_s.runIn=false;_s.snapAt=-1;_s.biteAge=99;
    _s.heat=0;_s.burst=0;_s.fireSent=false;_s.pounce=_flank?1:0;
}

function DoG_Predict(_s,_p,_ticks,_limit){
    var _t=min(_ticks,_limit/max(.01,point_distance(0,0,_s.vx,_s.vy)));
    _s.lockX=_p.x+_s.vx*_t;_s.lockY=_p.y-6+_s.vy*_t;
}

// The three breaths are one continuous path. There is no reposition
// between shots: carry the previous pass through, bank, then commit
// a fresh heading. The final pass has the longest follow-through.
function DoG_Flank(_s,_p,_dt,_range){
    var _n=_s.pounce;
    _s.aimTime+=_dt;
    if(_s.dive=="leave"){
        _s.turnRate*=power(.76,_dt);
        _s.speed=lerp(_s.speed,11.4,1-power(.79,_dt));
        _s.dir+=_s.turnRate*_dt;
        DoG_Travel(_s,_s.speed*_dt);
        if(_range>=(_n==1?336:306) || _s.aimTime>=65){
            _s.dive="bank";_s.aimTime=0;
        }
        return;
    }
    if(_s.dive=="bank"){
        var _aim=point_direction(_s.hx,_s.hy,_p.x,_p.y-6);
        var _facing=dcos(angle_difference(_aim,_s.dir));
        _s.speed=lerp(_s.speed,_facing>.57?8.6:11.6,1-power(.81,_dt));
        DoG_Steer(_s,_p.x,_p.y-6,_s.speed,90,_dt);
        if(_facing>.93 && _range>=263 && _range<=448){
            _s.dive="draw";_s.aimTime=0;
            _s.aimLength=28-3*_n;
            DoG_Play(_s.audio,"lift",.38,false);
        }else if(_range<238){
            // The player cut directly through the bank. Make room for
            // four distinct flames before taking a new sample.
            _s.dive="leave";_s.aimTime=0;
        }
        return;
    }
    if(_s.dive=="draw"){
        var _u=DoG_Smooth(_s.aimTime/_s.aimLength);
        _s.jaw=11+22*_u;_s.heat=_u;
        if(!_s.locked){
            DoG_Predict(_s,_p,5+2*_n,29);
            var _heading=point_direction(_s.hx,_s.hy,_s.lockX,_s.lockY);
            _s.dir+=clamp(angle_difference(_heading,_s.dir),-5*_dt,5*_dt);
            if(_s.aimTime>=_s.aimLength){
                var _to=point_distance(_s.hx,_s.hy,_s.lockX,_s.lockY);
                _s.locked=true;_s.turnRate=0;
                _s.launchDir=_s.dir;
                _s.snapAt=_s.distance+max(0,_to-35*_s.bodyScale);
                _s.passEnd=_s.distance+_to+(_n==3?267:196);
                DoG_Play(_s.audio,"ice1",.28,false);
            }
        }
        _s.speed=lerp(_s.speed,_range>245?3.7:1.36,1-power(.81,_dt));
        DoG_Travel(_s,_s.speed*_dt);
        if(_s.aimTime>=_s.aimLength+4){
            _s.dive="run";_s.aimTime=0;
            _s.lastStrike=_s.dir;
            DoG_Play(_s.audio,"rush",.30+.055*_n,false);
        }
        return;
    }
    if(_s.dive=="run"){
        _s.speed=min(12.5+1.15*_n,_s.speed+(1.22+.12*_s.aimTime)*_dt);
        _s.jaw=32;
        _s.burst=DoG_Smooth((_s.aimTime+1)/4)*DoG_Smooth((_s.passEnd-_s.distance)/65);
        if(!_s.fireSent && (_s.snapAt-_s.distance<=273 || _s.aimTime>=12)){
            DoG_BreathVolley(_s);
            _s.fireSent=true;
        }
        DoG_Travel(_s,_s.speed*_dt);
        if(_s.distance>=_s.passEnd){
            DoG_DiveWake(_s);
            if(_n==3)_s.dive="follow";
            else{
                _s.pounce++;_s.dive="leave";_s.bend=-_s.bend;
                _s.fireSent=false;_s.locked=false;_s.snapAt=-1;
            }
        }
    }
}

function DoG_DiveWake(_s){
    _s.aimTime=0;_s.heat=0;_s.burst=0;
    _s.wakeX=_s.hx-lengthdir_x(48,_s.dir);_s.wakeY=_s.hy-lengthdir_y(48,_s.dir);
    _s.wakeDir=_s.dir;_s.wakeAge=0;
}

function DoG_Dive(_s,_p,_dt,_r){
    var _flank=_s.mode=="flank";
    if(_flank && _s.dive!="follow"){DoG_Flank(_s,_p,_dt,_r);return;}
    if(_s.dive=="leave"){
        _s.turnRate*=power(.80,_dt);
        _s.speed=lerp(_s.speed,8.6,1-power(.87,_dt));
        _s.dir+=_s.turnRate*_dt;
        DoG_Travel(_s,_s.speed*_dt);
        if((_s.age>=12 && _r>=488) || _s.age>=170)_s.dive="bank";
        return;
    }
    if(_s.dive=="bank"){
        var _facing=dcos(angle_difference(point_direction(_s.hx,_s.hy,_p.x,_p.y-6),_s.dir));
        _s.speed=lerp(_s.speed,_facing>.72?7.6:9.84,1-power(.84,_dt));
        DoG_Steer(_s,_p.x,_p.y-6,_s.speed,118,_dt);
        // Do not time out into a broadside shot at point-blank range.
        // Leave room for the inhale and flight out of the open jaw.
        if(_facing>.91 && _r>=332 && _r<550){
            _s.dive="draw";_s.aimTime=0;
            _s.aimLength=50;
            DoG_Play(_s.audio,"sight",.42,false);
        }else if(_s.age>=114 && _r<184){
            // The player closed the lane during alignment. One outbound
            // pass can recover it. Never hold a special indefinitely.
            if(_s.age<164)_s.dive="leave";
            else{_s.dive="follow";_s.aimTime=0;}
        }else if(_s.age>=210){
            _s.dive="follow";_s.aimTime=0;
        }
        return;
    }
    if(_s.dive=="draw"){
        _s.aimTime+=_dt;
        var _k=DoG_Smooth(_s.aimTime/_s.aimLength);
        if(!_s.locked){
            DoG_Predict(_s,_p,30,88);
            var _range=point_distance(_s.hx,_s.hy,_s.lockX,_s.lockY);
            var _want=point_direction(_s.hx,_s.hy,_s.lockX,_s.lockY);
            if(_range>18)_s.dir+=clamp(angle_difference(_want,_s.dir),-5.5*_dt,5.5*_dt);
            if(_s.aimTime>=_s.aimLength){
                _s.locked=true;_s.turnRate=0;
                _s.launchDir=_s.dir;
                if(_range>18 && abs(angle_difference(_want,_s.dir))<14)_s.launchDir=_want;
                _s.dir=_s.launchDir;
                _s.lockX=_s.hx+lengthdir_x(_range,_s.dir);
                _s.lockY=_s.hy+lengthdir_y(_range,_s.dir);
                _s.snapAt=_s.distance+max(0,_range-35*_s.bodyScale);
                _s.passEnd=_s.distance+_range+296;
                DoG_Play(_s.audio,"ice1",.27,false);
            }
        }
        _s.speed=lerp(_s.speed,.33,1-power(.895,_dt));
        _s.jaw=lerp(9,32,_k);
        DoG_Travel(_s,_s.speed*_dt);
        if(_s.aimTime>=_s.aimLength+8){
            _s.dive="run";_s.aimTime=0;
            _s.lastStrike=_s.dir;
            DoG_Play(_s.audio,"rush",.62,false);
        }
        return;
    }
    if(_s.dive=="run"){
        _s.aimTime+=_dt;
        _s.speed=min(18.0,_s.speed+(.82+.09*_s.aimTime)*_dt);
        _s.jaw=31;
        _s.burst=DoG_Smooth(_s.aimTime/5)*DoG_Smooth((_s.passEnd-_s.distance)/69);
        DoG_Travel(_s,_s.speed*_dt);
        if(_s.distance>=_s.passEnd || _s.aimTime>=99){
            _s.dive="follow";
            DoG_DiveWake(_s);
        }
        return;
    }
    _s.aimTime+=_dt;
    _s.speed=lerp(_s.speed,6.95,1-power(.962,_dt));
    var _delta=angle_difference(point_direction(_s.hx,_s.hy,_p.x,_p.y-6),_s.dir);
    if(_s.aimTime<=_dt)_s.bend=_delta>=0?1:-1;
    _s.dir+=_s.bend*3.5*_dt*DoG_Smooth(_s.aimTime/21);
    DoG_Travel(_s,_s.speed*_dt);
    if(_s.aimTime<32)return;
    _s.dive="";_s.locked=false;
    if(_flank)DoG_Hunt(_s,false);
    else DoG_Ring(_s,_p);
}

// Read direction in the stream of light and the jaws. No target marker.
function DoG_Wind(_s){
    var _d=_s.dir,_x=_s.hx,_y=_s.hy;
    if(_s.dive=="draw"){
        var _t=DoG_Smooth(_s.aimTime/_s.aimLength);
        var _charge=_s.locked?_s.ice:_s.aqua;
        DoG_Bloom(_s.art,_x+lengthdir_x(27,_d),_y+lengthdir_y(27,_d),.53+.22*_t,_charge,.34*_t);
        if(_s.mode=="flank")return;
        var _span=clamp(point_distance(_x,_y,_s.lockX,_s.lockY)+90,178,570);
        // A comet of light races back from the committed direction.
        // It remains visible even when the jaws bank beyond the short
        // side of the camera. The head is never pulled into the frame.
        var _travel=1-DoG_Smooth((_s.aimTime-9)/38);
        var _dist=24+_travel*(_span-32);
        var _cx=_x+lengthdir_x(_dist,_d),_cy=_y+lengthdir_y(_dist,_d);
        DoG_Bloom(_s.art,_cx,_cy,.55,_s.cyan,.54*_t);
        draw_sprite_ext(_s.art.flare,0,_cx,_cy,.92,.44,_d,_s.ice,.78*_t);
        for(var _i=0;_i<29;_i++){
            var _f=frac(_i*.618-_s.aimTime*.012);
            var _ahead=25+_span*_f;
            var _side=(5+19*(1-_t))*dsin(137*_i+_s.aimTime*6)*(1-.72*_t);
            var _px=_x+lengthdir_x(_ahead,_d)+lengthdir_x(_side,_d+90);
            var _py=_y+lengthdir_y(_ahead,_d)+lengthdir_y(_side,_d+90);
            var _glint=dsin(_f*180)*_t;
            draw_sprite_ext(_s.art.spark,0,_px,_py,.25,.12,_d,_s.aqua,.43*_glint);
            draw_sprite_ext(_s.art.streak,0,_px,_py,.41,.32,_d+90,_s.ocean,.31*_glint);
            draw_sprite_ext(_s.art.streak,0,_px,_py,.26,.21+.11*_t,_d+90,_charge,.88*_glint);
            if(_i mod 5==1)draw_sprite_ext(_s.art.flare,0,_px,_py,.34,.19,_d,_s.ice,.75*_glint);
        }
        return;
    }
}
