# 本地构建 / Local build

[简体中文](README.md) · [English](README.en.md) · [素材与署名 / Credits](CREDITS.md)

玩家可直接使用 [Release 里的 ZIP](https://github.com/SiRanOvO/TinkerlandsDevourerOfGods/releases/latest)。以下步骤供修改源码的开发者使用。仓库不含原始媒体、其他模组的安装包、存档或录制文件。

Players only need the [release ZIP](https://github.com/SiRanOvO/TinkerlandsDevourerOfGods/releases/latest). These instructions are for developers. The source repository excludes raw media, other mod packages, game saves and recordings.

## 环境 / Environment

- Windows 10/11、Windows PowerShell 5.1、PowerShell 7（`pwsh.exe`）、Python 3.10+、NumPy、Pillow、FFmpeg。
- 通过 `DOG_ASSET_DIR` 指定本地授权素材目录。默认路径是仓库的同级目录 `Devourer`。血条输入保存在项目的 `assets` 目录。
- Set `DOG_ASSET_DIR` to your local directory of authorized source assets. It defaults to a sibling directory named `Devourer`. The health bar reference belongs in the project's `assets` directory.

| 文件 / Input | 用途 / Purpose |
| --- | --- |
| `CalamityMod.tmod` | Calamity Mod 2.2.4 |
| `InfernumMode.tmod` | Infernum Mode 2.0.1.35 |
| `DevourerOfGodsXe02.tmod` | The Last Supper 1.0 |
| `CalamityModMusic.tmod` | Calamity Mod Music 2.1. Override the full file path with `DOG_MUSIC`. |
| `assets/bar-source.png` | 1214 × 541 血条参考图 / health bar reference for `hud_frame.cs` |
| `DOG_FNA` | tModLoader 的 `Libraries/FNA/1.0.0/FNA.dll` 文件绝对路径 / absolute path to tModLoader's FNA library |
| `DOG_FFMPEG` | FFmpeg 可执行文件路径，也可使用 PATH / FFmpeg executable, optional when on PATH |

在仓库根目录执行。Run from the repository root.

```powershell
python3 -m pip install numpy Pillow
python3 -B -X utf8 build.py --out-dir build
Get-FileHash -Algorithm SHA256 -LiteralPath build/DevourerOfGods_1.0.0.zip
```

本机路径也可以放在未纳入 Git 的 `assets/local.json` 中，键名与上表环境变量一致，环境变量优先。构建器从本地读取素材，编译物品、配方与脚本，校验十个语言文件和原始音频布局。游戏按 ZIP 内偏移读取音频，请勿重新打包。

You can also set these four path variables in the ignored file `assets/local.json`. Environment variables take precedence. The builder compiles the local assets, item, recipe and scripts, then checks the ten language files and the audio bank. Repacking the ZIP will change the offsets used to play audio.

## 隔离验证 / Isolated tests

`tests/release_*.gml` 供独立的游戏测试环境使用。测试会修改临时背包、切区或触发死亡，只应运行在可丢弃的角色和世界副本上。测试入口须将 `@QA_PLAYER@`、`@QA_WORLD_SLOT@`、`@QA_WORLD@` 和 `@QA_GAME@` 替换为副本对应的路径或槽位，并在本模组后加载测试脚本。

Run the GML checks only on disposable copies. The tests change inventory, travel between regions and trigger death. A separate isolated runner supplies the player, world slot, world path and game directory placeholders above and loads the tests after the mod. The crafting test uses a clear area away from stored ingots.
