OnModLoad(function(){
    global.DevourerOfGods={
        active:false,travelling:false,mode:"idle",bodyScale:.9,banner:0,victoryTime:198,locale:-1,audio:DoG_AudioInit(),
        hiddenProp:undefined,lipSurface:-1,realm:undefined,tear:undefined,recoil:undefined,
        art:undefined,skyTrack:json_parse(@SKYPATH@),player:noone,chain:[],emitter:noone,reach:540,
        mask:asset_get_index("sprItemChestWoodBig"),
        spawn:method(undefined,asset_get_index("create_mob")),hitScript:asset_get_index("entity_hit"),
        cyan:make_color_rgb(72,246,255),ice:make_color_rgb(207,251,255),
        violet:make_color_rgb(110,61,193),pink:make_color_rgb(255,87,181),
        dark:make_color_rgb(18,10,39),gold:make_color_rgb(255,228,148),
        navy:make_color_rgb(5,9,29),plum:make_color_rgb(28,6,48),
        lilac:make_color_rgb(174,126,255),abyss:make_color_rgb(7,3,27),
        ocean:make_color_rgb(16,84,155),aqua:make_color_rgb(60,255,255),
        magenta:make_color_rgb(255,95,254),scarlet:make_color_rgb(255,63,88),
        monologue:json_parse(@INTERMISSION@),lines:json_parse(@LINES@),lastWords:json_parse(@FAREWELL@),line:-1,lineAge:0,talkWait:0,hue:0,seed:0,
        measure:method(undefined,asset_get_index("scribble")),
        containerOpen:method(undefined,asset_get_index("container_get_open")),
        textScale:method(undefined,asset_get_index("draw_get_text_scale"))
    };
});

function DoG_Language(_s,_c) {
    var _cn=DevourerOfGods_Chinese(),_db=variable_global_get("__DB_ITEM");
    _s.title=_cn?"神明吞噬者":"The Devourer of Gods";
    _s.epithet=_cn?"自命不凡的":"The Conceited";
    _s.introName=_cn?_s.title:"Devourer of Gods";
    _s.won=_cn?"神明吞噬者已被击败！":"The Devourer of Gods has been defeated!";
    _s.cn=_cn;_s.runs={};
    var _hint=_cn?"召唤神明吞噬者。":"Summons the Devourer of Gods.";
    var _i=_c.items[0].id;
    _db[_i][E_ITEM_DATA.icon]=_s.icon;
    _db[_i][E_ITEM_DATA.ingame_sprite]=_s.icon;
    _db[_i][E_ITEM_DATA.description]=_hint;
    variable_global_set("__DB_ITEM",_db);
    _s.locale=_c.locale;
    if(_cn) {
        var _font=method(undefined,asset_get_index("font_ttf_ensure"));
        var _glyphs=_s.title+_s.won+_s.epithet+_hint;
        for(var _k=0;_k<array_length(_s.lines);_k++)_glyphs+=_s.lines[_k][1];
        for(var _k=0;_k<array_length(_s.lastWords[1]);_k++)_glyphs+=_s.lastWords[1][_k];
        _glyphs+=_s.monologue[0][1]+_s.monologue[1][1];
        _font(_glyphs,variable_global_get("__FONTS").normalString);
    }
}

function DoG_OpeningVisible(_s){
    return _s.active && _s.entry && _s.mode=="unseal";
}

// A full-screen curtain must not hide interactive native controls. Suspend
// its clock and its sounds together, leaving ordinary combat unchanged.
function DoG_Suspended(_s,_p){
    if(variable_global_get("__PAUSE_ENTITIES") || _p.in_cutscene)return true;
    if(MINIMAP.fullscreen && _s.active)return true;
    if(!DoG_OpeningVisible(_s) && _s.mode!="shift" && is_undefined(_s.realm))return false;
    var _open=_s.containerOpen,_bag=variable_global_get("__INVENTORY");
    return _open(_bag);
}

