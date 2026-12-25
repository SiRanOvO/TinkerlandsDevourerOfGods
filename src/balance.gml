// Normal encounter. Enemy damage passes through native defence exactly
// once on each physical receiver. Player damage uses the engine's inputs,
// not percentages of the current player's maximum life.
function DoG_BeginForm(_s,_phase){
    var _first=_phase==1;
    _s.phase=_phase;
    _s.maxhp=_first?200000:300000;
    _s.hp=_s.maxhp;_s.hpBar=_s.hp;
    _s.floorHP=round(_s.maxhp*.01);
    _s.enrageAt=round(_s.maxhp*(_first?.60:.50));
    _s.crisisAt=round(_s.maxhp*.30);
    _s.armor=50;
    _s.headPercent=_first?112:128;
    _s.platePercent=6;
    _s.fraction=0;_s.hitGlow=0;_s.headGlow=0;
    _s.damage={
        head:_first?428:488,
        dive:450,
        body:_first?175:195,
        flame:235,corrosion:11,
        star:255,
        wall:280,
        beam:_first?308:320,
        heavy:_first?340:362,
        wheel:235
    };
}

// The armoured tip of the tail is as hazardous as the other plates.
function DoG_TouchPower(_s,_head){
    if(!_head)return _s.damage.body;
    if(_s.mode=="dive" && _s.dive=="run")return _s.damage.dive;
    return _s.damage.head;
}

// A successful direct hit applies one timed mark. Like the native fire
// tick, an existing mark uses HP recovery with a negative value. It
// neither makes a new contact roll nor grants any hit protection.
function DoG_Ignite(_s){
    if(_s.corrosionUntil==0)_s.nextCorrosion=_s.clock+60;
    _s.corrosionUntil=_s.clock+300;
}

function DoG_Corrosion(_s,_p){
    if(_s.corrosionUntil==0)return;
    // Refreshes keep the next pulse aligned. A 1–3 tick step may cross
    // both the final pulse and the expiration time on the same update.
    var _pulse=_s.clock>=_s.nextCorrosion && _s.nextCorrosion<=_s.corrosionUntil;
    if(_s.clock>=_s.corrosionUntil)_s.corrosionUntil=0;
    if(!_pulse)return;
    _s.nextCorrosion+=60;
    if(!_p.canBeDamaged || _p.isDead || _p.hp<=0)return;
    var _apply=_s.applyPulse;
    _apply(-_s.damage.corrosion,undefined,undefined,undefined,undefined);
    _s.embers=15;
}
