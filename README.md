# primitive-beingbeyond-d1_edu-arm-rbnx

*[中文版](./README_CN.md)*

`robonix.primitive.beingbeyond.d1_edu.arm` — Robonix primitive for the BeingBeyond
**D1 EDU** head-arm: head yaw/pitch plus a six-axis arm on one serial link. Talks to
the `beingbeyond_d1_edu_sdk` directly, with **no ROS backend**. Cartesian poses are
solved with the SDK's local IK and re-verified by FK; there is no collision planner.

## Capabilities

This package owns its interface: the contracts and IDLs live in
`capabilities/` (`robonix/primitive/beingbeyond/d1_edu/arm/*`), not in the
standard `arm` family — the EDU head-arm shares one serial link for head and arm.

| Contract | Transport | What it does |
|---|---|---|
| `.../arm/info` | gRPC | joint names, limits and URDF identity of this provider |
| `.../arm/get_state` | gRPC | read all eight joint positions/velocities |
| `.../arm/move_joint` | gRPC | absolute joint-position command (radians) |
| `.../arm/move_pose` | gRPC | EE pose (link0 frame, metres/radians) via IK + FK re-check |
| `.../arm/get_head_state` | gRPC | read head yaw/pitch |
| `.../arm/set_head` | gRPC | head yaw/pitch command, blocking with a settle timeout |

The lifecycle `driver` contract is provided by the framework's shared
`robonix/lifecycle/driver`; this manifest does not declare one.

## Configuration

Fields, units, defaults and failure conditions are in `config.spec`. The essentials:

- `dev` (default `/dev/ttyUSB0`) — serial device of the head-arm link; prefer a
  stable `/dev/serial/by-id/...` path.
- `baudrate` (default `1000000`) — must match the controller firmware.
- `urdf_path` (default empty = the URDF shipped with the installed EDU SDK) — used
  for joint limits and IK/FK.
- `default_vel_rad` / `default_acc_rad` (rad/s, rad/s²) — motion profile for
  streaming commands; `activate_vel_rad` / `activate_acc_rad` apply only to the
  single start-up activation move.
- `ik_pos_tol` / `ik_rot_tol`, `pos_tol_deg` / `vel_tol_deg_s`, `wait_timeout_s` —
  tolerance knobs for the FK re-check and arrival/settle checks.

## Dependencies and permissions

- Python **3.10** with `beingbeyond_d1_edu_sdk`, `robonix_api`, `numpy`, `scipy`
  and `grpcio` (pip: `pip install -r requirements.txt`; the SDK wheel is provided by the vendor).
- Serial permissions: the user must have access to `dev` (e.g. `dialout` group or
  a udev rule).
- `scripts/start.sh` defaults to `$HOME/d1_edu_deploy/venv-py310/bin/python`;
  override with `D1_ARM_PYTHON` (and `RBNX_BIN` for the `rbnx` binary).

## Build and run

```bash
bash scripts/build.sh      # rbnx validate + codegen (gRPC stubs) + compile check
bash scripts/start.sh      # or let rbnx boot start it from a deployment manifest
rbnx caps -v | grep d1_edu # check the 6 capabilities and the provider is ACTIVE
```

`CMD_ACTIVATE` performs a single slow activation move (`[0, -60, 60, 0, 0, 0]` deg
arm, head held). Shutdown is handled by the Driver's `CMD_SHUTDOWN`:
`on_shutdown` runs the SDK homing sequence and then closes the robot, releasing
torque and the serial link. There is no cleanup beyond that, so no
`scripts/stop.sh` is provided.

## Safety

- **IK convergence gate**: `move_pose` dispatches **only** when the SDK's IK
  converges and the FK re-check shows a position error ≤ `ik_pos_tol`
  (default 0.01 m) and an orientation error ≤ `ik_rot_tol` (default 0.1 rad).
  Otherwise it returns `ok=false` with the measured error and **nothing is sent**.
  The returned `position_error` is the FK-verified residual of the accepted
  solution, not a measured arrival.
- A successful `move_*` call means the command was **sent**, not that the arm
  arrived; check `get_state` against the tolerances when it matters.
- Targets are validated against the URDF joint limits before dispatch and
  rejected (never clamped); non-finite values are rejected.
- Do the read-only checks first (`info` / `get_state`) before commanding motion.
- There is no collision planner, table-clearance check or software e-stop; keep
  the operator's hand on a real stop condition.

## Layout

```
package_manifest.yaml   config.spec   pyproject.toml   README.md   README_CN.md
scripts/{build.sh, start.sh}
d1_arm/{__init__.py, main.py}
capabilities/{primitive/arm/*.toml, lib/d1_edu_arm/srv/*.srv}
```

## License

MulanPSL-2.0
