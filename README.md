# woodyz

仿生鸭 tuantu 脑叶支部脚本 —— 汉化界面 + 初音未来青色主题 UI + 画质/亮度/本地音乐。

## 用法

执行器脚本框里粘这一行（或直接执行仓库里的 `woodyz.lua`）：

```lua
loadstring(game:HttpGet("https://ghproxy.net/https://raw.githubusercontent.com/yazibest0-alt/woodyz/main/woodyz.lua"))()
```

首次运行会把依赖下载到执行器工作区（Delta 是 `/sdcard/Delta/Workspace`），之后直接复用本地文件，不再重复下载。

## 文件

| 文件 | 说明 |
|---|---|
| `woodyz.lua` | 一键加载器：补齐缺失文件并启动主脚本 |
| `stub_local2.lua` | LuaProtect loader（已改成校验本地 runner） |
| `luaprotect/runner_2600b1caecee8b50d9840618.lua` | 修补过的 runner（loadstring 时替换成下面的 UI） |
| `LP_myui.lua` | 自定义 UI 库（主题/圆角/拖动/折叠图标/画质/本地音乐） |
| `miku_bg5.png` / `miku_icon2.png` | UI 背景与折叠图标 |
| `Music/*.ogg` | 本地音乐 |

## 镜像

下载器按顺序尝试：

1. `cdn.jsdelivr.net`（国内一般可直连）
2. `ghproxy.net` 代理 raw
3. `raw.githubusercontent.com`
