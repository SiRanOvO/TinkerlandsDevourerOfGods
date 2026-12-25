// Volleys run on top of the same pursuit and committed bite as the
// approach. Only the phase-one grid and dedicated wind-ups fly high.
function DoG_Pursuing(_s){
    return (_s.mode=="hunt" || _s.mode=="drift" || _s.mode=="field") && _s.stage!="finish";
}

function DoG_Stalk(_s,_p,_dt,_range,_facing){
    var _first=_s.phase==1,_last=_s.stage=="crisis";
    var _cruise=_first?6.74:(_last?8.46:7.42);
    var _wide=_s.approach==2;
    var _straight=(_first?11.25:(_last?14.4:12.95))+(_wide?.9:0);
    var _aligned=DoG_Smooth((_facing-.51)/.44);
    var _targetSpeed=_cruise+min(4.2,max(0,_range-260)*.021);
    _targetSpeed=lerp(_targetSpeed,_straight,_aligned*DoG_Smooth((345-_range)/159));
    if(_s.runIn && _s.distance>=_s.passEnd){
        _s.runIn=false;_s.bend=-_s.bend;_s.turnRate=0;
    }
    if(_s.runIn){
        // Do not brake under the player or chase them around a miss.
        _targetSpeed=lerp(_cruise+.86,_straight,DoG_Smooth((_s.passEnd-_s.distance)/145));
    }else{
        _targetSpeed-=max(0,-_facing)*1.18;
        var _reach=(_first?35:42)*_s.bodyScale;
        var _lead=clamp((_range-_reach)/_straight*.64,0,15);
        var _want=point_direction(_s.hx,_s.hy,_p.x+_s.vx*_lead,_p.y-6+_s.vy*_lead);
        var _error=angle_difference(_want,_s.dir);
        var _aimed=_range<=(_first?207:237) && abs(_error)<=3.6;
        // A player cutting under the turn can make the head whiff. It
        // still has to exit and bank outside, never orbit at point blank.
        if(_aimed || _range<86){
            if(_aimed)_s.dir=_want;
            _s.runIn=true;_s.turnRate=0;
            var _along=max(0,(_p.x-_s.hx)*dcos(_s.dir)-(_p.y-6-_s.hy)*dsin(_s.dir));
            _s.snapAt=_facing>.48?_s.distance+max(0,_along-_reach):-1;
            _s.approach=(_s.approach+1) mod 3;
            // A quick return, a long exit outside the near arc, then a
            // short cut across it. The charge still passes the aim point.
            var _carry=_s.approach==2?307:(_s.approach==1?194:163);
            _s.passEnd=_s.distance+_along+_carry+(_first?0:21);
        }
    }
    var _attack=_s.runIn?DoG_Smooth((_s.passEnd-_s.distance)/157):_aligned*DoG_Smooth((263-_range)/77);
    _s.burst=lerp(_s.burst,.62*_attack,1-power(.67,_dt));
    if(_attack>.6 && _s.snapAt>_s.distance)_s.jaw=lerp(_s.jaw,30,1-power(.72,_dt));
    _s.speed=lerp(_s.speed,_targetSpeed,1-power(_s.speed>_targetSpeed?.915:.77,_dt));
    if(_s.runIn){
        DoG_Travel(_s,_s.speed*_dt);
        return;
    }
    var _swing=DoG_Smooth((_range-222)/135)*38*dsin(_s.clock*3.5);
    var _x=_p.x+_s.vx*_lead+lengthdir_x(_swing,_want+90);
    var _y=_p.y-6+_s.vy*_lead+lengthdir_y(_swing,_want+90);
    var _radius=(_first?76:83)+(_wide?29:0)+max(0,_s.speed-8)*6;
    DoG_Steer(_s,_x,_y,_s.speed,_radius,_dt);
}

