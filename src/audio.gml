// Stored audio bank, local archive only. No network, extraction or temporary sound files.
function DoG_AudioInit(){
    var _a={table:json_parse(@SOUND_TABLE@),file:"",sounds:{},live:[],track:"",channel:-1,
        music:[],mix:0,level:-1,age:0,state:"",wave:-1,part:0,ending:0,paused:false};
    if(!audio_system_is_available())return _a;
    var _name="@SOUND_MEMBER@",_size=string_length(_name);
    var _header=buffer_create(_size+1,buffer_fixed,1);
    var _files=array_concat(["@PACKAGE@"],variable_global_get("__MOD_LIST__"));
    for(var _i=0;_i<array_length(_files);_i++){
        var _file="mods/"+_files[_i];
        if(!file_exists(_file))continue;
        buffer_load_partial(_header,_file,30,_size,0);
        if(buffer_peek(_header,0,buffer_string)==_name){_a.file=_file;break;}
    }
    buffer_delete(_header);
    if(_a.file=="")show_debug_message("DOG_AUDIO_FAIL missing audio bank");
    var _assets=asset_get_ids(asset_sound);
    for(var _i=0;_i<array_length(_assets);_i++){
        if(string_pos("mus",audio_get_name(_assets[_i]))==1)array_push(_a.music,_assets[_i]);
    }
    return _a;
}

function DoG_Sample(_a,_key){
    var _clip=variable_struct_get(_a.sounds,_key);
    if(!is_undefined(_clip))return _clip[0];
    var _row=variable_struct_get(_a.table,_key);
    var _buf=buffer_create(_row[1],buffer_fixed,1);
    buffer_load_partial(_buf,_a.file,_row[0],_row[1],0);
    var _sample=audio_create_buffer_sound(_buf,buffer_s16,_row[2],0,_row[1],_row[3]==2?audio_stereo:audio_mono);
    if(_sample==-1){
        buffer_delete(_buf);
        show_debug_message("DOG_AUDIO_FAIL "+_key);
        return -1;
    }
    variable_struct_set(_a.sounds,_key,[_sample,_buf]);
    return _sample;
}

function DoG_Play(_a,_key,_gain,_music){
    if(_a.file=="")return -1;
    var _opt=variable_global_get("__USER_OPTIONS");
    var _level=_gain*_opt.volumeMaster*(_music?_opt.volumeMusic:_opt.volumeSFX);
    if(!_music && _level<=0)return -1;
    var _sample=DoG_Sample(_a,_key);
    if(_sample==-1)return -1;
    var _id=audio_play_sound(_sample,_music?5:3,_music && _key!="eulogy",_level);
    if(_id==-1){show_debug_message("DOG_AUDIO_FAIL play "+_key);return -1;}
    if(!_music)array_push(_a.live,_id);
    if(variable_global_exists("__DOG_RECORD"))
        show_debug_message("DoG_AUDIO "+string([_key,_level,_music,global.DevourerOfGods.clock,_id,audio_sound_length(_id)]));
    return _id;
}

function DoG_Song(_a,_key){
    if(_a.track==_key)return;
    if(_a.channel!=-1)audio_stop_sound(_a.channel);
    _a.track=_key;
    _a.channel=DoG_Play(_a,_key,0,true);
    _a.mix=0;_a.level=-1;
}

function DoG_Release(_a){
    if(_a.channel!=-1)audio_stop_sound(_a.channel);
    for(var _i=0;_i<array_length(_a.live);_i++)audio_stop_sound(_a.live[_i]);
    var _names=variable_struct_get_names(_a.sounds);
    for(var _i=0;_i<array_length(_names);_i++){
        var _clip=variable_struct_get(_a.sounds,_names[_i]);
        audio_free_buffer_sound(_clip[0]);buffer_delete(_clip[1]);
    }
    _a.sounds={};_a.live=[];_a.channel=-1;_a.track="";_a.state="";_a.ending=0;_a.mix=0;_a.paused=false;
}

