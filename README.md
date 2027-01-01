# 云脊邮差 / WINDPOST

[![Code License: MIT](https://img.shields.io/badge/Code_License-MIT-blue.svg)](./LICENSE)
[![Assets License: CC BY-NC-SA 4.0](https://img.shields.io/badge/Assets_License-CC_BY--NC--SA_4.0-orange.svg)](./LICENSE-ASSETS.md)
[![Engine: Godot 4.8](https://img.shields.io/badge/Engine-Godot_4.8-478cbf.svg)](https://godotengine.org/)
[![Platform: Windows | Android](https://img.shields.io/badge/Platform-Windows_%7C_Android-2e8b57.svg)](https://github.com/smalljerrymouse/windpost/releases)

> 登上「晴海号」，背起邮包，翻越 11 种云海山脊地貌，把信件送往云端彼岸。  
> Board the liner *Clearsea*, pack your mailbag, climb 11 mountain biomes, and deliver every letter across the ridge.

---

## 下载试玩 / Download

由于成品安装包超过 GitHub 单文件 100 MB 限制，**Windows EXE 与 Android APK 均发布在 [GitHub Releases](https://github.com/smalljerrymouse/windpost/releases)**：

- **Windows**：下载 `Windpost-138.exe` 直接运行（支持键鼠与自定义改键）
- **Android**：下载 `云脊邮差-山海归邮138.apk` 安装（支持触控与自定义按键布局，老机型可在设置开启低画质）
- **中英文切换**：在主界面右上角齿轮「设置」中可切换中文 / English
- **完整性校验**：每个 Release 均附带 `SHA256SUMS.txt` 供核对文件哈希

---

## 游戏特色 / Highlights

- **11 种山海地貌与动态四季天气**：晴潮海岸、琥珀断崖、紫晶雨谷、白鲸冰脊、夜灯天阶、朝阳之巅、海蚀群岛、赤岩荒漠、巨菌密林、熔火山谷、雷暴浮峰。
- **单人登山 & 局域网 1–4 人联机**：同一 Wi-Fi / 热点即可建房结伴攀爬、互助救援、拉绳索、合拍出航照。
- **「晴海号」邮轮候船室与个性装扮**：更衣室支持 12 款帽子、12 款配饰及自定义釉彩肤色调色星盘。
- **全地图动态环境音效与邮差拟音**：基于空间距离、地形与天气实时变化。

---

## 从源码运行 / Build from Source

1. 安装 **Godot Engine 4.8**（Compatibility 渲染管线）。
2. 在 Godot 项目管理器中导入 [`game/project.godot`](./game/project.godot) 即可直接运行或导出 Windows / Android 版本。

---

## 版权与开源协议 / License & Copyright

**Copyright © 2026-2027 smalljerrymouse**

本项目采用开源游戏常用的 **代码 / 资产分离双许可方案**：

| 内容范围 | 许可协议 | 说明 |
|---|---|---|
| **原创源代码**（GDScript、着色器、场景、工具脚本） | [**MIT License**](./LICENSE) | 可自由使用、修改、学习与分发，须保留版权与许可声明 |
| **原创美术、3D 模型、UI 与原创音效** | [**CC BY-NC-SA 4.0**](./LICENSE-ASSETS.md) | 须署名、**禁止商用/换皮盈利**、衍生分享须沿用相同协议 |
| **引擎与字体等第三方组件** | 详见 [**THIRD_PARTY_NOTICES.md**](./THIRD_PARTY_NOTICES.md) | Godot Engine（MIT）、RidgeSans / Noto Sans CJK SC（SIL OFL 1.1）等 |
| **第三方配音/热梗语音素材（如奶音盒片段）** | **明确排除在开源协议之外** | 仅作免费非商同人交流，版权归原权利人所有，详见 [LICENSE-ASSETS.md](./LICENSE-ASSETS.md) |

### 侵权联系与下架渠道 / Copyright & Takedown

本项目为完全免费的个人独立非商业作品。如任何版权方认为仓库或发行包中的素材（含配音/热梗音频）侵犯您的合法权益，请在 [GitHub Issues](https://github.com/smalljerrymouse/windpost/issues) 提交标题注明 `[Copyright / Takedown]` 的工单，核实后将第一时间移除或替换。