function DoG_StarHunt(_s,_p,_limit){
    if(_s.clock<_s.salvoAt || (_s.phase==1 && _s.hp==_s.maxhp) || _s.nextBolt>=_limit)return;
    DoG_Barrage(_s,_p,_s.phase==1?8:12);
    _s.nextBolt++;
    _s.salvoAt=_s.clock+(_s.phase==1?121:102);
}

function DoG_FirstChase(_s,_p,_dt,_range,_barrage,_facing){
    // Keep the first flank and dive available after the opening pass,
    // even when the larger first bar has not reached 60% yet.
    var _late=_s.hp<=_s.enrageAt || _s.passCount==1;
    var _return=_s.passCount mod 2==1;
    DoG_Stalk(_s,_p,_dt,_range,_facing);
    DoG_StarHunt(_s,_p,_barrage || _return?1:2);
    if(_barrage){
        var _end=_s.afterWall?214:121;
        if(_s.age>=_end && (!_s.runIn || _s.distance>=_s.passEnd-22)){
            if(_late && _return)DoG_DiveStart(_s,true);
            else DoG_Hunt(_s,false);
        }
        return;
    }
    if(_s.age<(_return?161:288) || _s.runIn)return;
    if(_s.hp>=_s.maxhp*.90)DoG_Hunt(_s,true);
    else if(!_return){
        _s.passCount++;
        DoG_Hunt(_s,true);
    }else if(_late)DoG_DiveStart(_s,false);
    else DoG_Ring(_s,_p);
}

// Pin the first orbit to a completed pass. The moving wall and the
// six-gate fan instead keep the serpent hunting inside the projectile field.
function DoG_SecondChase(_s,_p,_dt,_range,_facing){
    var _grid=(_s.special mod 3)==0;
    var _limit=_s.stage=="crisis"?282:(_grid?267:(_s.special mod 3==1?216:193));
    DoG_Stalk(_s,_p,_dt,_range,_facing);
    DoG_StarHunt(_s,_p,2);
    if(_s.age<_limit || (_grid && _s.runIn))return;
    _s.special++;
    if(_grid)DoG_Ring(_s,_p);else DoG_BeginField(_s,_p);
}

// One bite for each pass. A portal charge closes its jaws over the
// committed position even if the player has already dodged.
function DoG_Snap(_s,_p){
    var _rush=_s.mode=="rush";
    var _strike=(_s.mode=="dive" || _s.mode=="flank") && _s.dive=="run";
    if(!_rush && !_strike && !DoG_Pursuing(_s) && _s.mode!="hunt")return;
    var _reach=(_s.phase==2?39:28)*_s.bodyScale;
    var _ahead=(_p.x-_s.hx)*dcos(_s.dir)-(_p.y-6-_s.hy)*dsin(_s.dir);
    var _across=abs((_p.x-_s.hx)*dsin(_s.dir)+(_p.y-6-_s.hy)*dcos(_s.dir));
    var _committed=_rush || _strike || DoG_Pursuing(_s);
    var _snap=_committed?(_s.snapAt>=0 && _s.distance>=_s.snapAt):
        (_ahead> -5 && _ahead<=_reach+8 && _across<32 && _s.jaw> -10);
    if(_s.clock>=_s.nextSnap && _snap){
        _s.snapAt=-1;_s.nextSnap=_s.clock+42;
        _s.biteAge=0;_s.biteDir=_s.dir;_s.biteSpeed=_s.speed;
        _s.biteDistance=_s.distance;
        _s.lastStrike=_s.dir;
        _s.biteX=_s.hx+lengthdir_x(_reach,_s.dir);
        _s.biteY=_s.hy+lengthdir_y(_reach,_s.dir);
        _s.biteStart=max(12,_s.jaw);
        DoG_Play(_s.audio,"chomp",_rush?.41:.34,false);
    }
    if(_s.biteAge<13){
        var _angle=_s.phase==2?-18:-10;
        _s.jaw=lerp(_s.biteStart,_angle,DoG_Smooth(_s.biteAge/(_s.biteSpeed>12?2.35:4)))+
            (5-_angle)*DoG_Smooth((_s.biteAge-6)/7);
    }
}

