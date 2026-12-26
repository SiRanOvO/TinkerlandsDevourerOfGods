// Native hitboxes accept melee, projectiles and minions. The disposable hosts
// never die for loot. The active form applies the head or armour multiplier.
function DoG_Blank() {}
function DoG_Host(_s,_part) {
    var _m=_s.spawn(_part.px,_part.py,_s.row);
    _m.aiUpdateEnabled=false;
    _m.canMove=false; _m.collides=false; _m.despawnEnabled=false;
    _m.knockbackImmune=true; _m.sndDoesStepSound=false;
    _m.draw="DoG_Blank";_m.castShadow=false;_m.bodyDamage=0;
    _m.hpMax=1000000;_m.hp=_m.hpMax;_m.defense=_s.armor;
    _m.name=_s.title;
    _m.sprMask=_s.mask;_m.mask_index=_s.mask;
    _part.mob=_m;
}

function DoG_Remove(_part) {
    if (instance_exists(_part.mob)) instance_destroy(_part.mob);
    _part.mob=noone;
}

function DoG_Hosts(_s,_dt) {
    var _open=DoG_CanStrike(_s);
    var _l=CAMERA_X-120,_r=CAMERA_X+display_get_gui_width()/GUI_SCALE+120;
    var _u=CAMERA_Y-120,_d=CAMERA_Y+display_get_gui_height()/GUI_SCALE+120;
    for(var _i=0;_i<array_length(_s.chain);_i++){
        var _b=_s.chain[_i];
        if (!_b.shown || _b.fade<.4 || !_open || _b.px<_l || _b.px>_r || _b.py<_u || _b.py>_d) {
            if (instance_exists(_b.mob)) DoG_Remove(_b);
            continue;
        }
        if (!instance_exists(_b.mob)) DoG_Host(_s,_b);
        var _m=_b.mob;
        _m.canBeDamaged=true;
        _m.x=_b.px; _m.y=_b.py;
        _m.phyX=_b.px;_m.phyY=_b.py;
        _m.drawX=_b.px;_m.drawY=_b.py;
        _m.hSpeed=0;_m.vSpeed=0;
        _m.image_xscale=(_i==0 ? 2.35 : (_b.last?2.1:(_s.phase==2?1.9:1.5)))*_s.bodyScale;
        _m.image_yscale=_m.image_xscale;
    }
}

function DoG_Collect(_s){
    if(!DoG_CanStrike(_s))return;
    var _units=_s.fraction;
    for(var _i=0;_i<array_length(_s.chain);_i++){
        var _b=_s.chain[_i],_m=_b.mob;
        if(!instance_exists(_m))continue;
        var _hit=_m.hpMax-_m.hp;
        if(_hit<=0)continue;
        _m.hp=_m.hpMax;
        _b.lastHit=_s.clock;
        if(_i==0)_s.headGlow=10;
        // The receiver has already applied armour. Include every struck
        // segment, including the tail, without inferring projectile type.
        _units+=max(100,_hit*(_i==0?_s.headPercent:_s.platePercent));
    }
    var _loss=floor(_units/100);
    _s.fraction=_units mod 100;
    if(_loss<=0)return;
    var _reserve=DoG_Reserve(_s);
    _s.hp=max(_reserve,_s.hp-_loss);
    if(_s.hp==_reserve)_s.fraction=0;
    _s.hitGlow=8;
}

function DoG_Hurt(_s,_p,_damage,_source,_xx,_yy) {
    if (!instance_exists(_source) || !_p.canBeDamaged || _p.isDead) return false;
    var _hit=method(_source,_s.hitScript)(_p,0,_damage,0,0,_xx,_yy,0,1,0,_source,1);
    // Defence, dodge and the cross-source cooldown all belong to entity_hit.
    if (_hit.success) _s.struck=10;
    return _hit.success;
}

