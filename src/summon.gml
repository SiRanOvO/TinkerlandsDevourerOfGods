function DevourerOfGods_Summon(_player,_item) {
    if (_player!=MY_PLAYER || !DevourerOfGods_SessionReady()) return false;
    var _s=global.DevourerOfGods;
    if (_s.active || is_undefined(_s.art) || _player.in_cutscene || _player.onRecall) return false;
    DevourerOfGods_Start(_s,_player);
    return true;
}
