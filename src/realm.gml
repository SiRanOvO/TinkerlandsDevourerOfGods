// A temporary combat plane on the current island. There is no second
// save, map write or coordinate translation of an attack. The player's
// native movement drives every hit and every screen projection.
function DoG_RealmBegin(_s,_p){
    DoG_Cease(_s);
    _s.realm={away:false,borrowed:false,released:-1,beat:-1,second:false,next:undefined,cutAt:-1,
        body:_p,homeX:_p.x,homeY:_p.y,
        actor:method(_p,asset_get_index("entity_draw")),
        freeAt:method(_p,asset_get_index("world_place_free_ext")),
        started:_s.clock,transfer:62,hold:10,reveal:30};
    _s.mode="fold";_s.age=0;_s.rebirth=false;
    if(!_s.said[3])DoG_Quote(_s,3);
    DoG_Play(_s.audio,"ice3",.24,false);
}

// The exterior should not hit an actor who cannot see it. Only borrow
// the flags for native world processing, after our own damage checks.
function DoG_RealmRelease(_s){
    var _v=_s.realm;
    if(is_undefined(_v) || !_v.borrowed)return;
    var _p=_v.body;
    if(instance_exists(_p)){
        if(_v.collides)_p.collides=true;
        if(_v.vulnerable && !_p.isDead)_p.canBeDamaged=true;
    }
    _v.borrowed=false;
    if(!_v.away || !instance_exists(_p) || _p.netRegion!=_s.region ||
       WORLD.currentRegion!=_s.region || WORLD.name!=_s.island || _p.onRecall || _p.isDead)return;
    // Phasing suppresses scenery, never the boundaries of the island.
    var _region=WORLD.regions[_s.region];
    var _x=clamp(_p.phyX,24,_region.width*16-24);
    var _y=clamp(_p.phyY,24,_region.height*16-24);
    if(_x!=_p.phyX || _y!=_p.phyY)Entity.SetPosition(_p,_x,_y);
}

function DoG_RealmProtect(_s){
    var _v=_s.realm;
    if(is_undefined(_v))return;
    var _p=_v.body;
    if(_v.away || (_s.mode=="fold" && _s.age>33) || (_s.mode=="unfold" && _s.age<87)){
        _v.collides=_p.collides;_v.vulnerable=_p.canBeDamaged;_v.borrowed=true;
        if(_v.away)_p.collides=false;
        _p.canBeDamaged=false;
    }
    // Movement, dash and native potions remain available. Suppress world
    // interaction and use of tools against scenery hidden by the arena.
    variable_global_set("__K_INTERACT_PRESSED",false);
    variable_global_set("__K_HOOK_PRESSED",false);
    variable_global_set("__K_USE_ITEM_ALT",false);
    variable_global_set("__K_USE_ITEM_ALT_PRESSED",false);
    variable_global_set("__K_USE_ITEM",false);
    variable_global_set("__K_USE_ITEM_PRESSED",false);
}

// Integrate a short launch impulse. Its velocity falls to the full
// crossing speed, so a 2/3-tick update covers exactly the same path.
function DoG_PassDistance(_s,_t){
    return _s.rate*_t+90*(1-power(max(0,1-_t/8),3));
}

// Arrival at a stationary point on the axis. Use the same curve when
// predicting the intercept so a steady runner cannot walk under the jaw.
function DoG_PassTime(_s,_distance){
    if(_distance>=DoG_PassDistance(_s,8))return (_distance-90)/_s.rate;
    var _lo=0,_hi=8;
    for(var _j=0;_j<6;_j++){
        var _mid=(_lo+_hi)*.5;
        if(DoG_PassDistance(_s,_mid)<_distance)_lo=_mid;else _hi=_mid;
    }
    return (_lo+_hi)*.5;
}

function DoG_ShockRecoil(_s){
    var _level=variable_global_get("__USER_OPTIONS").screenshake;
    if(_level<=0)return;
    var _t=_s.clock-_s.launchAt;
    var _hit=5.2*_level*sqr(max(0,1-_t/12))*dcos(_t*48);
    camera_set_view_pos(view_get_camera(0),CAMERA_X+round(lengthdir_x(_hit,_s.launchDir)),
        CAMERA_Y+round(lengthdir_y(_hit,_s.launchDir)));
}

