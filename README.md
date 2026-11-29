# LIO-AL00 One-Click Root Toolkit

> **HUAWEI Mate 30 Pro 4G (LIO-AL00) · HarmonyOS 4.2.0.136 · Linux 5.10.43 · aarch64**
> 基于 [CVE-2026-43499](https://github.com/Linuxoid-cn/CVE-2026-43499-Poc-Analysis) 的内核提权适配 + Magisk live 安装
> 另支持 **Mate 30 5G（TAS-AN00）** —— 见下方[TAS-AN00 支持](#tas-an00mate-30-5g支持)

<p align="center">
  <b>一键提权 · uid=0 · Magisk · Zygisk · LSPosed</b>
</p>

---

## TAS-AN00（Mate 30 5G）支持

> 2026-11-29 新增。适用机型：**HUAWEI TAS-AN00（Mate 30 5G）**，`4.2.0.136(C00E136R7P4)`，
> 内核 `5.10.43`（构建于 `Tue Sep 16 10:48:12 CST 2025`）。

| 项目 | 状态 |
|---|---|
| 内核提权 | ✅ `hvc3: redirect live` + `root=1` |
| su / Magisk live | ✅ `31.1:MAGISK:R`，`su -c id` → `uid=0(root)` |
| 管理器 | ✅ 官方 31.1 APK 正常 |
| Zygisk | ❌ 该机型未启用（`/debug_ramdisk/.magisk/zygisk` 不存在） |

### 构建

```bash
cd lion-port
bash build_tas.sh                     # NDK 28.2 + API 35
# 产物: build/TAS-AN00/bin/{cve-2026-43499, cve-exp64, hu}
```

构建时必须带 `-DTARGET_HEADER_PATH='"targets/TAS-AN00/target.h"'`（`build_tas.sh` 已包含），
否则会静默编译进 LIO-AL00 的偏移。

### 运行（三段式，逐段验证）

```bash
# 1) 只验证 KASLR 泄漏（零副作用）
LD_PRELOAD=/data/local/tmp/cve.bin EXP_LOG=1 SLIDE_ONLY=1 /system/bin/true

# 2) 只读诊断（劫持 fops 但不改 cred）
LD_PRELOAD=/data/local/tmp/cve.bin EXP_LOG=1 DIAG_READ=1 /system/bin/true

# 3) 完整提权（拿到 relay 后，用 hu 装 Magisk）
LD_PRELOAD=/data/local/tmp/cve.bin EXP_LOG=1 ROOTSVC=1 SVC_SID=73 \
  SVC_FINAL_INIT=1 SVC_CTX_NAME=off EXPLOIT_ATTEMPTS=8 SVC_PERM=1 \
  SKIP_CGROUP=1 SKIP_HU=1 NO_KEEPER=1 /system/bin/true
```

> payload 请用 `.bin` 而不是 `.so`：该机型会清理 `/data/local/tmp` 下的 `.so` 文件。
> 每轮之间必须重启，否则 boot_id 被写脏，ashmem 路径失效（`open` 返回 ENOENT）。

### 清理

`cleanup_tas.bat` 为两段式清理：趁 root 存活删除 `/data/adb`、卸载管理器、清空
`/data/local/tmp`，再重启清除内核态残留（伪 permissive、`panic_on_oops=0`、`sig_enforce=0`）。
注意 `/data/adb` 是 root 所有，**重启后再清就清不掉了**。

### 偏移来源

`lion-port/src/targets/TAS-AN00/target.h` 的全部常量由本机 `BOOT.img` 反推：
解压内核 → `vmlinux-to-elf` → 206418 个符号，基址 `ffffffc010000000`，并与真机实测交叉验证。
共 32 项与 LIO-AL00 不同（`init_cred` +8、`ashmem_misc` +0x640、P0 物理模型不同等），
结构体偏移跨机型通用。详见 [docs/TAS-AN00-移植记录.md](docs/TAS-AN00-移植记录.md)。

**不要跨 build 借用 `.data` 偏移**：同一机型不同固件版本也会错位，在 `panic_on_oops=y` 的内核上错一位就是重启。

---

## 这是什么

给 **华为 Mate 30 Pro 4G（LIO-AL00）** 做的一套完整 root 工具链：

- **一键提权到 uid=0**（内核漏洞利用，无需解锁 bootloader、不需要 root 权限起手）
- **自动安装 Magisk 31.1**（live 安装到 tmpfs，不改 boot.img、不写系统分区）
- **Zygisk + LSPosed 可用**（LSPosed 2.2.x 已验证，且它自带 **Miuix** 界面风格）
- **拖拽式模块安装器**（把模块 zip 拖进 CMD 窗口即可）
- **软重启**（只重启框架，Magisk live 安装不丢）

全程只用普通 `adb shell`，**不需要 `adb root`**。

## 设备与系统（适配基线）

| 项 | 值 |
|---|---|
| 机型 | HUAWEI Mate 30 Pro 4G（**LIO-AL00**） |
| SoC | Kirin 990 5G（arm64） |
| 系统 | HarmonyOS 4.2.0.136（Android API 31） |
| 内核 | **Linux 5.10.43** aarch64 |
| 构建主机 | Windows 10/11 + adb |
| 需要 | 已解锁屏幕、已开 USB 调试 |
| **不需要** | root、解锁 bootloader、TWRP |

> 其他 Kirin 990 / 5.10.43 机型（如 WLZ-AN00 Nova6）偏移不同，**未适配**，请勿直接使用。

## 使用（三步）

```
1) 一键root.bat        → 提权 + 装 Magisk（自动重试，日志在 logs\oneclick_*.log）
2) 模块加载器.bat      → 拖入模块 zip 安装（输入 1 继续 / 0 退出并软重启）
3) soft_reboot.bat     → 装完模块后软重启（Magisk 不会丢）
```

辅助脚本：

| 脚本 | 作用 |
|---|---|
| `00_check.bat` | 查看设备/root/Magisk/Zygisk/模块状态 |
| `10_root.bat <命令>` | 以 root 执行一条命令，例如 `10_root.bat id` |

### 成功判据

```
adb shell su -c id
# uid=0(root) gid=0(root) groups=0(root),1000(system),2000(shell)

adb shell /debug_ramdisk/magisk -v
# 31.1:MAGISK:R
```

## 实机验证状态

| 功能 | 状态 | 证据 |
|---|---|---|
| 内核提权 uid=0 | ✅ | `hvc3: redirect live` + `exploit completed` + `su -c id` = uid=0 |
| SELinux permissive | ✅ | 提权后 `mount -t tmpfs` 成功（enforcing 下会被拒） |
| Magisk 31.1 live 安装 | ✅ | `magiskd` 运行、`magisk -v` = `31.1:MAGISK:R` |
| Magisk su + 管理器授权 | ✅ | `su -c id` = uid=0，policies 表 `uid=2000/10120 policy=2` |
| Zygisk | ✅ | 管理器显示「已启用」、`zygisk` 引擎初始化 |
| LSPosed 2.2.1/2.2.2 | ✅ | `lspd` 运行、`/data/adb/lspd` 完整、管理器 UI 正常 |
| 软重启保 Magisk | ✅ | 软重启前后内核 uptime 持续增长、magiskd pid 不变 |
| 长期稳定 | ✅ | 提权 + Magisk + KSU 模块同时在线 **连续 6.8 小时** |

## 已知限制

1. **重启后失效**：Magisk 是 live 安装（tmpfs），每次开机需重跑 `一键root.bat`。管理器 APK、`/data/adb/magisk`、模块文件会保留。
2. **KernelSU 不可用**（已完整验证）：
   - 本机内核 **无 `CONFIG_KPROBES`**，SukiSU/KernelSU-Next 官方 LKM 依赖 kprobe → 加载失败；
   - 手上的 `kernelsu_lio.ko`（LSM 版）能加载但 **uapi 协议与任何可用 ksud 都不匹配**（`KernelSU version: 0`，feature 全 `NOT_SUPPORTED`）；
   - 要在华为上用 KSU 只能拿源码改成 **LSM hook 模式**自行编译。
3. **`magiskpolicy --live` 被跳过**：本方案把 `selinux_state.policy` 指向伪造 policydb，与它冲突（会让 init SIGSEGV）。跳过不影响 `su`/管理器/Zygisk/LSPosed。
4. **exploit 成功率非 100%**：单轮约 30~50%，脚本默认重启重试 3 轮。设备连续失败后需冷却 10-15 分钟。
5. **exploit 可能让 adbd 断开**（设备本身不重启）：脚本会自动 `adb kill-server` + `start-server` 重连。

## 工作原理（简述）

```
1) KernelSnitch 侧信道泄漏 KASLR slide + 一个 order-3 mm_struct 页
2) exp64 子进程用 futex/PI 链的 rb_erase 副作用完成一次 8 字节写
   -> ashmem_misc.fops := fake_fops（payload 页里的伪造函数表）
3) 打开 ashmem 得到 configfs 任意读写通道（16MB 块寻址）
4) fk3: fork+unshare(CLONE_NEWUSER) 造 cred，父进程改成 uid=0/全 caps/user_ns=init
5) hvc3: 伪造 selinux_policy（sidtab 用真的 + policydb 头副本 + permissive_map 全 1）
   -> 全系统 permissive（getenforce 仍显示 Enforcing，属设计如此）
6) relay 常驻 + 部署 hu 客户端 -> 任意进程 `hu -c/-f` 即以 root 执行
7) 借这个 root 跑 Magisk 官方 scripts/avd_setup.sh（live 安装）
8) Zygisk: 关键是在 magiskd **首次启动前**把 zygisk 写进 settings，否则引擎永不初始化
```

## 目录结构

```
.
├── repro/                    复现包（脚本 + 二进制 + 文档）
│   ├── 一键root.bat          提权 + Magisk（主入口）
│   ├── 模块加载器.bat        拖拽安装模块
│   ├── soft_reboot.bat       软重启
│   ├── 00_check.bat          状态检查
│   ├── 10_root.bat           root 命令
│   ├── bin/                  payload（exploit / hu / Magisk payload / APK）
│   ├── src/                  可复用源码（hu.c / load_ko_lio.c）
│   ├── ENV.md                环境变量总表
│   ├── HU_PROTOCOL.md        root 通道协议 + Python/Node 客户端示例
│   └── VERIFIED.md           逐项验证记录
├── lion-port/                移植工程源码（C）
│   ├── src/targets/LIO-AL00/ 目标偏移与实现
│   └── build_all.bat         构建脚本（需 Android NDK）
└── docs/                     踩坑总记录等
```

## 从源码构建

需要 **Android NDK r29**（`clang --target=aarch64-linux-android31`，注意新版 NDK 没有 `*-clang` wrapper）：

```bat
cd lion-port
build_all.bat
:: 产物: build\LIO-AL00\bin\{cve-2026-43499, cve-exp64, hu}
```

## 免责声明

> 本项目**仅用于安全研究、漏洞分析与自有设备的学习测试**。
> 未经授权对他人设备实施提权、入侵或破坏可能违反法律法规，后果自负。
> 作者不对任何滥用或由此产生的损失负责。使用前请确认你拥有该设备的合法处置权。

## 致谢

### 一、上游框架与漏洞分析

| 项目 / 作者 | 贡献 |
|---|---|
| **[IonStack-HW](https://github.com/qwe28256/IonStack-HW)**（qwe28256） | **本移植的直接上游**。DAC + MAC 全放行框架，整个 exploit 链路（KernelSnitch 侧信道 → exp64 写原语 → configfs 任意读写 → fk3 cred 接管 → hvc3 SELinux 伪装 → relay/hu）都源于此 |
| **[Hagisk](https://github.com/qwe28256/Hagisk)**（qwe28256） | 基于 Magisk 二次开发的 **HUAWEI 设备 suu daemon** 项目。早前探索过这条管理器路线，其设计帮助确认了「华为机型应走 Magisk 路线」 |
| **[lyydm](https://github.com/lyydm)**（酷安「飞奔的手机」） | 提供部分思路与源码参考 |
| **[Linuxoid-cn/CVE-2026-43499-Poc-Analysis](https://github.com/Linuxoid-cn/CVE-2026-43499-Poc-Analysis)** | 漏洞公开分析与 PoC |
| **[x-spy/CVE-2026-43499-popsicle](https://github.com/x-spy/CVE-2026-43499-popsicle)** | 同漏洞的另一套适配实现，交叉参考 |
| **[Colorful-glassblock/duchamp-root](https://github.com/Colorful-glassblock/duchamp-root)** | 同漏洞的另一套适配实现 |
| **[woshimaniubi8/CVE-2026-43499-root-KernelSU](https://github.com/woshimaniubi8/CVE-2026-43499-root-KernelSU)** | 内嵌 ksud 的 KernelSU 集成思路。本项目据此完整验证了 **KSU 在 LIO-AL00 上不可行**（缺 `CONFIG_KPROBES` + uapi 不匹配），为后来者省掉重复踩坑 |

### 二、管理器与组件

| 项目 / 作者 | 贡献 |
|---|---|
| **[topjohnwu/Magisk](https://github.com/topjohnwu/Magisk)**（John Wu） | `magisk-43499-device.sh` 移植自官方 v31.1 的 `scripts/avd_setup.sh`；本项目分发其 arm64 二进制与管理器 APK |
| **[Winkmoon](https://github.com/Winkmoon)** | 提供 `magisk-43499-device.sh`（Magisk live 安装脚本的 43499 移植版），让「已有 root 的调试机」能临时装上 Magisk —— 这是 Magisk 在华为上跑通的关键一环 |

### 三、其它

- **Android NDK / LLVM clang** 工具链 —— 交叉编译 exploit 本体
- **华为 HarmonyOS 4.2.0.136 固件**（研究目标，未做任何分发）
- 以及踩坑过程中提供思路与反馈的朋友

---

> 说明：本仓库**不包含**任何华为固件或闭源代码；分发的 Magisk 组件遵循 GPL-3.0；
> exploit 代码仅供安全研究，详见文末免责声明。

## License

**GPL-3.0**（因为分发了 Magisk 的二进制组件，必须沿用 GPL-3.0）。详见 [LICENSE](LICENSE)。