function DoG_Source(_s,_p){
    if(!instance_exists(_s.emitter)) {
        var _tmp={px:_p.x+86,py:_p.y,mob:noone};
        DoG_Host(_s,_tmp);
        _s.emitter=_tmp.mob;
        _s.emitter.canBeDamaged=false;
    }
}

// Closest time of approach in relative coordinates. An emerging plate
// has no previous point on this side of the gate.
function DoG_Nearest(_x,_y,_dx,_dy){
    return clamp(-(_x*_dx+_y*_dy)/max(.0001,_dx*_dx+_dy*_dy),0,1);
}

function DoG_Contact(_s,_p){
    DoG_CheckSpan(_s,_p,0,1);
}

function DoG_CheckSpan(_s,_p,_f0,_f1){
    if(!DoG_CanTouch(_s))return;
    var _x0=lerp(_s.prevX,_p.x,_f0),_y0=lerp(_s.prevY,_p.y-6,_f0);
    var _x1=lerp(_s.prevX,_p.x,_f1),_y1=lerp(_s.prevY,_p.y-6,_f1);
    for(var _i=0;_i<array_length(_s.chain);_i++){
        var _b=_s.chain[_i];
        if(!_b.shown || _b.fade<1)continue;
        if(_i==0 && _s.distance>=_s.endAt)continue;
        var _x=_b.oldx-_x0,_y=_b.oldy-_y0;
        var _dx=_b.px-_x1-_x,_dy=_b.py-_y1-_y;
        var _u=_b.was?DoG_Nearest(_x,_y,_dx,_dy):1;
        var _d=point_distance(0,0,_x+_u*_dx,_y+_u*_dy);
        var _radius=(_i==0?(_s.phase==2?20:17):(_s.phase==2?14:11))*_s.bodyScale;
        if(_d<=_radius){
            // Contact is independent of the availability of weapon targets.
            var _source=_b.mob;
            if(!instance_exists(_source)){DoG_Source(_s,_p);_source=_s.emitter;}
            var _ok=DoG_Hurt(_s,_p,DoG_TouchPower(_s,_i==0),_source,_b.px,_b.py);
            if(_i==0 && _ok){
                _s.inkAge=0;_s.inkDir=_b.dir;
                DoG_Play(_s.audio,"steel",.20,false);
                _s.inkX=lerp(_x0,_x1,_u);_s.inkY=lerp(_y0,_y1,_u);
                if(_p.hp>0)DoG_HeadLine(_s);
            }
            return;
        }
    }
}

function DevourerOfGods_Start(_s,_p) {
    if(_s.audio.ending>0)DoG_Release(_s.audio);
    _s.active=true;_s.player=_p;_s.island=WORLD.name;_s.region=_p.netRegion;
    _s.cycle=0;_s.clock=0;_s.change=false;
    _s.biteAge=100;_s.nextSnap=0;_s.speed=0;
    _s.struck=0;_s.banner=0;
    _s.volley=[];_s.orbs=[];_s.entry=false;_s.rebirth=false;_s.series=1;
    DoG_ResetFlow(_s);
    _s.line=-1;_s.said=array_create(25,false);_s.headCount=0;_s.talkWait=0;_s.away=0;_s.seed++;
    _s.prevX=_p.x;_s.prevY=_p.y-6;
    _s.lastPX=_p.x;_s.lastPY=_p.y;_s.heading=0;_s.vx=0;_s.vy=0;
    // The sampled spine also defines the two endpoints in combat.
    var _segments=array_length(_s.skyTrack[0])-2;
    _s.chain=[];
    for(var _i=0;_i<_segments+2;_i++) {
        array_push(_s.chain,{mob:noone,lastHit:-99,last:_i==_segments+1,px:_p.x,py:_p.y,dir:0,shown:false,fade:0});
    }
    _s.pitch=6;
    _s.track=array_create(ceil((_segments*37+65)/_s.pitch)+3);
    _s.row=DevourerOfGods_IndexRows(variable_global_get("__DB_MOB")).toad_purple;
    _s.applyPulse=method(_p,asset_get_index("entity_hp_recover"));
    _s.emitter=noone;
    DoG_First(_s,_p);
}

