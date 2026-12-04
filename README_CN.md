# primitive-beingbeyond-d1_edu-arm-rbnx

*[English](./README.md)*

`robonix.primitive.beingbeyond.d1_edu.arm` — BeingBeyond **D1 EDU** 头臂 Robonix
原语：头 yaw/pitch 加六轴臂共用一条串口链路，直接对接 `beingbeyond_d1_edu_sdk`，
**不依赖 ROS 后端**。笛卡尔位姿用 SDK 的本地 IK 求解，并用 FK 复核；没有碰撞规划。

## 能力

本包自带接口：能力约定和 IDL 在 `capabilities/`（`robonix/primitive/beingbeyond/d1_edu/arm/*`），
不在标准 `arm` 接口族内——EDU 头臂的头和臂共用一条串口链路。

| 约定 | 传输 | 作用 |
|---|---|---|
| `.../arm/info` | gRPC | 本提供方的关节名、限位和 URDF 标识 |
| `.../arm/get_state` | gRPC | 读全部八个关节的位置/速度 |
| `.../arm/move_joint` | gRPC | 关节绝对位置命令（弧度） |
| `.../arm/move_pose` | gRPC | EE 位姿（link0 系，米/弧度），IK 求解后 FK 复核 |
| `.../arm/get_head_state` | gRPC | 读头 yaw/pitch |
| `.../arm/set_head` | gRPC | 头 yaw/pitch 命令，阻塞等待到位 |

生命周期 `driver` 由框架的共享 `robonix/lifecycle/driver` 提供，本清单不声明。

## 配置

字段、单位、默认值和失败条件见 `config.spec`。要点：

- `dev`（默认 `/dev/ttyUSB0`）— 头臂串口设备；优先用稳定的 `/dev/serial/by-id/...` 路径。
- `baudrate`（默认 `1000000`）— 须与控制器固件一致。
- `urdf_path`（默认空 = 已安装 EDU SDK 自带的 URDF）— 用于关节限位和 IK/FK。
- `default_vel_rad` / `default_acc_rad`（rad/s、rad/s²）— 连续下发命令的运动档位；
  `activate_vel_rad` / `activate_acc_rad` 只用于启动时那一次激活动作。
- `ik_pos_tol` / `ik_rot_tol`、`pos_tol_deg` / `vel_tol_deg_s`、`wait_timeout_s` —
  FK 复核与到位/稳定检查的容差。

## 依赖与权限

- Python **3.10**，需要 `beingbeyond_d1_edu_sdk`、`robonix_api`、`numpy`、`scipy`
  和 `grpcio`（pip：`pip install -r requirements.txt`；SDK wheel 由厂商提供）。
- 串口权限：运行用户需能访问 `dev`（如 `dialout` 组或 udev 规则）。
- `scripts/start.sh` 默认用 `$HOME/d1_edu_deploy/venv-py310/bin/python`；
  可用 `D1_ARM_PYTHON`（及 `RBNX_BIN`）覆盖。

## 构建与运行

```bash
bash scripts/build.sh      # rbnx validate + codegen（gRPC stub）+ 编译检查
bash scripts/start.sh      # 或由部署清单经 rbnx boot 启动
rbnx caps -v | grep d1_edu # 确认 6 项能力已注册、提供方为 ACTIVE
```

`CMD_ACTIVATE` 只做一次慢速激活动作（臂 `[0, -60, 60, 0, 0, 0]` 度，头保持不动）。
关闭由 Driver 的 `CMD_SHUTDOWN` 处理：`on_shutdown` 先执行 SDK 回 home 序列，再
`robot.close()` 释放力矩和串口。除此之外没有额外清理动作，故不提供 `scripts/stop.sh`。

## 安全

- **IK 收敛门槛**：`move_pose` **只在** SDK 的 IK 收敛、且 FK 复核的位置误差
  ≤ `ik_pos_tol`（默认 0.01 m）、姿态误差 ≤ `ik_rot_tol`（默认 0.1 rad）时才下发；
  否则返回 `ok=false` 并附实测误差，**不发送任何命令**。响应里的 `position_error`
  是被接受解的 FK 复核残差，不是实测到位偏差。
- `move_*` 调用成功只表示命令**已下发**，不代表臂已到位；需要时用 `get_state`
  按容差核对。
- 目标在下发前按 URDF 关节限位校验，越界拒绝（不做钳位）；非有限值拒绝。
- 先做只读检查（`info` / `get_state`），再下发运动命令。
- 没有碰撞规划、桌面净空检查或软件急停；现场必须有真实的停止手段。

## 目录结构

```
package_manifest.yaml   config.spec   pyproject.toml   README.md   README_CN.md
scripts/{build.sh, start.sh}
d1_arm/{__init__.py, main.py}
capabilities/{primitive/arm/*.toml, lib/d1_edu_arm/srv/*.srv}
```

## 许可证

MulanPSL-2.0
