// The supplied HUD is an ornamental skin. A live texture, missing HP,
// damage trail and flowing glyphs are drawn independently inside it.
function DoG_FormLabel(_s){
    return _s.title+(_s.phase==1?"  I":"  II");
}

function DoG_Hud(_s) {
    var _z=GUI_SCALE,_x=round(display_get_gui_width()/2),_y=round(29*_z);
    if(!_s.active){
        var _age=_s.victoryTime-_s.banner;
        var _in=DoG_Smooth((_age-6)/30),_out=DoG_Smooth(_s.banner/42);
        var _alpha=_in*_out;
        if(_alpha<=0)return;
        var _cy=(67+7*(1-_in)-4*(1-_out))*_z;
        var _fontSize=1.17*_z;
        var _half=DoG_Run(_s,_s.won).width*_s.textScale(_fontSize)*.5;
        for(var _side=-1;_side<=1;_side+=2){
            var _dx=_half+(9+10*_in)*_z;
            var _sz=(.27+.08*dsin(_age*4))*_z;
            draw_sprite_ext(_s.art.flare,0,_x+_side*_dx,_cy,_sz,_sz,_side*_age,
                _side>0?_s.magenta:_s.aqua,.89*_alpha);
        }
        DoG_Gradient(_s,_s.won,_x,_cy,_fontSize,_alpha,false,_age,.42,0);
        return;
    }
    if(_s.mode=="shift" || (_s.rebirth && _s.mode=="gate"))return;
    var _u=(_s.entry || _s.rebirth) && _s.mode=="rush"?DoG_Smooth(_s.age/12):1;
    if(_s.mode=="fold")_u=1-DoG_Smooth((_s.age-5)/33);
    else if(_s.mode=="unfold")_u=DoG_Smooth((_s.age-76)/26);
    else if(!is_undefined(_s.realm))return;
    if(_s.change && _s.mode=="sink")_u=DoG_Smooth((_s.endAt+_s.length-_s.distance)/330);
    if(_s.mode=="death")_u=1-DoG_Smooth((_s.age-12)/31);
    if(_u<=0)return;
    var _k=.298*_z;
    var _left=round(_x-540*_k),_up=round(_y-77*_k);
    var _l=_left+151*_k,_r=_left+994*_k,_w=_r-_l;
    var _frac=_s.hp/_s.maxhp,_edge=_l+_frac*_w;
    var _t=_s.hue;
    var _form=_s.phase==2?1:0;
    var _colorA=merge_color(merge_color(_s.aqua,_s.magenta,_form),_s.cyan,_s.star);
    var _colorB=merge_color(merge_color(_s.lilac,_s.pink,_form),_s.ice,_s.star);
    draw_set_color(_s.abyss);draw_set_alpha(_u);
    draw_rectangle(_l-1,_up+56*_k,_r,_up+101*_k,false);
    if(_s.hpBar>_s.hp+1){
        draw_set_color(_s.lilac);draw_set_alpha(_u*.8);
        draw_rectangle(_edge,_up+57*_k,_l+_w*_s.hpBar/_s.maxhp,_up+101*_k,false);
    }
    // The travelling streaks are cut off exactly at the current HP.
    for(var _i=0;_i<24;_i++){
        var _x0=_l+_w*_i/24;
        if(_x0>=_edge)break;
        var _width=min(_edge-_x0,_w/24);
        var _glow=.5+.5*dsin(_t*3-_i*18);
        var _tint=merge_color(_colorA,_colorB,_glow);
        _tint=merge_color(_tint,_s.ice,.14+_s.hitGlow*.08);
        var _src=floor(4*_i+19+16*dsin(_t*2));
        draw_sprite_part_ext(_s.art.liquid,0,_src,0,4,34,_x0,_up+56*_k,(_width+.52)/4,45*_k/34,_tint,_u);
    }
    if(_frac>.001){
        draw_sprite_ext(_s.art.flare,0,_edge,_y,.23*_z,.9*_z,0,_s.ice,_u);
        if(_frac<=.25){
            for(var _j=0;_j<5;_j++){
                var _a=_l+(_edge-_l)*(_j+.35)/5;
                DoG_Line(_a,_y-5*_z,_a+3*_z,_y,_z,_s.ice,.55*_u);
                DoG_Line(_a+3*_z,_y,_a+_z,_y+5*_z,_z,_s.pink,.73*_u);
            }
        }
    }
    var _filter=gpu_get_texfilter();gpu_set_texfilter(true);
    draw_sprite_ext(_s.art.trim,0,_left,_up,_k,_k,0,c_white,_u);
    gpu_set_texfilter(_filter);
    var _headX=_left+94*_k;
    var _core=merge_color(_s.aqua,merge_color(_s.magenta,_s.ice,_s.star),.5+.5*dsin(_t*3));
    if(_s.headGlow>0){
        var _flash=_s.headGlow*.1;
        draw_sprite_ext(_s.art.flare,0,_headX,_y,(.58+.34*_flash)*_z,.79*_z,0,_s.gold,_u*_flash);
        _core=merge_color(_core,_s.gold,_flash);
    }
    draw_sprite_ext(_s.art.spark,0,_headX,_y,.44*_z,.39*_z,0,_core,_u);
    draw_sprite_ext(_s.art.flare,0,_left+1031*_k,_y,.28*_z,.28*_z,_t,_core,_u);
    for(var _i=0;_i<5;_i++){
        var _f=frac(_i*.2+_t/250);
        draw_sprite_ext(_s.art.flare,0,_l+_w*_f,_y+_z*(_i mod 2?7:-7),.19*_z,.19*_z,0,_core,dsin(180*_f)*_u);
    }
    if(_u>.32){
        var _value=string(ceil(_s.hp))+" / "+string(_s.maxhp);
        GUI.DrawText(_x,_y,_value,5,c_white,_u,1.06*_z);
        DoG_Gradient(_s,DoG_FormLabel(_s),_x,7.5*_z,1.03*_z,_u,false,100,0,0);
    }
}

