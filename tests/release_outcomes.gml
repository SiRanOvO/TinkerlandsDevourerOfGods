// Isolated actor and world only. Stage a lethal final hit, then exercise
// the native death and respawn path with the very same inventory item.
function DoGO_Call(_name){return method(undefined,asset_get_index(_name));}
function DoGO_Check(_ok,_label){
    show_debug_message((_ok?"QOLPROBE_PASS ":"QOLPROBE_FAIL ")+_label);
    if(!_ok)game_end();
    return _ok;
}
function DoGO_Use(_on){
    variable_global_set("__MOUSE_WINDOW_X__",575);variable_global_set("__MOUSE_WINDOW_Y__",260);
    variable_global_set("__K_USE_ITEM_PRESSED",_on);
    variable_global_set("__K_USE_ITEM",_on);
    variable_global_set("__K_USE_ITEM_RELEASED",!_on);
}
OnModLoad(function(){global.OutcomeQA={frame:0,t:0,part:0,seen:-1,dead:-1};});
OnPlayerDeath(function(){global.OutcomeQA.dead=global.OutcomeQA.t;});
OnModUpdate(function(){
    var _q=global.OutcomeQA,_p=MY_PLAYER,_s=global.DevourerOfGods;
    _q.frame++;
    if(_q.frame==25){
        var _i=variable_global_get("__LOAD_INFORMATION");
        _i.player="@QA_PLAYER@";_i.mainIslandName="@QA_WORLD_SLOT@";
        DoGO_Call("game_load_save")("@QA_WORLD@");
    }
    if(!instance_exists(_p)||!MINIMAP.initialized||_p.netRegion!=WORLD.currentRegion)return;
    _q.t++;var _t=_q.t;
    if(_t>2400){DoGO_Check(false,"outcome timeout "+string(_q.part));return;}
    var _bag=variable_global_get("__INVENTORY"),_key=variable_global_get("__DevourerOfGods_Content").items[0].key;
    var _bar=variable_global_get("__QUICKSLOT");
    if(_t==65){
        Container.Clear(_bag);DoGO_Call("container_item_add_position")(0,0,_key,_bag,1);
        _bar.selected=0;_bar.selectedShow=0;
    }
    if(_t<96)return;
    if(!_p.isDead)_p.inputAllowed=true;
    if(_t==96 || _t==97)DoGO_Use(_t==96);
    if(_t==146){
        if(!DoGO_Check(_s.active && _s.mode=="unseal","first activation"))return;
        _q.seed=_s.seed;
        DoG_BeginForm(_s,2);_s.stage="finish";_s.star=1;_s.gateKind="normal";
        DoG_Open(_s,_p);DoG_Hunt(_s,false);_s.dir=180;_s.moveTime=1;
        for(var _j=0;_j<38;_j++)DoG_Travel(_s,6);
        _s.hp=0;_q.part=1;
    }
    if(_q.part==1){
        if(_t==206 || _t==207)DoGO_Use(_t==206);
        if(_t==262 && !DoGO_Check(_s.active && _s.mode=="death" && _s.seed==_q.seed,
            "use during the dying sequence cannot restart it"))return;
        if(!_s.active){
            if(!DoGO_Check(_s.banner>0 && array_length(_s.chain)==0 && _s.hp==0,"victory ends combat"))return;
            _q.seen=_t;_q.part=2;
        }
    }else if(_q.part==2){
        var _since=_t-_q.seen;
        if(_since==19 || _since==20)DoGO_Use(_since==19);
        if(_since==69){
            if(!DoGO_Check(_s.active && _s.seed==_q.seed+1 && _s.mode=="unseal" && _s.hp==200000 && _s.banner==0,
                          "resummon after victory clears the old outcome"))return;
            _q.part=3;
            var _loss=method(_p,asset_get_index("entity_hp_recover"));
            _loss(-_p.hpMax-1,undefined,undefined,undefined,undefined);
        }
    }else if(_q.part==3 && _q.dead>=0){
        var _since=_t-_q.dead;
        if(_since==12 && !DoGO_Check(!_s.active && _s.banner==0 && array_length(_s.chain)==0 &&
            is_undefined(_s.realm) && _s.audio.channel==-1,"player death ends combat without victory"))return;
        if(_since==187){
            if(_p.hp<=0)method(_p,asset_get_index("player_respawn"))();
            _q.part=4;
        }
    }else if(_q.part==4 && !_p.isDead && _p.hp>0){
        _bar.selected=0;_bar.selectedShow=0;_q.seen=_t;_q.part=5;
        if(!DoGO_Check(DoGO_Call("container_count_item")(_bag,_key)==1,"original token retained after both outcomes"))return;
    }else if(_q.part==5){
        var _since=_t-_q.seen;
        if(_since==82 || _since==83)DoGO_Use(_since==82);
        if(_since==140){
            if(!DoGO_Check(_s.active && _s.seed==_q.seed+2 && _s.mode=="unseal" && _s.hp==200000,
                "resummon after respawn starts a fresh fight"))return;
            show_debug_message("QOLPROBE_DONE");game_end();
        }
    }
});