function DoG_BiteSpray(_s){
    var _t=clamp((_s.biteAge-1)/15,0,1);
    if(_t<=0)return;
    var _f=1-sqr(1-_t),_a=1-_t;
    var _dir=_s.biteDir;
    var _travel=_s.biteSpeed*_s.biteAge*(1-.46*_t);
    if(!is_undefined(_s.realm))_travel=(_s.distance-_s.biteDistance)*(1-.46*_t);
    var _x=_s.biteX+lengthdir_x(_travel,_dir),_y=_s.biteY+lengthdir_y(_travel,_dir);
    var _n=_s.phase==2?19:13;
    for(var _i=0;_i<_n;_i++){
        var _theta=360*_i/_n;
        var _forward=(_f*(33+9*dsin(_i*75))+14*_t)*(1+.64*dcos(_theta));
        var _side=dsin(_theta)*_f*(_s.phase==2?34:25);
        var _xx=_x+lengthdir_x(_forward,_dir)+lengthdir_x(_side,_dir+90);
        var _yy=_y+lengthdir_y(_forward,_dir)+lengthdir_y(_side,_dir+90);
        var _tone=_i mod 3==0?_s.pink:_s.aqua;
        DoG_Line(_xx,_yy,lerp(_xx,_x,_a*.5),lerp(_yy,_y,_a*.5),1.45,_tone,.97*_a);
        if(_i mod 3==0)draw_sprite_ext(_s.art.flare,0,_xx,_yy,.25,.25,_dir+_i*36,_s.ice,_a);
    }
}

// Infernum's three cuts are confined to the phase-change portal. Their
// intersection stays at the next gate and cannot deal damage.
function DoG_Interlude(_s,_p){
    if(_s.cleave>=3 || _s.age<_s.shiftStart+_s.cleave*40)return;
    if(_s.cleave==0){
        // Pick the world point when its first sliver becomes visible.
        _s.returnX=_p.x+_s.bend*156;_s.returnY=_p.y-89;
    }
    _s.cleave++;
    DoG_Play(_s.audio,"ice"+string(_s.cleave),.30+.06*_s.cleave,false);
}