// Same world-to-tile projection as the verified SiRan QoL map. An inset
// keeps the full head icon inside the map frame without changing its location.
function DoG_Map(_s){
    var _p=MY_PLAYER,_z=GUI_SCALE,_gw=display_get_gui_width(),_gh=display_get_gui_height();
    var _map=MINIMAP,_full=_map.fullscreen;
    var _region=WORLD.regions[_p.netRegion];
    var _cx=_region.width<=92?_region.width/2:clamp(_p.x/TILE_SIZE,46,_region.width-46);
    var _cy=_region.height<=60?_region.height/2:clamp(_p.y/TILE_SIZE,30,_region.height-30);
    var _mx=_full?_map.x:_gw-(58+_cx)*_z,_my=_full?_map.y:(41-_cy)*_z;
    var _scale=(_full?_map.scale:_z)/TILE_SIZE;
    var _l=_full?6*_z:_gw-104*_z,_rBound=_full?_gw-6*_z:_gw-12*_z;
    var _top=(_full?35:11)*_z,_bottom=_full?_gh-6*_z:71*_z;
    if(!_full && !is_undefined(_s.realm) && _s.realm.away){
        draw_set_color(_s.navy);draw_set_alpha(1);
        draw_rectangle(_l,_top,_rBound,_bottom,false);
        var _cx0=(_l+_rBound)/2,_cy0=(_top+_bottom)/2;
        _mx=_cx0-_p.x*_scale;_my=_cy0-_p.y*_scale;
        draw_sprite_ext(_s.art.voidSpiral,0,_cx0,_cy0,.22*_z,.144*_z,0,_s.violet,.47);
        // Report the real entrance as soon as its seed is visible,
        // even when the old body is still crossing the miniature.
        var _cue=_s.realm.next;
        if(_s.mode=="gate" || !is_undefined(_cue)){
            var _px=is_undefined(_cue)?_s.gx:_cue.px,_py=is_undefined(_cue)?_s.gy:_cue.py;
            var _xx=_mx+_px*_scale,_yy=_my+_py*_scale;
            var _k=(.22+.23*DoG_CoreRadius(DoG_ChargeTime(_s)))*_z;
            if(_xx>_l+5*_z && _xx<_rBound-5*_z && _yy>_top+5*_z && _yy<_bottom-5*_z){
                draw_sprite_ext(_s.art.spark,0,_xx,_yy,_k*.45,_k*.45,0,_s.magenta,.92);
                draw_sprite_ext(_s.art.flare,0,_xx,_yy,_k,_k,0,c_white,1);
            }
        }
        draw_sprite_ext(_s.art.flare,0,_cx0,_cy0,.49,.49,0,_s.ice,1);
    }
    if(_s.mode=="shift" || _s.mode=="gate" || _s.mode=="unseal" ||
       _s.mode=="fold" || _s.mode=="unfold" || _s.mode=="surge")return;
    var _two=_s.phase==2,_n=array_length(_s.chain);
    var _plateTint=merge_color(make_color_rgb(222,213,255),_s.aqua,.52*_s.star);
    var _filter=gpu_get_texfilter();
    gpu_set_texfilter(true);
    // Calamity uses no first-form body marker. Second-form segments are
    // individual directional plate sprites, drawn back to front.
    for(var _pass=0;_pass<2;_pass++)for(var _i=_n-1;_i>=0;_i--){
        var _b=_s.chain[_i];
        if(!_b.shown || _b.fade<.10)continue;
        var _end=_i==0 || _b.last;
        if(!_two && !_end)continue;
        var _opacity=_b.fade;
        if(_s.mode=="vanish")_opacity*=1-DoG_Smooth((_s.age-.39*_i)/31);
        if(_s.mode=="death")_opacity*=1-DoG_Smooth((_s.age-_b.breakAt+6)/6);
        if(_opacity<=0)continue;
        var _x=round(_mx+_b.px*_scale),_y=round(_my+_b.py*_scale);
        var _sprite=_i==0?(_two?_s.art.crest:_s.art.crest1):
            (_b.last?(_two?_s.art.miniTail2:_s.art.miniTail):_s.art.miniPlate);
        var _taper=clamp((_n-1-_i)/10,0,1);
        var _size=_i==0?10.6:8.4;
        var _h=_end?_size*_z*(_full?1.36:1):clamp(_scale*_s.spacing*1.5,4.35*_z,10*_z)*(.82+.18*_taper);
        var _k=_h/sprite_get_height(_sprite);
        var _r=_two?_b.dir-90:0;
        var _hw=(_k*sprite_get_width(_sprite))*.5,_hh=_h*.5;
        var _ew=(abs(dcos(_r))*_hw+abs(dsin(_r))*_hh)*1.18;
        var _eh=(abs(dsin(_r))*_hw+abs(dcos(_r))*_hh)*1.18;
        if(_x<_l+_ew || _x>_rBound-_ew || _y<_top+_eh || _y>_bottom-_eh)continue;
        // Outline the assembled creature first, not each plate separately.
        if(_pass==0)draw_sprite_ext(_sprite,0,_x,_y,_k*1.18,_k*1.18,_r,_s.abyss,.97*_opacity);
        else draw_sprite_ext(_sprite,0,_x,_y,_k,_k,_r,_end?c_white:_plateTint,_opacity);
    }
    gpu_set_texfilter(_filter);
}
