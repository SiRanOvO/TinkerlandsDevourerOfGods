function RiftSerpent_Summon(_player,_item) {
    if (_player!=MY_PLAYER || !RiftSerpent_SessionReady()) return false;
    var _s=global.RiftSerpent;
    if (_s.active || is_undefined(_s.art) || _player.in_cutscene || _player.onRecall) return false;
    RiftSerpent_Start(_s,_player);
    return true;
}