// The native music controller resumes its fade after we release the gain ceiling.
function DoG_Mix(_s,_dt) {
    var _a=_s.audio;
    _a.mix-=_dt;
    if(_a.mix>0)return;
    _a.mix=3;
    var _opt=variable_global_get("__USER_OPTIONS"),_gain=_opt.volumeMaster*_opt.volumeMusic;
    for(var _i=0;_i<array_length(_a.music);_i++){
        var _asset=_a.music[_i];
        if(audio_is_playing(_asset) && audio_sound_get_gain(_asset)>.005) audio_sound_gain(_asset,0,65);
    }
    if(_a.channel!=-1){
        _gain*=_a.track=="phase1"?.47:(_a.track=="phase2"?.65:.84);
        if(_s.mode=="bank")_gain*=lerp(1,_s.change?.29:.71,DoG_Smooth(_s.age/44));
        if(_s.mode=="sink"){
            var _left=_s.endAt+_s.length+25-_s.distance;
            _gain*=_s.change?.13+.16*DoG_Smooth((_left-350)/1050):.71;
        }
        if(_s.mode=="shift" && _a.track=="phase1")
            _gain*=.13*(1-DoG_Smooth((_s.age-161)/127));
        if(_s.mode=="death")_gain*=(1-.58*DoG_Smooth(_s.age/24))*(1-DoG_Smooth((_s.age-_s.finalPlate)/48));
        if(_a.ending>0)_gain*=min(1,_a.ending/145);
        if(_a.level!=_gain){
            audio_sound_gain(_a.channel,_gain,70);
            _a.level=_gain;
            if(variable_global_exists("__DOG_RECORD"))
                show_debug_message("DoG_LEVEL "+string([_a.channel,_gain,70]));
        }
    }
    for(var _i=array_length(_a.live)-1;_i>=0;_i--){
        if(!audio_is_playing(_a.live[_i]))array_delete(_a.live,_i,1);
    }
}

function DoG_PauseMusic(_a,_pause){
    if(_a.file=="" || _a.paused==_pause)return;
    _a.paused=_pause;
    if(_a.channel!=-1){
        if(_pause)audio_pause_sound(_a.channel);else audio_resume_sound(_a.channel);
    }
    for(var _i=0;_i<array_length(_a.live);_i++){
        if(_pause)audio_pause_sound(_a.live[_i]);else audio_resume_sound(_a.live[_i]);
    }
}