function DevourerOfGods_Stop(_s,_won) {
    DoG_RealmLand(_s);
    _s.realm=undefined;
    _s.applyPulse=undefined;
    if(surface_exists(_s.lipSurface))surface_free(_s.lipSurface);
    _s.lipSurface=-1;
    for(var _i=0;_i<array_length(_s.chain);_i++)DoG_Remove(_s.chain[_i]);
    DoG_Cease(_s);
    _s.intro=undefined;_s.active=false;_s.travelling=false;_s.mode="idle";_s.chain=[];_s.track=[];
    _s.arc=undefined;
    _s.line=-1;
    _s.banner=_won?_s.victoryTime:0;
    if(_won && _s.audio.file!=""){
        DoG_Song(_s.audio,"eulogy");_s.audio.ending=960;
    }else DoG_Release(_s.audio);
}

// Rebase room-space coordinates only when the native player finishes a
// transfer. A normal walk or dash never drags a gate or a locked ray.
function DoG_Arrive(_s,_p){
    _s.travelling=false;
    var _dx=_p.x-_s.lastPX,_dy=_p.y-_s.lastPY;
    _s.island=WORLD.name;_s.region=_p.netRegion;
    _s.lastPX=_p.x;_s.lastPY=_p.y;_s.prevX=_p.x;_s.prevY=_p.y-6;
    _s.vx=0;_s.vy=0;
    // A receiver belongs to its native region. Recreate it from its plate
    // on the next update, keeping pending damage and the existing HP bar.
    DoG_Collect(_s);
    for(var _i=0;_i<array_length(_s.chain);_i++){
        var _b=_s.chain[_i];
        DoG_Remove(_b);
        _b.px+=_dx;_b.py+=_dy;
        if(variable_struct_exists(_b,"oldx")){_b.oldx+=_dx;_b.oldy+=_dy;}
        if(variable_struct_exists(_b,"ashX")){_b.ashX+=_dx;_b.ashY+=_dy;}
    }
    if(instance_exists(_s.emitter))instance_destroy(_s.emitter);
    _s.emitter=noone;
    var _anchors=[["hx","hy"],["cx","cy"],["gx","gy"],["sx","sy"],["ax","ay"],
        ["lockX","lockY"],["orbitX","orbitY"],["returnX","returnY"],["finishX","finishY"],
        ["biteX","biteY"],["wakeX","wakeY"],["inkX","inkY"]];
    for(var _i=0;_i<array_length(_anchors);_i++){
        var _key=_anchors[_i][0],_other=_anchors[_i][1];
        if(!variable_struct_exists(_s,_key))continue;
        variable_struct_set(_s,_key,variable_struct_get(_s,_key)+_dx);
        variable_struct_set(_s,_other,variable_struct_get(_s,_other)+_dy);
    }
    var _positions=[_s.track,_s.orbs,_s.bolts,_s.lenses,_s.volley];
    for(var _i=0;_i<array_length(_positions);_i++){
        var _points=_positions[_i];
        for(var _j=0;_j<array_length(_points);_j++){
            var _point=_points[_j];
            if(!is_struct(_point))continue;
            _point.px+=_dx;_point.py+=_dy;
            if(variable_struct_exists(_point,"ox")){_point.ox+=_dx;_point.oy+=_dy;}
        }
    }
    if(!is_undefined(_s.arc)){_s.arc.cx+=_dx;_s.arc.cy+=_dy;}
    if(_s.mode=="unseal"){_s.intro.siteX+=_dx;_s.intro.groundY+=_dy;}
    var _v=_s.realm;
    if(!is_undefined(_v)){
        _v.homeX=_p.x;_v.homeY=_p.y;
        if(!is_undefined(_v.next)){_v.next.px+=_dx;_v.next.py+=_dy;}
    }
}