OnModUpdate(function(){
    var _s=global.DevourerOfGods,_c=variable_global_get("__DevourerOfGods_Content");
    DoG_RestoreView(_s);
    DoG_RealmRelease(_s);
    if (_c.status=="ok" && _c.locale>=0 && !is_undefined(_s.art) && _s.locale!=_c.locale) DoG_Language(_s,_c);
    if (!_s.active && _s.banner==0 && _s.audio.ending<=0 && _s.line<0)return;
    var _p=MY_PLAYER;
    // Never carry an encounter into another player's session.
    if(!instance_exists(_p) || _p.isDead || (_s.active && _s.player!=_p)) {
        if(_s.active){
            var _loss=instance_exists(_p) && _p.isDead && _p==_s.player;
            DevourerOfGods_Stop(_s,false);
            if(_loss)DoG_Quote(_s,DoG_DefeatLine(_s));
        }
        if(_s.line>=0)DoG_WordsTick(_s,1);
        if(_s.audio.ending>0)DoG_Release(_s.audio);
        _s.banner=0;
        return;
    }
    if(_s.active && (!_s.travelling && (_s.region!=_p.netRegion || _s.island!=WORLD.name)
        || !MINIMAP.initialized || _p.netRegion!=WORLD.currentRegion || _p.onRecall)){
        // World travel can resolve the landing position one step later.
        _s.travelling=true;
        DoG_PauseMusic(_s.audio,true);
        return;
    }
    if(_s.travelling)DoG_Arrive(_s,_p);
    var _pause=DoG_Suspended(_s,_p);
    DoG_PauseMusic(_s.audio,_pause);
    if(_pause){DoG_RealmProtect(_s);return;}
    var _dt=variable_global_get("__DT");
    if (_dt<=0)return;
    _s.banner=max(0,_s.banner-min(3,_dt));
    if(_s.active)DoG_Update(_s,_p,min(3,_dt));
    if(!is_undefined(_s.tear))DoG_TearStep(_s);
    _s.hue+=min(3,_dt);
    DoG_WordsTick(_s,min(3,_dt));
    DoG_Audio(_s,min(3,_dt));
    DoG_RealmProtect(_s);
});

OnModDraw(function(){
    var _s=global.DevourerOfGods;
    if(!_s.active || _s.travelling)return;
    DoG_RealmRelease(_s);
    // The native carried-item layer resumes once the brief use pose ends.
    // Omit only the airborne prop while the player is drawn this frame.
    if(_s.mode=="unseal" && _s.age>=_s.intro.cast && instance_exists(_s.player)){
        var _p=_s.player;
        if(!is_undefined(_p.carryingItem) && _p.carryingItem==_s.intro.held){
            _s.hiddenProp=_p.carryingItem;
            _p.carryingItem=undefined;
        }
    }
    for(var _i=0;_i<array_length(_s.chain);_i++){
        var _m=_s.chain[_i].mob;
        if(instance_exists(_m))_m.visible=false;
    }
    if(instance_exists(_s.emitter))_s.emitter.visible=false;
});

// The native world pass still has furniture depth and depth writes enabled.
// Temporarily ignore them for the airborne encounter only. Keep the real camera.
OnModDrawEnd(function() {
    var _s=global.DevourerOfGods;
    if(!is_undefined(_s.hiddenProp)){
        if(instance_exists(_s.player))_s.player.carryingItem=_s.hiddenProp;
        _s.hiddenProp=undefined;
    }
    if (!_s.active || _s.travelling || !instance_exists(MY_PLAYER) || MINIMAP.fullscreen) return;
    if(DoG_OpeningVisible(_s) && DoG_Suspended(_s,MY_PLAYER))return;
    if(_s.mode=="unseal" && ((_s.age>=_s.intro.pass && _s.age<_s.intro.returnAt) ||
        (_s.age>=_s.intro.covered && _s.age<_s.intro.reverse)))return;
    var _col=draw_get_color(),_alpha=draw_get_alpha();
    var _filter=gpu_get_texfilter();
    var _test=gpu_get_ztestenable(),_write=gpu_get_zwriteenable();
    gpu_set_ztestenable(false);
    gpu_set_zwriteenable(false);
    gpu_set_texfilter(false);
    DoG_World(_s);
    DoG_DrawOrbs(_s);
    gpu_set_texfilter(_filter);
    gpu_set_zwriteenable(_write);
    gpu_set_ztestenable(_test);
    draw_set_alpha(_alpha);draw_set_color(_col);
});

// Undo the view displacement before drawing any interface elements.
OnModDrawGUI(function(){DoG_RestoreView(global.DevourerOfGods);});

OnModDrawGUIEnd(function(){
    var _s=global.DevourerOfGods;
    if(is_undefined(_s.art)){
        _s.art=@ART@;
        _s.icon=_s.art.token;
    }
    if(_s.travelling || (!_s.active && _s.banner<=0 && _s.line<0) || !instance_exists(MY_PLAYER) || !MINIMAP.initialized)return;
    var _col=draw_get_color(),_alpha=draw_get_alpha();
    if(DoG_OpeningVisible(_s)){
        if(!DoG_Suspended(_s,MY_PLAYER) && _s.mode=="unseal"){
            var _filter=gpu_get_texfilter();
            gpu_set_texfilter(false);
            DoG_Curtain(_s);
            gpu_set_texfilter(_filter);
        }
        draw_set_alpha(_alpha);draw_set_color(_col);
        return;
    }
    if(_s.active && !MINIMAP.teleportMode)DoG_Map(_s);
    if(!MINIMAP.fullscreen){
        if(_s.active || _s.banner>0)DoG_Hud(_s);
        if(_s.mode=="shift")DoG_Narrate(_s);
        if(_s.line>=0)DoG_Taunt(_s);
        if(_s.mode=="death")DoG_LastWords(_s);
    }
    draw_set_alpha(_alpha);draw_set_color(_col);
});
