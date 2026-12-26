// All receivers share one pool per form. A new pool is granted only
// at summon and after the first intermission.
function DoG_ResetFlow(_s){
    _s.stage="first";_s.gateKind="entry";_s.returnLap=0;
    DoG_BeginForm(_s,1);
    _s.corrosionUntil=0;_s.embers=0;
    _s.starTime=0;_s.star=0;_s.special=0;_s.passCount=0;
    _s.inkAge=99;_s.air=0;
    _s.lastStrike=0;_s.orbitLocked=false;
    _s.orbitTime=0;_s.turnRate=0;_s.turnIn=0;
    _s.bolts=[];_s.lenses=[];_s.waves=0;
    _s.pattern="";_s.nextBolt=0;
    _s.locked=false;_s.moveTime=1;_s.arc=undefined;
    _s.shiftStart=312;_s.shiftEnd=432;
    _s.dive="";_s.pounce=0;_s.approach=0;_s.runIn=false;_s.afterWall=false;_s.salvoAt=0;
}

function DoG_Cease(_s){
    DoG_ClearTear(_s);
    _s.orbs=[];_s.volley=[];_s.bolts=[];_s.lenses=[];
    _s.heat=0;_s.biteAge=99;_s.burst=0;_s.dive="";
    _s.corrosionUntil=0;_s.embers=0;_s.inkAge=99;
    if(instance_exists(_s.emitter)){instance_destroy(_s.emitter);_s.emitter=noone;}
}

function DoG_CanStrike(_s){
    var _m=_s.mode;
    if(!is_undefined(_s.realm) || _s.stage=="closing" || _s.stage=="wheel" || _s.stage=="counter")return false;
    if(_m=="rush")return _s.series==1;
    if(_m=="hunt" || _m=="drift" || _m=="dive" || _m=="flank" || _m=="field")return true;
    return _m=="circle" || _m=="beams";
}

function DoG_IsHigh(_s){
    var _m=_s.mode;
    return (_m=="drift" && _s.stage=="finish") || (_s.phase==1 && !_s.change && (_m=="circle" || _m=="beams")) ||
        ((_m=="dive" || _m=="flank") && (_s.dive=="leave" || _s.dive=="bank" || _s.dive=="draw"));
}

function DoG_CanTouch(_s){
    var _m=_s.mode;
    if(_s.change || _m=="fold" || _m=="unfold" || _m=="surge" || _m=="unseal" || _m=="bank" || _m=="sink" || _m=="gate" ||
       _m=="vanish" || _m=="shift" || _m=="death")return false;
    if(DoG_IsHigh(_s))return false;
    return true;
}

// Apply a single boundary to a whole native hit batch. Unused sub-points
// travel with the player damage accumulator, never with individual hosts.
function DoG_Reserve(_s){
    if(_s.stage=="second")return _s.crisisAt;
    if(_s.stage=="finish")return 0;
    return _s.floorHP;
}

function DoG_Chapter(_s,_p){
    if(_s.stage=="first" && _s.hp<=_s.floorHP){
        DoG_Cease(_s);
        _s.stage="closing";_s.change=true;
        _s.line=-1;
        DoG_Ring(_s,_p);
        return true;
    }
    if(_s.stage=="second" && _s.hp<=_s.crisisAt){
        DoG_Cease(_s);
        _s.stage="crisis";_s.line=-1;
        _s.gateKind="chain";
        DoG_Close(_s,_p,false);
        return true;
    }
    if(_s.stage=="crisis" && _s.hp<=_s.floorHP){
        DoG_Cease(_s);
        _s.stage="wheel";_s.line=-1;
        DoG_Ring(_s,_p);
        return true;
    }
    return false;
}

function DoG_AfterGrid(_s,_p){
    if(_s.wave+1<_s.waves){DoG_Wave(_s,_p,_s.wave+1);return;}
    _s.volley=[];
    if(_s.stage=="closing"){DoG_Close(_s,_p,true);return;}
    if(_s.stage=="wheel"){
        // Carry the last tangent clear of the encounter. The old body
        // recedes along the same spine while the new fissure is prepared.
        _s.stage="counter";_s.mode="vanish";_s.age=0;
        _s.lastStrike=round(_s.lastStrike/90)*90;
        _s.gateKind="counter";
        return;
    }
    if(_s.phase==1){
        _s.passCount++;
        DoG_Hunt(_s,true);
        return;
    }
    _s.gateKind="normal";
    DoG_Close(_s,_p,false);
}

function DoG_Vanish(_s,_p,_dt){
    _s.speed=lerp(_s.speed,19,1-power(.92,_dt));
    DoG_Travel(_s,_s.speed*_dt);
    if(_s.age>=64){
        _s.series=1;_s.rebirth=false;
        DoG_Open(_s,_p);
    }
}

function DoG_GateReturn(_s,_p){
    if(_s.change){
        _s.mode="shift";_s.age=0;_s.cleave=0;_s.line=-1;
        return;
    }
    _s.rebirth=false;
    if(_s.gateKind=="chain"){DoG_RealmBegin(_s,_p);return;}
    _s.series=1;
    DoG_Open(_s,_p);
}
