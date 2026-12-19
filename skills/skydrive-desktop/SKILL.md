---
name: skydrive-desktop
description: Use when 需要在 Linux/X11 桌面用 GUI 完成任务（开应用、点图标、输文字）。一条 `ff "任务"` 驱动真实鼠标键盘，比逐动作截图快约 10 倍。
version: 1.0.0
metadata:
  hermes:
    tags: [desktop, gui, x11, freefall]
    homepage: https://github.com/yuanchenglu/skydrive-hermes
---

# freefall 桌面驱动（ff 命令）

把"看屏幕→想→动鼠标键盘"的执行循环交给 Freefall 流水线（大脑=视觉模型规划，
客户端=X11 XTEST 注入），agent 只需一条命令派任务、读结果。

## 前置

- 已跑过 skydrive-hermes 的 `install.sh`（装到 `$FREEFALL_HOME`，默认 `~/freefall`）
- 规划模型密钥：`OPENAI_COMPATIBLE_API_KEY` 环境变量，或写进 `~/.config/freefall/env`（chmod 600）
- `~/.config/freefall/config.toml` 的 base_urls 指向可用 OpenAI 兼容端点
- 仅支持 X11 会话桌面；Wayland 未验证

## 用法

```bash
ff "双击桌面左上角第一个图标"          # 真实执行（drive）
ff "打开火狐搜索天气" --demo           # 演练：只打印将执行的命令，零注入
ff "任务" --seconds 30                 # 限时
```

输出末尾是耗时表（obs/net/inf/disp/app，毫秒）。任务完成与否看
`done: verified complete`（decider 判定）或 `max_turns`（没完成就停）。

## 铁律

1. **锁屏检测内置**（ff 拒绝在锁屏上跑——XTEST 会打进密码框）。用户离开且已解锁才派活。
2. 首次使用先 `--demo` 看规划是否靠谱，再真跑。
3. 任务描述里点名本机真实应用名（如 `dde-file-manager` 而非"文件管理器"可能找不到）。
4. `confirmations=false` 时**没有**发送/删除/付款前的倒计时确认——任务里不要涉及发送、删除、支付、密码框，此类任务改用传统方式逐步确认。
5. 急停=连按两下 Esc；用户一碰鼠标键盘自动暂停。派活前告诉用户随时可抢。
6. 屏幕会持续发给规划模型：敏感页面（网银、聊天）先最小化。

## 排障

- 大脑挂了：`tail ~/.config/freefall/serve.log`；端口 8765。
- 任务反复同一动作：decider 模型没配上（`FF_DECIDER` 需要支持 JSON 输出）。
- 模型只说不做：换规划模型（`FF_PROVIDER`），阿里 qwen3-vl-plus 实测可用；gui-plus 不行。
- OpenRouter 国内 403：换端点。
