// Disposable saves only. Switch languages before loading the world.
// Provide only the raw materials. The summon must come from native crafting.
function DoGR_Call(_name){return method(undefined,asset_get_index(_name));}
function DoGR_Check(_ok,_label){
    show_debug_message((_ok?"QOLPROBE_PASS ":"QOLPROBE_FAIL ")+_label);
    if(!_ok)game_end();
    return _ok;
}
function DoGR_Locale(_s,_q,_c){
    var _lang=_q.language,_zh=_lang==7 || _lang==8;
    var _db=variable_global_get("__DB_ITEM"),_recipes=variable_global_get("__DB_RECIPE");
    var _dict=variable_global_get("__DICTIONARY_DB_ITEM__");
    var _id=ds_map_find_value(_dict,_q.worm),_n=0,_count=0;
    for(var _i=1;_i<array_length(_db);_i++){
        if(is_array(_db[_i]) && _db[_i][1]==_q.worm)_n++;
    }
    for(var _j=1;_j<array_length(_recipes);_j++){
        if(is_array(_recipes[_j]) && _recipes[_j][2]==_q.worm)_count++;
    }
    var _item=_db[_id],_name=_item[2],_hint=_item[E_ITEM_DATA.description];
    var _pass=_lang==variable_global_get("__LANG_ENUM") && _s.locale==_lang && _s.cn==_zh &&
        _name==(_zh?"宇宙之虫":"Cosmic Worm") && _hint==(_zh?"召唤神明吞噬者。":"Summons the Devourer of Gods.") &&
        _s.title==(_zh?"神明吞噬者":"The Devourer of Gods") && _item[E_ITEM_DATA.icon]==_s.icon && _n==1 && _count==1;
    return DoGR_Check(_pass,"language "+string([_lang,_name,_s.title,_hint,_n,_count]));
}
function DoGR_Craft(_q,_c){
    var _r=variable_struct_get(_c.recipes,"DevourerOfGods@make_worm");
    var _recipe=variable_global_get("__DB_RECIPE")[_r];
    var _station=variable_global_get("__DB_INTERACTABLE")[_recipe[3]];
    var _items=variable_global_get("__DB_ITEM"),_sun=-1,_moon=-1;
    for(var _j=1;_j<array_length(_items);_j++){
        var _raw=_items[_j];
        if(!is_array(_raw))continue;
        if(_raw[1]=="solarite_ingot")_sun=_raw[0];
        if(_raw[1]=="lunarite_ingot")_moon=_raw[0];
    }
    if(!DoGR_Check(_sun>0 && _moon>0,"native ingot identifiers"))return;
    var _types=variable_global_get("__STR_E_INTERACTABLE_DATA"),_tables=variable_global_get("__DB_CRAFT_TABLE");
    var _stationIndex=_station[_types.crafting_table];
    var _group=_tables[_stationIndex][2];
    var _present=0;
    for(var _k=0;_k<array_length(_group);_k++){
        if(is_array(_group[_k]) && _group[_k][0]==_r)_present++;
    }
    if(!DoGR_Check(_station[1]=="working_table" && _present==1 && _recipe[2]==_q.worm && _recipe[5]==1,
        "one working table recipe "+string([_r,_station[1],_sun,_moon])))return;
    var _bag=variable_global_get("__INVENTORY");
    Container.Clear(_bag);
    var _add=DoGR_Call("container_item_add_position"),_count=DoGR_Call("container_count_item"),_can=DoGR_Call("craft_can_craft_item");
    _add(1,0,_sun,_bag,5);_add(2,0,_moon,_bag,4);
    show_debug_message("DoGR_COST "+string([_count(_bag,_sun),_count(_bag,_moon),_count(_bag,_q.worm),_can(_r)]));
    if(!DoGR_Check(!_can(_r) && _count(_bag,_q.worm)==0,"four lunarite ingots are insufficient"))return;
    _add(3,0,_moon,_bag,1);
    if(!DoGR_Check(_can(_r),"enough materials for one Cosmic Worm"))return;
    DoGR_Call("craft_item")(_r);
    if(!DoGR_Check(_count(_bag,_q.worm)==1 && _count(_bag,_sun)==0 && _count(_bag,_moon)==0 && !_can(_r),
        "native craft consumes five of each and creates one worm"))return;
    for(var _x=0;_x<10;_x++){
        var _o=Container.GetItem(_bag,_x,0);
        if(!is_undefined(_o) && Item.GetProperty(_o,E_ITEM_DATA.id)==_q.worm){
            var _bar=variable_global_get("__QUICKSLOT");_bar.selected=_x;_bar.selectedShow=_x;
            _q.slot=_x;break;
        }
    }
    DoGR_Check(_q.slot>=0,"crafted item in hotbar "+string(_q.slot));
}
OnModLoad(function(){
    global.RiftReleaseQA={frame:0,t:0,language:0,slot:-1,shot:"",worm:"DevourerOfGods"+"@worm"};
});
OnModUpdate(function(){
    var _q=global.RiftReleaseQA,_s=global.DevourerOfGods,_c=variable_global_get("__DevourerOfGods_Content");
    _q.frame++;
    if(_q.frame<60)return;
    if(_q.frame<335){
        var _part=(_q.frame-60) mod 25;
        if(_part==0){
            _q.language=(_q.frame-60) div 25;
            if(_q.language==10)_q.language=8;
            DoGR_Call("change_language")(_q.language);
        }
        if(_part==18){
            if(!DoGR_Check(_c.status=="ok","content "+string(_c.status)))return;
            DoGR_Locale(_s,_q,_c);
        }
        return;
    }
    if(_q.frame==335){
        var _load=variable_global_get("__LOAD_INFORMATION");
        _load.player="@QA_PLAYER@";_load.mainIslandName="@QA_WORLD_SLOT@";
        DoGR_Call("game_load_save")("@QA_WORLD@");return;
    }
    var _p=MY_PLAYER;
    if(!instance_exists(_p)||!MINIMAP.initialized||_p.netRegion!=WORLD.currentRegion)return;
    _q.t++;_p.inputAllowed=true;
    var _t=_q.t;
    // The test island has a cleared platform outside the storage radius.
    if(_t==22)Entity.SetPosition(_p,4808,5160);
    if(_t==60){DoGR_Craft(_q,_c);return;}
    if(_t==82){
        if(!DoGR_Check(Item.GetProperty(_p.equippedItem,E_ITEM_DATA.id)==_q.worm,"crafted worm selected"))return;
        _q.shot="crafted";
        if(variable_global_exists("__JEI_API")){
            var _api=variable_global_get("__JEI_API"),_refresh=_api.refresh,_read=_api.getRecipes;
            _refresh();
            var _rows=_read(_c.items[0].id);
            if(!DoGR_Check(array_length(_rows)==1 && array_length(_rows[0].groups)==2 &&
                _rows[0].groups[0].amount==5 && _rows[0].groups[1].amount==5,"one JEI recipe with both ingots"))return;
        }
    }
    if(_t>=96){
        var _press=_t==96 || _t==305 || _t==401 || _t==502;
        var _release=_t==97 || _t==306 || _t==402 || _t==503;
        variable_global_set("__MOUSE_WINDOW_X__",display_get_gui_width()*.62);
        variable_global_set("__MOUSE_WINDOW_Y__",display_get_gui_height()*.54);
        variable_global_set("__K_USE_ITEM_PRESSED",_press);
        variable_global_set("__K_USE_ITEM",_press);
        variable_global_set("__K_USE_ITEM_RELEASED",_release);
    }
    if(_t==170){
        _q.seed=_s.seed;_q.start=_s.clock;
        if(!DoGR_Check(_s.active && _s.mode=="unseal" && _s.hp==200000 && _s.phase==1,"summon "+string(_t)))return;
    }
    if(_t==245)_q.shot="beam";
    if(_t==369 || _t==560){
        var _n=DoGR_Call("container_count_item")(variable_global_get("__INVENTORY"),_q.worm);
        if(!DoGR_Check(_s.active && _n==1 && array_length(_s.chain)==75 && _s.banner==0 &&
            _s.seed==_q.seed && _s.clock>_q.start && _s.hp==200000,
            "repeated use cannot stop or restart the encounter "+string(_t)))return;
        _q.start=_s.clock;
        if(_t==560){show_debug_message("QOLPROBE_DONE");game_end();}
    }
});
OnModDrawGUIEnd(function(){
    var _q=global.RiftReleaseQA;
    if(_q.shot!=""){screen_save("@QA_GAME@"+_q.shot+".png");_q.shot="";}
});
