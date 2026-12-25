// The void is a full-screen shot. It has its own depth and parallax, and
// never exposes an enemy to the world, weapons, damage or minimap.
function DoG_DeepSky(_s,_t,_alpha){
    var _c=_s.intro,_art=_s.art,_w=display_get_gui_width(),_h=display_get_gui_height();
    var _z=_w/640;
    var _ramp=DoG_Smooth((_t-_c.lift-9)/(_c.pass-_c.lift+5));
    var _time=_t-_c.pass;
    var _drift=_time*.17+27*dsin(_time*.77);
    var _down=DoG_Smooth((_t-_c.returnAt)/(_c.landed-_c.returnAt));
    var _lift=(1-_ramp-_down)*_h*.48;
    draw_set_alpha(_alpha);draw_set_color(_s.abyss);
    draw_rectangle(0,0,_w,_h,false);
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    var _veil=.69-.19*DoG_Smooth((_time-69)/66);
    var _backlight=dsin(180*clamp((_time-16)/111,0,1));
    var _x=_w*.5+_drift*_z,_y=_h*.51+_lift;
    draw_sprite_ext(_art.glow,0,_x,_y,5*_z,2.7*_z,14,_s.ocean,.36*_veil*_alpha);
    draw_sprite_ext(_art.gas2,0,_x-84*_z,_y+31*_z,1.78*_z,1.49*_z,27,_s.violet,.47*_veil*_alpha);
    draw_sprite_ext(_art.gas2,0,_x+94*_z,_y-43*_z,1.18*_z,1.18*_z,41,_s.ocean,.68*_veil*_alpha);
    draw_sprite_ext(_art.gas1,0,_x-171*_z,_y+100*_z,2.66*_z,.91*_z,22,_s.magenta,.22*_veil*_alpha);
    draw_sprite_ext(_art.gas1,0,_x+208*_z,_y-147*_z,1.54*_z,.95*_z,32,_s.aqua,.23*_veil*_alpha);
    draw_sprite_ext(_art.gas2,0,_x-180*_z,_y-108*_z,1.14*_z,.68*_z,-23,_s.violet,.23*_veil*_alpha);
    draw_sprite_ext(_art.gas1,0,_w*.35,_h*.53+_lift,2.47*_z,1.71*_z,-11,_s.ocean,.35*_alpha*_backlight);
    draw_sprite_ext(_art.gas2,0,_w*.43,_h*.41+_lift,1.69*_z,.58*_z,-4,_s.lilac,.21*_alpha);
    draw_sprite_ext(_art.gas1,0,_w*.70,_h*.34+_lift,1.53*_z,.58*_z,22,_s.aqua,.18*_alpha);
    for(var _i=0;_i<228;_i++){
        var _layer=1+_i mod 4;
        var _u=frac(3+_i*.618034+dsin(_i*47)*.133+_drift*.16*_layer/640);
        var _v=frac(3+_i*.414214+.19*dsin(137.51*_i)+_layer*(_lift*.50-_time*.025*_z)/_h);
        var _xx=round(_w*_u),_yy=round(_h*_v);
        var _tone=_i mod 4==0?_s.lilac:(_i mod 9==0?_s.aqua:_s.ice);
        var _a=.56*_alpha*(.60+.26*dsin(_i*114+_t*(1.35+.34*_layer)));
        var _k=(.055+.05*_layer)*_z;
        if(_i mod 17==0){
            draw_sprite_ext(_art.spark,0,_xx,_yy,_k,_k,0,_tone,_a*.72);
            draw_sprite_ext(_art.flare,0,_xx,_yy,_k*1.41,_k*1.41,0,_s.ice,_a);
        }else{
            var _haze=(_i mod 5==1?1:.5)*_z;
            draw_set_alpha(_a);draw_set_color(_tone);
            draw_rectangle(_xx,_yy,_xx+_haze,_yy+_haze,false);
        }
        var _trail=1-_ramp-2.6*_down*(1-_down);
        if(_trail!=0 && _i mod 2==0)DoG_Line(_xx,_yy,_xx,_yy+_layer*15*_z*_trail,_z*.72,_tone,_a);
    }
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
}