function DoG_Audio(_s,_dt) {
    var _a=_s.audio;
    if (_a.file=="")return;
    if(!_s.active){
        if(_a.ending>0){
            _a.ending-=_dt;
            if(_a.ending<=0)DoG_Release(_a);else DoG_Mix(_s,_dt);
        }
        return;
    }
    var _mode=_s.mode,_age=_s.age;
    if(_a.state!=_mode || (_mode=="beams" && _a.wave!=_s.wave)){
        _a.state=_mode;_a.age=-1;_a.part=0;_a.mix=0;
        if(_mode=="unseal")DoG_Play(_a,"summon",.53,false);
        if(_mode=="bank")DoG_Play(_a,"tear",.57,false);
        if(_mode=="shift"){
            DoG_Play(_a,"seal",.72,false);
            // Carry Infernum's laugh across the break in the two themes.
            DoG_Play(_a,"laugh",.34,false);
        }
        if(_mode=="gate" && _s.phase==2)DoG_Song(_a,"phase2");
        if(_mode=="vanish")DoG_Play(_a,"tear",.36,false);
        if(_mode=="rush"){
            if(is_undefined(_s.realm))DoG_Play(_a,"rush",_s.entry?.55:.68,false);
            else DoG_Play(_a,"split4",.47,false);
        }
        if(_mode=="slip")DoG_Play(_a,"ice2",is_undefined(_s.realm)?.40:.17,false);
        if(_mode=="beams"){
            _a.wave=_s.wave;
            DoG_Play(_a,"warn",.55,false);
        }
        if(_mode=="death"){
            _a.nextSplit=0;_a.broken=0;
            DoG_Play(_a,"ice3",.39,false);
        }
    }
    // This long sample peaks 1.83 s in. Time it to the last plates entering
    // the vortex. The short cracks are the actual snap of a combat portal.
    if(_mode=="unseal"){
        var _c=_s.intro;
        if(_a.age<_c.cast && _age>=_c.cast)DoG_Play(_a,"lift",.42,false);
        if(_a.age<_c.hit && _age>=_c.hit)DoG_Play(_a,"signal",.60,false);
        if(_a.age<_c.pass+75 && _age>=_c.pass+75)DoG_Play(_a,"rush",.35,false);
        if(_a.age<_c.returnAt && _age>=_c.returnAt)DoG_Song(_a,"phase1");
        if(_a.age<_c.shout && _age>=_c.shout)DoG_Play(_a,"bite",.29,false);
        if(_a.age<_c.spineEnd && _age>=_c.spineEnd)DoG_Play(_a,"split1",.18,false);
        // In the supplied clips the pressure, rip and splinter peaks are
        // 112, 11 and 2 ticks into the sounds. Align them to full opening.
        if(_a.age<_c.full-112 && _age>=_c.full-112)DoG_Play(_a,"crack",.34,false);
        if(_a.age<_c.full-2 && _age>=_c.full-2)DoG_Play(_a,"split4",.37,false);
        if(_a.age<_c.fracture && _age>=_c.fracture)DoG_Play(_a,"seal",.41,false);
    }
    if(_mode=="sink" && _s.change && _a.part==0 && _s.endAt+_s.length+25-_s.distance<=_s.pullSpeed*126){
        _a.part=1;DoG_Play(_a,"crack",.64,false);
    }
    if(_mode=="shift"){
        if(_a.age<270 && _age>=270)DoG_Play(_a,"accent",.86,false);
        if(_a.age<296 && _age>=296)DoG_Song(_a,"phase2");
    }
    // Impact in Rift_Crack peaks at 68 ticks. The cut is still in the
    // preceding state when it starts, so it can hit the release frame.
    if(_mode=="vanish" && _a.age<51 && _age>=51)DoG_Play(_a,"shatter",.50,false);
    // Keep the first two beats on the same clock across the pass and
    // intake. A lone locator is silent. The rip peaks 12-13 ticks in.
    if(!is_undefined(_s.realm) && (_mode=="gate" || !is_undefined(_s.realm.next))){
        var _charge=DoG_ChargeTime(_s);
        var _prev=_charge-_dt*(_s.realm.released<0?93/_s.lock:1);
        if(_prev<35 && _charge>=35)DoG_Play(_a,"ice1",.31,false);
        if(_prev<70 && _charge>=70)DoG_Play(_a,"ice2",.44,false);
        if(_mode=="gate" && _a.age<_s.lock-12 && _age>=_s.lock-12)
            DoG_Play(_a,"tear",.43,false);
        if(_mode=="gate" && _s.locked && _a.age<_s.freezeAt)DoG_Play(_a,"ice3",.28,false);
        // The attack sample takes twelve ticks to crest. Let its first
        // breath lead the aperture so the main weight follows the jaw.
        if(_mode=="gate" && _a.age<_s.lock-7 && _age>=_s.lock-7)
            DoG_Play(_a,"rush",.72,false);
    }else if(_mode=="gate" && _s.gateKind=="counter"){
        // The long crack still peaks at release. The short crack belongs
        // to the first displacement and crosses this threshold only once.
        if(_a.age<0)DoG_Play(_a,"ice1",.27,false);
        if(_a.age<10 && _age>=10)DoG_Play(_a,"ice3",.73,false);
        if(_a.age<_s.lock-12 && _age>=_s.lock-12)DoG_Play(_a,"tear",.31,false);
    }else if(_mode=="gate" || _mode=="unseal"){
        for(var _i=0;_i<3;_i++){
            var _beat=_s.cracks[_i];
            if(_a.age<_beat && _age>=_beat){
                DoG_Play(_a,"ice"+string(_i+1),.33+.055*_i,false);
            }
        }
        var _openAt=_mode=="unseal"?_s.intro.full-11:_s.lock-12;
        if(_a.age<_openAt && _age>=_openAt)DoG_Play(_a,"tear",_mode=="unseal"?.34:(_s.rebirth?.50:.39),false);
    }
    // The final two ticks of the last active beam lead into a 12 tick
    // recovery and 62 tick transfer. Preserve the crack's overlap.
    if(_mode=="surge" && _a.age<_s.volleyEnd-14 && _age>=_s.volleyEnd-14)
        DoG_Play(_a,"shatter",.45,false);
    if(array_length(_s.volley)>0){
        var _now=DoG_VolleyTime(_s),_before=_now-_dt;
        if(!is_undefined(_s.realm) && _before<0 && _now>=0)DoG_Play(_a,"warn",.43,false);
        for(var _i=0;_i<array_length(_s.volley);_i++){
            var _g=_s.volley[_i],_when=_g.warn+_g.delay;
            if(_i>0 && _before<_g.delay && _now>=_g.delay)DoG_Play(_a,"warn",.29,false);
            if(_g.wheel){
                if(_now<_when || _now>=_when+_g.live)continue;
                var _index=floor((_now-_when)/_g.period);
                if(_before<_when+_index*_g.period){
                    if(_index==0)DoG_Play(_a,"thin",.20,false);
                    var _last=_index==_g.shots-1;
                    DoG_Play(_a,_last?"cross":"pulse",_last?.46:.41,false);
                }
            }else if(_before<_when && _now>=_when){
                if(_g.cue=="heavy")DoG_Play(_a,"pulse",.29,false);
                DoG_Play(_a,_g.cue,array_length(_s.volley)>1?.44:.61,false);
            }
        }
    }
    if(_mode=="death"){
        if(_s.broken!=_a.broken && (_age>=_a.nextSplit || _age>=_s.finalPlate)){
            DoG_Play(_a,"split"+string(1+_a.part mod 4),.45,false);
            _a.part++;_a.nextSplit=_age+10;
        }
        _a.broken=_s.broken;
        if(_a.age<_s.detonate && _age>=_s.detonate){
            DoG_Play(_a,"die",.54,false);
            DoG_Play(_a,"impact",.51,false);
        }
    }
    _a.age=_age;
    DoG_Mix(_s,_dt);
}
