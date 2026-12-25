// A room transition must preserve the fight. Use the game's real region
// change and a native recall item, with a disposable player on an open tile.
function DoGT_Call(_name){return method(undefined,asset_get_index(_name));}
function DoGT_Check(_pass,_what){
    show_debug_message((_pass?"QOLPROBE_PASS ":"QOLPROBE_FAIL ")+_what);
    if(!_pass)game_end();
    return _pass;
}
OnModLoad(function(){global.DoGTravelTest={f:0,t:0,stage:0,wait:0,recall:false};});
OnModUpdate(function(){
    var _q=global.DoGTravelTest,_p=MY_PLAYER,_s=global.DevourerOfGods;
    _q.f++;
    if(_q.f==25){
        var _i=variable_global_get("__LOAD_INFORMATION");
        _i.player="@QA_PLAYER@";_i.mainIslandName="@QA_WORLD_SLOT@";
        DoGT_Call("game_load_save")("@QA_WORLD@");
    }
    if(_q.f>2200){DoGT_Check(false,"travel timeout "+string(_q.stage));return;}
    if(!instance_exists(_p)||!MINIMAP.initialized||_p.netRegion!=WORLD.currentRegion)return;
    _q.t++;
    if(_q.t==50){
        var _bag=variable_global_get("__INVENTORY"),_bar=variable_global_get("__QUICKSLOT");
        Container.Clear(_bag);DoGT_Call("container_item_add_position")(0,0,160,_bag,4);
        _bar.selected=0;_bar.selectedShow=0;
        Entity.SetPosition(_p,4808,5160);
    }
    if(_q.t<100)return;
    _p.canBeDamaged=false;_p.inputAllowed=true;
    if(_q.stage==0){
        DevourerOfGods_Start(_s,_p);
        DoG_BeginForm(_s,2);_s.hp=162850;_s.hpBar=_s.hp;_s.stage="second";_s.gateKind="normal";
        DoG_Open(_s,_p);DoG_Hunt(_s,false);_s.dir=180;
        DoG_Travel(_s,695);_q.seed=_s.seed;_q.before=_s.hp;_q.stage=1;_q.wait=45;
        show_debug_message("TRAVEL_ITEM "+string(Item.GetProperty(_p.equippedItem,E_ITEM_DATA.name)));
        return;
    }
    if(!_s.active || _s.seed!=_q.seed || _s.hp>_q.before || _s.hp<=90000 || _s.stage!="second" || _s.phase!=2){
        DoGT_Check(false,"travel changed encounter "+string([_q.stage,_s.active,_s.seed,_s.hp,_s.stage]));return;
    }
    // Native allies near the return point can hit the boss. A transfer
    // may not heal it, switch form, or create a new encounter.
    if(_s.hp<_q.before)show_debug_message("TRAVEL_DAMAGE "+string([_q.before,_s.hp]));
    _q.before=_s.hp;
    if(_p.onRecall)_q.recall=true;
    if(_q.stage<=2){
        variable_global_set("__MOUSE_WINDOW_X__",565);
        variable_global_set("__MOUSE_WINDOW_Y__",265);
        variable_global_set("__MOUSE_X__",_p.x+65);
        variable_global_set("__MOUSE_Y__",_p.y);
    }
    if(_q.stage==2 && _q.wait>0 && _q.wait>=81){
        variable_global_set("__K_USE_ITEM_PRESSED",false);variable_global_set("__K_USE_ITEM",true);
    }
    if(_q.stage==2 && _q.wait==80){
        variable_global_set("__K_USE_ITEM",false);variable_global_set("__K_USE_ITEM_RELEASED",true);
    }
    if(_q.wait>0){_q.wait--;return;}
    if(_s.travelling)return;
    if(_q.stage==1){
        _q.x=_p.x;_q.y=_p.y;_q.time=_s.clock;
        variable_global_set("__K_USE_ITEM_PRESSED",true);variable_global_set("__K_USE_ITEM",true);
        variable_global_set("__K_USE_ITEM_RELEASED",false);
        _q.stage=2;_q.wait=240;return;
    }
    if(_q.stage==2){
        show_debug_message("TRAVEL_RECALL "+string([_q.recall,_p.x,_p.y,_q.x,_q.y,_s.clock,_s.hp]));
        _q.recalled=_s.clock>_q.time && point_distance(_p.x,_p.y,_q.x,_q.y)>100;
        // Continue through both native region changes even if the scroll was blocked.
        _q.time=_s.clock;_q.stage=3;_q.wait=76;
        DoGT_Call("world_change_region")(2,true,undefined,undefined,undefined,undefined);return;
    }
    if(_q.stage==3 || _q.stage==4){
        var _target=_q.stage==3?2:0;
        if(_p.netRegion!=_target)return;
        if(!DoG_CanStrike(_s))return;
        var _parts=0,_wrong=0;
        for(var _i=0;_i<array_length(_s.chain);_i++){
            var _m=_s.chain[_i].mob;
            if(instance_exists(_m)){_parts++;if(_m.netRegion!=_target)_wrong++;}
        }
        show_debug_message("TRAVEL_REGION "+string([_target,_s.region,_s.mode,_s.clock,_parts,_wrong,_s.hp]));
        if(!DoGT_Check(_s.region==_target && _s.clock>_q.time && _wrong==0 && _parts>0,"preserved battle in region "+string(_target)))return;
        if(_q.stage==4){
            if(!DoGT_Check(_q.recalled,"same encounter after native recall"))return;
            show_debug_message("QOLPROBE_DONE");game_end();return;
        }
        _q.time=_s.clock;_q.stage=4;_q.wait=76;
        DoGT_Call("world_change_region")(0,true,undefined,undefined,undefined,undefined);
    }
});
