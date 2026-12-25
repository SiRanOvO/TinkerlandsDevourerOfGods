// Each group tracks early, then retains one world-space origin for the
// final warning, active rays and afterglow.
function DoG_Group(_s,_delay,_cue){
    var _pair=_s.stage=="second" && _s.mode=="beams" && _s.wave==2;
    var _heavy=_cue=="heavy";
    // The pink axis is still sampled at +18. Additional time is spent
    // *after* tracking, never taking a fresh position from the player.
    var _lead=_s.warn+(_pair && _heavy?12:0);
    var _tail=_pair?(_heavy?10:6):4;
    var _gap=0;
    if(_pair)_gap=8;
    if(!is_undefined(_s.realm)){
        _tail=_s.series==1?10:7;
        _gap=12-_tail;
    }else if(_s.stage=="wheel"){
        _tail=_cue=="wheel"?9:3;
        _gap=(_s.wave==_s.waves-1?20:9)-_tail;
    }
    var _group={delay:_delay,cue:_cue,rays:[],px:_s.ax,py:_s.ay,
        wheel:_cue=="wheel",live:_s.rayLive,warn:_lead,tail:_tail};
    if(_group.wheel){
        _group.period=10;_group.shots=36;_group.angleStep=(_s.seed mod 2==0?20:-20);
        _group.oriented=false;
        _group.exposure=8;
        _group.live=_group.period*_group.shots;
    }
    var _until=_delay+_group.warn+_group.live+_group.tail+_gap;
    _s.volleyEnd=array_length(_s.volley)==0?_until:max(_s.volleyEnd,_until);
    array_push(_s.volley,_group);
    return _group;
}

function DoG_Lane(_group,_angle,_offset,_heavy){
    var _nx=dcos(_angle),_ny=-dsin(_angle);
    array_push(_group.rays,{a:_angle,nx:_nx,ny:_ny,offset:_offset,half:_heavy?17:8,heavy:_heavy});
}

function DoG_Wall(_group,_angle,_pitch,_offcenter){
    var _shift=_offcenter?.5:0;
    for(var _i=-4;_i<=4;_i++){
        DoG_Lane(_group,_angle,(_i+_shift)*_pitch,false);
    }
}

function DoG_Converge(_group,_angle){
    for(var _i=-2;_i<=2;_i++)DoG_Lane(_group,_angle+_i*14,0,false);
}

function DoG_Wave(_s,_p,_wave){
    _s.mode="beams";_s.age=0;_s.wave=_wave;
    _s.ax=_p.x;_s.ay=_p.y-6;
    _s.volley=[];
    _s.rayLive=14;
    var _final=_s.stage=="wheel",_closing=_s.stage=="closing";
    var _last=_final && _wave==_s.waves-1;
    _s.warn=_last?83:(_s.phase==1?76:72);
    _s.trackFor=_last?35:(_wave==0?22:28);
    if(!_final && _wave>0){
        // Reduce only the time spent following the player. Once locked,
        // the next warning still allows 48 / 44 ticks to leave the lane.
        _s.trackFor-=16;
        _s.warn-=16;
    }
    var _angle=_s.cycle mod 2?90:0;
    if(abs(_s.vx)+abs(_s.vy)>.7 && _wave>0){
        // Face the fan across the player's path. Do not rotate it while
        // the player is reading its lanes.
        _angle=point_direction(0,0,_s.vx,_s.vy)-(_wave==1?135:90);
    }
    var _pitch=_s.phase==1?139:122;
    if(_closing){
        // Four tightening cuts. No blast survives the withdrawal.
        _pitch=162-14*_wave;
        var _a=37+_wave*45;
        var _wall=DoG_Group(_s,0,_wave mod 2?"cross":"thin");
        DoG_Wall(_wall,_a,_pitch,false);
        if(_wave==1)DoG_Converge(_wall,_a+90);
        else DoG_Wall(_wall,_a+90,_pitch,_wave==2);
        if(_wave==3){
            var _late=DoG_Group(_s,_s.rayLive+4,"heavy");
            DoG_Lane(_late,_a+67,0,true);
        }
        return;
    }
    // Accelerate into the fixed wheel through a single grid, a
    // two-part pinch and a three-part crossing. The individual pulses
    // never overlap in their active frames. Each group owns its aim.
    if(_final && !_last && _wave>0){
        _s.warn=66;_s.trackFor=22;
        var _first=DoG_Group(_s,0,"thin");
        DoG_Converge(_first,_angle+135);
        if(_wave==1)DoG_Wall(_first,_angle+45,146,true);
        var _second=DoG_Group(_s,_wave==1?32:24,"cross");
        DoG_Wall(_second,_angle+45,156,false);
        if(_wave==2){
            DoG_Wall(_second,_angle-45,156,false);
            DoG_Lane(DoG_Group(_s,54,"heavy"),_angle+12,0,true);
        }
        return;
    }
    if(_wave==0){
        var _grid=DoG_Group(_s,0,"thin");
        DoG_Wall(_grid,_angle,_pitch,false);
        DoG_Wall(_grid,_angle+90,_pitch,false);
    }else if(_wave==1){
        var _cross=DoG_Group(_s,0,"cross");
        DoG_Converge(_cross,_angle+135);
        DoG_Wall(_cross,_angle+45,_pitch,true);
    }else if(!_last){
        // The pink cut has its own tracking, release and contact interval.
        // The gap after the blue grid is 16 ticks for the ordinary
        // second phase and 4 for other patterns.
        var _diag=DoG_Group(_s,0,"cross");
        DoG_Wall(_diag,_angle+45,148,false);
        DoG_Wall(_diag,_angle+135,148,false);
        if(_s.phase==2){
            var _cut=DoG_Group(_s,_s.rayLive+4,"heavy");
            DoG_Lane(_cut,_angle+80,0,true);
        }
    }else{
        // Stagger the tracking windows as well as the shots. The last
        // group can punish a premature sidestep without steering mid-shot.
        var _fan=DoG_Group(_s,0,"thin");
        DoG_Converge(_fan,_angle+90);
        DoG_Wall(_fan,_angle,152,true);
        var _diamond=DoG_Group(_s,28,"cross");
        DoG_Wall(_diamond,_angle+45,162,false);
        DoG_Wall(_diamond,_angle+135,162,false);
        var _middle=DoG_Group(_s,56,"thin");
        DoG_Wall(_middle,_angle,152,true);
        DoG_Lane(_middle,_angle+90,139,false);
        DoG_Lane(_middle,_angle+90,-139,false);
        var _cut=DoG_Group(_s,_middle.delay+_s.rayLive+4,"wheel");
        _cut.axis=0;
        DoG_Lane(_cut,_cut.axis,0,false);
    }
}