function DoG_CleaveSky(_s){
    if(_s.cleave==0)return;
    var _x=_s.returnX,_y=_s.returnY;
    var _local=_s.age-_s.shiftStart;
    var _light=DoG_Smooth((_local+12)/78);
    if(_light<=0)return;
    var _a=1-DoG_Smooth((_local-102)/18);
    DoG_Bloom(_s.art,_x,_y,1.77*_light,_s.violet,.86*_light*_a);
    // Each cut splits a little more of the same aperture. Its bright
    // surface contracts onto the seam before the real arrival opens.
    var _old=gpu_get_blendmode_ext_sepalpha();
    gpu_set_blendmode(bm_add);
    var _wide=.19+.22*_light;
    var _glow=DoG_Smooth(_local/41)*_a;
    draw_sprite_ext(_s.art.voidSpiral,0,_x,_y,_wide,_wide*.86,_local*2.2,_s.magenta,.41*_glow);
    draw_sprite_ext(_s.art.voidSpiral,0,_x,_y,_wide*.61,_wide*.72,150-_local*3.4,_s.lilac,.48*_glow);
    draw_sprite_ext(_s.art.glow,0,_x,_y,.68*_light,.73*_light,0,_s.pink,.64*_glow);
    gpu_set_blendmode_ext_sepalpha(_old[0],_old[1],_old[2],_old[3]);
    for(var _i=0;_i<_s.cleave;_i++){
        var _t=_local-40*_i;
        var _theta=_i==0?55:(_i==1?125:90);
        var _length=_i==2?211:154;
        var _along=lerp(_length,-_length,DoG_Smooth(_t/16));
        var _power=(1-.73*DoG_Smooth((_t-14)/33))*_a;
        var _xx=_x+lengthdir_x(_along,_theta),_yy=_y+lengthdir_y(_along,_theta);
        var _x0=_x+lengthdir_x(_length,_theta),_y0=_y+lengthdir_y(_length,_theta);
        var _tone=_i==1?_s.magenta:_s.aqua;
        DoG_Line(_x0,_y0,_xx,_yy,8,_tone,.18*_power);
        DoG_Line(_x0,_y0,_xx,_yy,2,_tone,.9*_power);
        DoG_Line(_x0,_y0,_xx,_yy,1,_s.ice,_power);
        if(_t<17)draw_sprite_ext(_s.art.flare,0,_xx,_yy,1.36,1.36,_theta,_s.ice,_a);
        if(_t>=6 && _t<33){
            var _u=(_t-6)/27;
            for(var _j=0;_j<13;_j++){
                var _v=_theta+137.5*_j;
                var _l=(_u*(2-_u))*(29+(_j*33 mod 71));
                var _px=_x+lengthdir_x(_l,_v),_py=_y+lengthdir_y(_l,_v);
                draw_sprite_ext(_s.art.streak,0,_px,_py,.21,.26*(1-_u),_v-90,_tone,_a*(1-_u));
            }
        }
    }
    if(_s.cleave>0){
        var _scale=.32+.22*_s.cleave;
        draw_sprite_ext(_s.art.flare,0,_x,_y,_scale*1.3,_scale*2.1,_s.age,_s.ice,_a);
        draw_sprite_ext(_s.art.ring,0,_x,_y,_light*1.36,_light*1.14,_s.age,_s.lilac,_light*.38*_a);
    }
}

function DoG_PhantomPlate(_s,_tail,_x,_y,_dir,_a,_i){
    var _base=_tail?_s.art.antiTail:_s.art.antiPlate;
    var _glow=_tail?_s.art.antiTailLit:_s.art.antiPlateLit;
    var _size=(_tail?.405:.40)*_s.bodyScale;
    if(_s.mode=="death"){
        var _frame=DoG_DissolveStep(_s,_s.chain[_i]);
        if(_frame>=0){
            DoG_Dissolve(_s,_tail?_s.art.antiTailAsh:_s.art.antiPlateAsh,_frame,_x,_y,_size,_size,_dir,_a);
            return;
        }
    }
    var _pulse=.5+.5*dsin(_s.clock*3.3-_i*24);
    var _shadow=_size*1.12;
    var _stripe=.86+.14*dcos(_i*57);
    draw_sprite_ext(_base,0,_x,_y,_shadow,_shadow,_dir,_s.aqua,.28*_a);
    draw_sprite_ext(_base,0,_x,_y,_size,_size,_dir,c_white,_a);
    draw_sprite_ext(_glow,0,_x,_y,_size,_size,_dir,_s.ice,(.60+.39*_pulse)*_a*_stripe);
    DoG_Bloom(_s.art,_x,_y,.32+.10*_pulse,_s.aqua,.36*_a);
    if(!_tail && !is_undefined(_s.realm) && (_s.mode=="rush" || _s.mode=="slip")){
        var _age=_s.clock-_s.launchAt;
        var _hot=_a*(1-DoG_Smooth((_i-1)/7))*(1-DoG_Smooth((_age-7)/14));
        // Unequal shoulder highlights break up repetition at high speed.
        var _stripe=_a*(.23+.13*dsin(119*_i))*(1-DoG_Smooth((_age-18)/36));
        if(_hot>.02)DoG_Bloom(_s.art,_x,_y,.72,_s.lilac,.71*_hot);
        draw_sprite_ext(_s.art.antiPlateRim,0,_x,_y,_size,_size,_dir,c_white,min(1,_hot+_stripe));
    }
}