// Draw this exactly once, between the far and near parts of the spine.
function DoG_LunarOrb(_s,_x,_y,_k,_u,_a){
    _a=DoG_Smooth((_a-.36)/.64);
    if(_a<=0)return;
    var _art=_s.art;
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    var _shade=1-.50*dsin(180*clamp((_u-.39)/.44,0,1));
    draw_sprite_ext(_art.glow,0,_x,_y,3.18*_k,3.18*_k,0,_s.ocean,.22*_a*_shade);
    draw_sprite_ext(_art.glow,0,_x,_y,2.04*_k,2.04*_k,0,_s.lilac,.18*_a*_shade);
    var _hotX=_x+72*_k,_hotY=_y-71*_k;
    draw_sprite_ext(_art.glow,0,_hotX,_hotY,1.34*_k,1.04*_k,-44,_s.aqua,.19*_a*_shade);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    var _dust=merge_color(make_color_rgb(74,79,122),make_color_rgb(136,145,171),_shade);
    draw_sprite_ext(_art.lunar,0,_x,_y,_k,_k,0,_dust,_a);
}

function DoG_SkyPass(_s,_t,_alpha){
    var _c=_s.intro,_art=_s.art,_path=_s.skyTrack;
    // The moon stays almost stationary. The rear of the animal slips
    // behind it and the jaws cut across the illuminated face on the return.
    var _first=_c.pass-10;
    // Keep the trajectory. Let the head spend longer crossing the moon,
    // then carry the same continuous motion through the passing plates.
    var _elapsed=clamp((_t-_first)/(_c.returnAt-_first),0,1);
    var _u=_elapsed+.042*dsin(_elapsed*360)*sqr(dsin(_elapsed*180));
    var _w=display_get_gui_width(),_h=display_get_gui_height(),_z=_w/640;
    var _pos=_u*(array_length(_path)-1);
    var _j=min(floor(_pos),array_length(_path)-2);
    var _f=_pos-_j,_pose0=_path[_j],_pose1=_path[_j+1];
    var _ink=make_color_rgb(64,72,112),_rim=make_color_rgb(207,219,255);
    var _cold=make_color_rgb(134,217,255);
    var _a=DoG_Smooth((_alpha-.70)/.30);
    var _lift=1-DoG_Smooth((_t-_c.lift-9)/(_c.pass-_c.lift+5))-DoG_Smooth((_t-_c.returnAt)/(_c.landed-_c.returnAt));
    var _mx=round(_w*.5+_z*(12-22*_u)),_my=round(_h*(.474+.29*_lift));
    var _mk=(.727+.042*_u)*_z;
    var _moon=false;
    var _n=array_length(_s.chain);
    for(var _i=_n-1;_i>=0;_i--){
        var _tail=_i==_n-1;
        var _v=_pose0[_i],_b=_pose1[_i];
        var _x=round(_w*.5+lerp(_v[0],_b[0],_f)*_z);
        var _y=round(_h*.5+lerp(_v[1],_b[1],_f)*_z);
        var _size=lerp(_v[2],_b[2],_f);
        var _r=lerp(_v[3],_b[3],_f);
        if(!_moon && _size>=@MOON_PLANE@){
            DoG_LunarOrb(_s,_mx,_my,_mk,_u,_alpha);
            _moon=true;
        }
        var _near=DoG_Smooth((_size-.19)/.61);
        var _k=_size*_z*(1.30-.25*DoG_Smooth((_size-.21)/1.15));
        var _width=_k*(1-.27*DoG_Smooth((_i-(_n-8))/7));
        // Adjacent masks overlap at every visible joint. An overlaid spine
        // would put an opaque band across the preceding plate.
        if(_x< -150*_k || _x>_w+150*_k || _y< -150*_k || _y>_h+150*_k)continue;
        // Steel emerges from the distance first. A single traveling band
        // picks out the inlays as the crown and then the ribs clear the limb.
        var _lit=1-DoG_Smooth(point_distance(_x,_y,_mx,_my)/(301*_mk));
        var _reflection=sqr(max(0,dcos((_x-_mx)*.255/_z+(_y-_my)*.120/_z-(_u-.5)*168)));
        var _light=clamp(.11+.44*_near+.30*_reflection+.14*_lit,0,1);
        if(!_moon)_light*=.44;
        var _tint=merge_color(_ink,_rim,_light);
        var _sheen=.14+.48*_light+.15*_near*_reflection;
        if(_i==0){
            var _glint=dsin(180*clamp((_u-.382)/.233,0,1));
            _c.crown=merge_color(_tint,c_white,.21+.48*_glint);
            _c.halo=.55+.44*_glint;
            _c.jaw=7+23*DoG_Smooth((_u-.324)/.155)-18*DoG_Smooth((_u-.522)/.09);
            DoG_Bloom(_art,_x,_y,1.56*_k,_s.violet,(.26+.27*_glint)*_a);
            DoG_Head(_s,_x,_y,_r,_k*1.09,_a);
            if(_glint>0){
                // The violet crown inlay is centered at (65,152) on the
                // supplied 134 x 196 head, relative to its (67,98) pivot.
                var _kx=_x+(54*dsin(_r)-2*dcos(_r))*_k*1.09;
                var _ky=_y+(54*dcos(_r)+2*dsin(_r))*_k*1.09;
                DoG_Bloom(_art,_kx,_ky,.32*_k,_s.pink,.39*_glint*_a);
                var _flash=sqr(sqr(_glint));
                draw_sprite_ext(_art.flare,0,_kx,_ky,.44*_k,.81*_k,_r+45,_s.ice,.82*_flash*_a);
            }
        }else if(_tail){
            draw_sprite_ext(_art.tail2,0,_x,_y,_k*.97,_k,_r,_tint,_a);
            draw_sprite_ext(_art.tail2C,0,_x,_y,_k*.97,_k,_r,_cold,_sheen*_a);
            draw_sprite_ext(_art.tail2P,0,_x,_y,_k*.97,_k,_r,_s.lilac,_sheen*_a);
        }else{
            // Light grazes the silhouette on the lunar side, never every
            // jewel. The dark face still cuts out the stars behind it.
            draw_sprite_ext(_art.plate2,0,_x,_y,_width,1.11*_k,_r,_tint,_a);
            if(_lit>.04 && _moon){
                var _shine=dcos(point_direction(_x,_y,_mx,_my)-_r);
                var _edge=_shine>0?1:0;
                draw_sprite_ext(_art.ridge,_edge,_x,_y,_width,1.11*_k,_r,_s.ice,.63*_lit*_a*abs(_shine));
            }
            draw_sprite_ext(_art.plate2C,0,_x,_y,_width,1.11*_k,_r,_cold,_sheen*_a);
            draw_sprite_ext(_art.plate2P,0,_x,_y,_width,1.11*_k,_r,_s.lilac,_sheen*.72*_a);
        }
    }
    if(!_moon)DoG_LunarOrb(_s,_mx,_my,_mk,_u,_alpha);
    // Thin moving banks of cloud pass in front of the animal.
    draw_sprite_ext(_art.gas2,0,_w*(.08+.35*_u),_h*.75,1.47*_z,.62*_z,19,_s.navy,.52*_a);
    draw_sprite_ext(_art.gas1,0,_w*(.52+.31*_u),_h*.28,2.47*_z,.82*_z,-23,_s.navy,.60*_a);
    draw_sprite_ext(_art.gas2,0,_w*(.32+.29*_u),_h*.58,1.42*_z,.44*_z,-11,_s.ocean,.11*_a);
    // Star dust in front of the plates moves faster than the distant sky.
    for(var _i=0;_i<22;_i++){
        var _x=round(frac(_i*.618034+.41*_u+_i*.003)*_w);
        var _y=round(frac(_i*.8192+.03*_u)*_h);
        var _scale=(.12+.09*dsin(_t*2.1+_i*119))*_z;
        draw_sprite_ext(_art.flare,0,_x,_y,_scale,_scale,0,_s.ice,.30*_a);
    }
}