// The initial dark core presses outwards, then tightens into the old
// heading. Only the first eight ticks can touch the player.
function DoG_PulseHalf(_age){
    return .85*lerp(19,9,DoG_Smooth((_age-2)/7));
}

function DoG_TrackVolley(_s,_p,_dt){
    var _vx=_s.vx,_vy=_s.vy;
    var _lead=min(8,25/max(.01,point_distance(0,0,_vx,_vy)));
    for(var _i=0;_i<array_length(_s.volley);_i++){
        var _g=_s.volley[_i],_t=DoG_VolleyTime(_s)-_g.delay;
        // Each pulse is a distinct, straight shot. A new line fires at the
        // next angle. Interpolating these normals would fill the dodge gap.
        if(_g.wheel){
            if(_t<0)continue;
            if(!_s.orbitLocked){
                // Both the first pink spokes and the coiling head use the
                // player's actual centre on the trigger, with no lead.
                _g.px=_p.x;_g.py=_p.y-6;
                _s.orbitX=_g.px;_s.orbitY=_g.py;
                _s.orbitLocked=true;
            }
            if(!_g.oriented && _t>=10){
                var _dx=_p.x-_g.px,_dy=_p.y-6-_g.py;
                if(min(abs(_dx),abs(_dy))>=4)_g.angleStep=-20*sign(_dx*_dy);
                _g.oriented=true;
            }
            if(_t<_g.warn)continue;
            var _r=_g.rays[0];
            var _index=floor((_t-_g.warn)/_g.period);
            _r.a=_g.axis+_g.angleStep*_index;
            _r.half=DoG_PulseHalf((_t-_g.warn) mod _g.period);
            _r.nx=dcos(_r.a);_r.ny=-dsin(_r.a);
            continue;
        }
        if(_t<0 || _t>=_s.trackFor)continue;
        var _k=_t<_dt?1:1-power(.75,_dt);
        _g.px=lerp(_g.px,_p.x+_vx*_lead,_k);
        _g.py=lerp(_g.py,_p.y-6+_vy*_lead,_k);
    }
}

function DoG_BeamContact(_s,_p){
    for(var _i=0;_i<array_length(_s.volley);_i++){
        var _group=_s.volley[_i];
        var _t=DoG_VolleyTime(_s)-_group.delay-_group.warn;
        if(_t<0 || _t>=_group.live)continue;
        if(_group.wheel && _t mod _group.period>=_group.exposure)continue;
        var _x=_p.x-_group.px,_y=_p.y-6-_group.py;
        for(var _j=0;_j<array_length(_group.rays);_j++){
            var _r=_group.rays[_j];
            if(abs(_x*_r.nx+_y*_r.ny-_r.offset)>_r.half || abs(_y*_r.nx-_x*_r.ny)>_s.reach)continue;
            if(!_p.canBeDamaged)return;
            DoG_Source(_s,_p);
            var _damage=_group.wheel?_s.damage.wheel:(_r.heavy?_s.damage.heavy:_s.damage.beam);
            DoG_Hurt(_s,_p,_damage,_s.emitter,_p.x,_p.y-6);
            return;
        }
    }
    if(instance_exists(_s.emitter)){instance_destroy(_s.emitter);_s.emitter=noone;}
}
