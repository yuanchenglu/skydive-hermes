# skydrive-hermes

让 [Hermes Agent](https://github.com/NousResearch/hermes-agent)（或任何终端用户）用**一句话**驱动 Linux 桌面的鼠标键盘——基于开源项目 [Freefall](https://github.com/walidboulanouar/freefall)（OpenAI Skydive 的开源平替，MIT 协议）。

一句话指令 → 视觉模型看屏幕规划 → 命令逐条流式执行 → 自动判定完成。实测单个 GUI 动作 1.2~2.8 秒（大头是传屏幕帧），高频动作（滚动/切页签/打字）本地直出 **1 毫秒不走模型**。对比"每点一次=一次截图+一次大模型往返"的传统做法，快约一个数量级。

## 30 秒原理

```
你的任务 ──> freefall serve（大脑：规划模型+安全闸+完成判定）
                    │ ws://127.0.0.1:8765
                    ▼
        freefall-linux（客户端：X11 抓变化帧 + XTEST 注入鼠标键盘）
```

- 只发**变化帧**且缩放，不是一步一张全屏图
- 模型每写出**一行**命令就执行一行，不等想完整段
- 急停：连按两下 Esc；你碰鼠标键盘自动暂停

## 安装

```bash
git clone https://github.com/yuanchenglu/skydrive-hermes && cd skydrive-hermes
bash install.sh        # 需要 cargo、uv、X11 桌面；国内可加 FF_PIP_MIRROR=<pypi镜像>
# 模型密钥二选一：
export OPENAI_COMPATIBLE_API_KEY=<你的视觉模型密钥>
#   或 echo 'OPENAI_COMPATIBLE_API_KEY=sk-xxx' > ~/.config/freefall/env && chmod 600 ~/.config/freefall/env
```

给 Hermes 装上技能：

```bash
hermes skills install https://raw.githubusercontent.com/yuanchenglu/skydrive-hermes/main/skills/skydrive-desktop/SKILL.md
```

## 使用

```bash
ff "双击桌面左上角第一个图标" --demo   # 先演练（零注入），看规划靠不靠谱
ff "双击桌面左上角第一个图标"          # 真实执行
```

## 本项目相对上游改了什么

1. **`patches/drive-consent.patch`（9 行）**：上游出于谨慎在无头 CLI 里禁用了 drive 模式。本补丁把「操作员传 `--yes`」作为同意方式放行，**所有安全机制原样保留**（双 Esc 急停、用户输入自动接管、按键释放）。这是本地自愿启用的行为，不代表上游立场；配置侧用的是上游自带的 `drive_allowed = true`。
2. **源码编译 Linux 客户端**：官方 AppImage 要求 glibc ≥2.39（Ubuntu 24.04+），本机 glibc 2.38 的发行版（如 Deepin 25）跑不了，源码编译无此限制。
3. **`ff` 包装器**：锁屏守卫（锁屏上注入会打进密码框，直接拒跑）、大脑拉起、耗时表输出。
4. **中国网络适配**：模型端点走阿里 DashScope 等 OpenAI 兼容服务（OpenRouter 在国内出口常 403）；pip 镜像。

## 已验证（Deepin 25 / X11 / qwen3-vl-plus）

| 项目 | 结果 |
|---|---|
| 双击桌面图标开文件管理器 | ✅ 单次动作后 `done: verified complete (p=1.00)` 自动停 |
| "打开火狐搜索天气"规划 | ✅ Win→输应用名→回车→新标签→输入→回车 |
| 单命令耗时 | 1.2~2.8s（net≈1.1s 传帧；inf 流式 0.03~0.4s） |
| 高频命令（scroll 等） | 1ms，零模型调用 |

## 已知边界（诚实清单）

- 需要"看屏幕想一想"的动作受模型推理延迟限制，毫秒级只对免模型命令成立
- 完成判定依赖 decider 模型（需支持 JSON 输出）；配不上会重复动作直到 max_turns
- 仅验证过 X11；Wayland 走 portal 未测
- `confirmations=false` 时发送/删除/付款没有倒计时确认——别让任务碰这些
- 屏幕内容会持续发给规划模型：先最小化敏感窗口

## 许可

上游 [walidboulanouar/freefall](https://github.com/walidboulanouar/freefall) MIT。本仓库脚本/文档同为 MIT，保留上游版权说明。