function DoG_RealmLand(_s){
    var _v=_s.realm;
    if(is_undefined(_v))return;
    DoG_RealmRelease(_s);
    if(!_v.away)return;
    _v.away=false;
    var _p=_v.body;
    if(!instance_exists(_p) || _p!=MY_PLAYER || _p.isDead || _p.onRecall ||
        _s.island!=WORLD.name || _s.region!=WORLD.currentRegion || _s.region!=_p.netRegion)return;
    // Prefer the precise entry point. If it became occupied, try
    // adjacent free floor in expanding order before restoring control.
    var _x=_v.homeX,_y=_v.homeY;
    var _free=_v.freeAt;
    if(!_free(_x,_y,_s.region)){
        var _r=WORLD.regions[_s.region],_found=false;
        for(var _i=1;_i<=6 && !_found;_i++){
            for(var _j=0;_j<16;_j++){
                var _tx=round(_x+lengthdir_x(_i*16,_j*22.5));
                var _ty=round(_y+lengthdir_y(_i*16,_j*22.5));
                if(_tx<16 || _ty<16 || _tx>_r.width*16-16 || _ty>_r.height*16-16)continue;
                if(_free(_tx,_ty,_s.region)){_x=_tx;_y=_ty;_found=true;break;}
            }
        }
    }
    Entity.SetPosition(_p,_x,_y);
    _s.lastPX=_x;_s.lastPY=_y;_s.prevX=_x;_s.prevY=_y-6;
    _s.vx=0;_s.vy=0;
}

function DoG_RealmTransit(_s,_p){
    var _v=_s.realm,_age=_s.age,_enter=_s.mode=="fold";
    if(_age>=_v.transfer){
        if(_enter && !_v.away){
            _v.homeX=_p.x;_v.homeY=_p.y;_v.away=true;
        }else if(!_enter && _v.away)DoG_RealmLand(_s);
    }
    if(_age<_v.transfer+_v.hold+_v.reveal)return;
    if(_enter){
        _s.series=3;_s.gateKind="chain";
    }else{
        _s.realm=undefined;_s.series=1;_s.gateKind="return";
    }
    DoG_Open(_s,_p);
}

// Draw, sound and contact share the same timestamp through rush, slip
// and the next gate. Ordinary volleys still belong to a single mode.
function DoG_VolleyTime(_s){
    return is_undefined(_s.realm)?_s.age:_s.clock-_s.realm.cutAt;
}

function DoG_RealmCut(_s,_p,_when){
    var _v=_s.realm;
    _v.cutAt=_when;
    _s.ax=_p.x;_s.ay=_p.y-6;
    _s.trackFor=10;_s.rayLive=14;
    var _cross=_v.second && _s.series>1;
    // On the return trip the narrow lanes run along the just-crossed
    // route. The pink cut samples its own point later, as before.
    if(_cross){
        _s.warn=48;
        var _bars=DoG_Group(_s,0,"thin");
        var _axis=_s.launchDir+(_s.series==3?90:45);
        DoG_Lane(_bars,_axis,-119,false);
        DoG_Lane(_bars,_axis,0,false);
        DoG_Lane(_bars,_axis,119,false);
    }
    _s.warn=45+3*_s.series;
    var _a=_s.launchDir+90+(_s.series==2?32:-31)*(_v.second?-1:1);
    DoG_Lane(DoG_Group(_s,_cross?21:0,"heavy"),_a,0,true);
    if(_s.series==1)DoG_Lane(DoG_Group(_s,30,"heavy"),_a+(_v.second?-72:72),0,true);
}

function DoG_RealmAfterPass(_s,_p){
    if(_s.series>1){_s.series--;DoG_Open(_s,_p);return;}
    _s.mode="surge";_s.age=0;_s.returnGate=false;_s.burst=0;
    DoG_RealmCut(_s,_p,_s.clock);
    // Double cut at the turn. The next star grows during these cuts,
    // without a load, teleport, second body, or resetting the shots.
    _s.realm.beat=_s.clock;
    if(!_s.realm.second)_s.firstSide=-_s.firstSide;
}

function DoG_RealmStep(_s,_p,_dt){
    var _v=_s.realm;
    if(_v.released<0)return;
    var _t=_s.clock-_v.beat;
    var _turn=_s.mode=="surge" && !_v.second;
    var _through=_s.mode!="gate" && _s.series>1;
    if((_turn || _through) && _t>=12 && is_undefined(_v.next)){
        var _pt=DoG_NextFlank(_s,_p,_turn?3:_s.series-1);
        _v.next={px:_pt[0],py:_pt[1]};
    }
    if(_through && _v.cutAt<_v.released){
        var _at=_v.second?3:24;
        if(_t>=_at)DoG_RealmCut(_s,_p,_v.released+_at);
    }
    if(_turn && _t>=44){
        _v.second=true;_s.series=3;DoG_Open(_s,_p);
    }
    if(array_length(_s.volley)==0)return;
    DoG_TrackVolley(_s,_p,_dt);
    DoG_BeamContact(_s,_p);
    if(DoG_VolleyTime(_s)<_s.volleyEnd)return;
    _s.volley=[];
    if(_s.mode=="surge"){
        DoG_Cease(_s);
        _s.mode="unfold";_s.age=0;
        DoG_Play(_s.audio,"ice3",.24,false);
    }
}
