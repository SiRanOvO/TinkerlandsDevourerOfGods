// 0..3 phase events, 4..16 head hit, 17..18 pursuit, 19..23 player defeat.
function DoG_Quote(_s,_id){
    if(_id>=4 && _id<19 && (_s.talkWait>0 || _s.line>=0))return;
    if(_id!=24 && _s.said[_id])return;
    _s.said[_id]=true;
    _s.line=_id;_s.lineAge=0;
    _s.lineEnd=(_id==0?213:(_id==3?171:(_id==24?131:129)));
    _s.talkWait=177;
    if(variable_global_exists("__DOG_RECORD"))show_debug_message("DoG_QUOTE "+string([_id,_s.clock]));
}

function DoG_DefeatLine(_s){
    if(_s.headCount==0)return _s.star>0?23:19;
    if(_s.star>0 || _s.headCount>=10)return 22;
    if(_s.phase==2)return 21;
    return _s.hp<_s.maxhp*.75?20:19;
}

function DoG_HeadLine(_s){
    var _n=_s.headCount;
    _s.headCount++;
    if(_n==0 && _s.phase==2){DoG_Quote(_s,_s.star>0?18:17);return;}
    if(_n>=9){DoG_Quote(_s,13+((_n-9) mod 4));return;}
    var _base=_n<4?4:8,_count=_n<4?4:5;
    DoG_Quote(_s,_base+((_s.seed+_n) mod _count));
}

function DoG_WordsTick(_s,_dt){
    _s.talkWait=max(0,_s.talkWait-_dt);
    if(_s.line>=0){
        _s.lineAge+=_dt;
        if(_s.lineAge>_s.lineEnd)_s.line=-1;
    }
    if(!_s.active || _s.mode=="death")return;
    // The first sentence and title have their own fixed positions in the overture.
    if(_s.stage=="first" && _s.hp<=_s.enrageAt && !_s.said[1])DoG_Quote(_s,1);
    if(_s.mode=="shift" && _s.age>=270 && !_s.said[2])DoG_Quote(_s,2);
    if(_s.stage=="crisis" && _s.mode=="sink" && _s.distance>_s.endAt+_s.length-225 && !_s.said[3]){
        DoG_Quote(_s,3);
        DoG_Play(_s.audio,"shatter",.50,false);
    }
    if((_s.mode=="hunt" || _s.mode=="drift") && point_distance(_s.hx,_s.hy,MY_PLAYER.x,MY_PLAYER.y)>370){
        _s.away+=_dt;
        if(_s.away>70)DoG_Quote(_s,17);
    }else _s.away=0;
}

// Widths are measured by the game's active font. Cache for this language only.
function DoG_Run(_s,_text){
    var _found=variable_struct_get(_s.runs,_text);
    if(!is_undefined(_found))return _found;
    var _list=[],_width=0,_font=variable_global_get("__FONTS").normalString;
    for(var _j=1;_j<=string_length(_text);_j++){
        var _letter=string_char_at(_text,_j);
        var _w=5;
        if(_letter!=" "){
            var _run=_s.measure("["+_font+"]"+_letter);
            _run.starting_format(_font,c_white);
            _w=max(2,_run.get_width());
        }
        array_push(_list,{letter:_letter,at:_width+_w*.5});
        _width+=_w+.38;
    }
    var _line={glyphs:_list,width:_width};
    variable_struct_set(_s.runs,_text,_line);
    return _line;
}

function DoG_Gradient(_s,_text,_x,_y,_size,_alpha,_red,_age,_delay,_shake) {
    if(_alpha<=0 || _age<0)return;
    var _run=DoG_Run(_s,_text),_k=_s.textScale(_size);
    var _cap=display_get_gui_width()*.63;
    if(_run.width*_k>_cap){_size*=_cap/(_run.width*_k);_k=_s.textScale(_size);}
    var _n=array_length(_run.glyphs);
    var _header=_delay==0 && _text==DoG_FormLabel(_s);
    for(var _i=0;_i<_n;_i++){
        var _dt=_age-_i*_delay;
        if(_dt<0)break;
        var _g=_run.glyphs[_i];
        if(_g.letter==" ")continue;
        var _f=_g.at/_run.width;
        var _travel=_s.hue*3.65-_f*207;
        var _mix=.5+.5*dsin(_travel);
        var _low=_red?_s.scarlet:_s.aqua;
        var _mid=_red?_s.pink:_s.lilac;
        var _c=_mix<.5?merge_color(_low,_mid,_mix*2):merge_color(_mid,_s.magenta,_mix*2-1);
        var _beam=clamp((dcos(_travel)-.80)*5,0,1);
        _c=merge_color(_c,c_white,.44*_beam);
        var _pop=max(0,1-_dt/8);
        var _cx=_x+(_g.at-_run.width*.5)*_k;
        var _wave=dsin(_s.hue*5.4-_f*292);
        var _swing=_text==_s.won?.28:(_header?.62:1.83);
        if(_shake>0)_swing=.26;
        var _cy=_y+(_wave*_swing-_pop*4)*_size;
        // Short, independent two-axis tremors. Sampling unpaused time
        // keeps a paused frame still without touching the combat RNG.
        if(_shake>0){
            var _tick=floor(_age*.61);
            var _angle=_tick*143+_i*103+43*dsin(_tick*113+_i*71);
            var _jitter=_shake*_size*(.54+.22*dsin(91*_tick+_i*149));
            _cx+=_jitter*.65*dcos(_angle);
            _cy+=_jitter*dsin(_angle);
        }
        var _z=_size*(1+_pop*.18+.065*_beam);
        var _gx=round(_cx),_gy=round(_cy);
        GUI.DrawText(_gx,_gy,_g.letter,5,_c,_alpha,_z);
    }
}

function DoG_Taunt(_s) {
    if(_s.line<0)return;
    var _id=_s.line,_t=_s.lineAge,_z=GUI_SCALE,_x=display_get_gui_width()*.5;
    var _y=display_get_gui_height()*(_id>=19 && _id<24?.69:.244);
    var _a=min(1,min(_t/9,(_s.lineEnd-_t)/19));
    var _text=_id==24?(_s.epithet+"|"+_s.introName):_s.lines[_id][_s.cn?1:0];
    var _cut=string_pos("|",_text);
    var _delay=_id==24?1:(_s.lines[_id][2]==0?0:(_s.cn?2.05:.93));
    var _shake=_id==24?0:(_id==3?1.4:_s.lines[_id][3]);
    if(_cut>0){
        var _first=string_copy(_text,1,_cut-1),_last=string_delete(_text,1,_cut);
        var _pause=_id==3?36:(_id==0?47:24);
        DoG_Gradient(_s,_first,_x,_y-12*_z,1.09*_z,_a,false,_t,_delay,_shake);
        DoG_Gradient(_s,_last,_x,_y+10*_z,(_id==3?1.74:1.43)*_z,_a,_id==3,_t-_pause,_delay,_shake);
    }else{
        if(_id==2 && _s.mode=="shift"){
            DoG_Gradient(_s,_text,_x,display_get_gui_height()*.33,
                (1.64+.43*(1-DoG_Smooth(_t/16)))*_z,_a,false,_t,0,.90);
        }else DoG_Gradient(_s,_text,_x,_y,1.33*_z,_a,_id>=13 && _id<=16,_t,_delay,_shake);
    }
}