function DoG_Update(_s,_p,_dt){
    _s.age+=_dt;_s.clock+=_dt;
    _s.biteAge+=_dt;_s.wakeAge+=_dt;_s.inkAge+=_dt;
    _s.prevX=_s.lastPX;_s.prevY=_s.lastPY-6;
    if(point_distance(_s.lastPX,_s.lastPY,_p.x,_p.y)>.15)
        _s.heading=point_direction(_s.lastPX,_s.lastPY,_p.x,_p.y);
    // A stationary player keeps the last useful bearing.
    // A brief history of actual movement. A dash may bias the lead but
    // cannot drag a volley across the entire room in a single update.
    var _blend=1-power(.80,_dt);
    _s.vx=lerp(_s.vx,clamp((_p.x-_s.lastPX)/_dt,-5,5),_blend);
    _s.vy=lerp(_s.vy,clamp((_p.y-_s.lastPY)/_dt,-5,5),_blend);
    _s.lastPX=_p.x;_s.lastPY=_p.y;
    _s.struck=max(0,_s.struck-_dt);
    _s.headGlow=max(0,_s.headGlow-_dt);
    _s.embers=max(0,_s.embers-_dt);
    _s.hitGlow=max(0,_s.hitGlow-_dt);
    DoG_Collect(_s);
    _s.hpBar=lerp(_s.hpBar,_s.hp,min(1,_dt*.048));
    if (_s.mode=="death") {
        DoG_DeathTick(_s,_p,_dt);
        if(_s.age>=_s.detonate+76)DevourerOfGods_Stop(_s,true);
        return;
    }
    if (_s.hp<=0){
        DoG_BeginDeath(_s);
        return;
    }
    if (DoG_Chapter(_s,_p)){
        DoG_Hosts(_s,_dt);
        return;
    }
    if(_s.stage=="crisis" && _s.starTime<180){
        _s.starTime=min(180,_s.starTime+_dt);
        _s.star=DoG_Smooth(_s.starTime/180);
    }
    if(_s.mode=="shift"){
        DoG_Interlude(_s,_p);
        if(_s.age>=_s.shiftEnd){
            _s.stage="second";_s.change=false;
            DoG_BeginForm(_s,2);
            _s.series=1;_s.rebirth=true;_s.entry=false;_s.gateKind="rebirth";
            DoG_Open(_s,_p);
        }
        return;
    }
    _s.moveTime=_dt;
    _s.air=clamp(_s.air+(DoG_IsHigh(_s)?1:-1)*_dt/14,0,1);
    if(_s.mode=="unseal"){
        DoG_Move(_s,_p,_dt);
        if(_s.mode=="rush"){DoG_Hosts(_s,_dt);DoG_Contact(_s,_p);}
        return;
    }
    if(_s.mode=="vanish"){DoG_Vanish(_s,_p,_dt);return;}
    if(_s.mode=="fold" || _s.mode=="unfold"){DoG_RealmTransit(_s,_p);return;}
    if(!is_undefined(_s.realm)){
        DoG_RealmStep(_s,_p,_dt);
        if(_s.mode=="unfold")return;
    }
    if(_s.mode=="circle" || _s.mode=="beams"){
        var _live=_s.mode=="beams";
        if(_live){
            DoG_TrackVolley(_s,_p,_dt);
            DoG_BeamContact(_s,_p);
        }
        DoG_Circle(_s,_p,_dt);
        if(!_live && _s.distance>=_s.formationEnd)DoG_Wave(_s,_p,0);
        else if(_live && _s.age>=_s.volleyEnd)DoG_AfterGrid(_s,_p);
    }else if(_s.stage=="counter" || _s.stage=="finish"){
        DoG_ReturnStep(_s,_p,_dt);
    }else if(_s.mode!="surge"){
        DoG_Move(_s,_p,_dt);
        DoG_Snap(_s);
        DoG_Contact(_s,_p);
    }
    DoG_Hosts(_s,_dt);
    DoG_Orbs(_s,_p,_dt);
    DoG_BoltStep(_s,_p,_dt);
    DoG_Corrosion(_s,_p);
}
