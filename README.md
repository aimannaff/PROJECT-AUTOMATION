<h1 align="center">🤖 PROJECT-AUTOMATION</h1>

## Declaration of AI Assistance

This assignment was prepared with the assistance of **Claude AI and ChatGPT**. These AI tools were used as supporting resources for research, technical explanations, programming guidance, simulation development, troubleshooting, and the preparation of project documentation.

The student is responsible for reviewing, verifying, understanding, and taking ownership of all submitted work.

---

<h3 align="center">Implementation of Robot Arm Simulation in Assembly Lines</h3>

<p align="center">
  Automated pick-and-place of IC components for PCB assembly with an <b>Epson LS3-B401S SCARA</b> robot, simulated in <b>CoppeliaSim</b>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/CoppeliaSim-Edu%204.10-orange?style=for-the-badge" alt="CoppeliaSim">
  <img src="https://img.shields.io/badge/Robot-Epson%20LS3--B401S-1F3A68?style=for-the-badge" alt="Robot">
  <img src="https://img.shields.io/badge/Language-Lua-000080?style=for-the-badge&logo=lua" alt="Lua">
  <img src="https://img.shields.io/badge/Team-Group%202-FFC600?style=for-the-badge" alt="Group 2">
</p>

[![Banner](images/banner.png)](images/banner.png)

This is a simulation of an SMT (surface-mount) assembly cell. A 4-axis SCARA robot picks **QFP** and **SOIC** chips from JEDEC trays, places them on PCBs arriving by conveyor, and an overhead camera (AOI) inspects every board.

<table align="center">
  <tr>
    <td align="center"><b>Top view</b></td>
    <td align="center"><b>Operator view (200 % speed)</b></td>
  </tr>
  <tr>
    <td><img src="images/demo_top_view.gif" width="420" alt="Top view demo"></td>
    <td><img src="images/demo_front_view.gif" width="420" alt="Front view demo"></td>
  </tr>
</table>

<table align="center">
  <tr>
    <td align="center"><h3>⏱️ 25.24 s</h3>per board (6 ICs)</td>
    <td align="center"><h3>⚡ 3.84 s</h3>per IC</td>
    <td align="center"><h3>🏭 ≈ 108</h3>boards / hour</td>
    <td align="center"><h3>🎯 0.008 mm</h3>FK vs simulation</td>
    <td align="center"><h3>✅ 100 %</h3>AOI pass</td>
  </tr>
</table>

<br>

## 📑 Table of Contents
- [Installation](#%EF%B8%8F-installation)
- [Repository structure](#-repository-structure)
- [1. Introduction](#-1-introduction)
- [2. Types of robotic arms](#-2-types-of-robotic-arms)
- [3. Manufacturing processes and assembly types](#-3-manufacturing-processes-and-assembly-types)
- [4. Case study](#-4-case-study-scara-robot-in-pcb-assembly)
- [5. Denavit–Hartenberg parameters](#-5-denavithartenberg-parameters)
- [6. Forward kinematics](#%EF%B8%8F-6-forward-kinematics)
- [7. Inverse kinematics](#%EF%B8%8F-7-inverse-kinematics)
- [8. Simulation](#%EF%B8%8F-8-simulation)
- [9. Results](#-9-results-efficiency-precision-and-production-speed)
- [10. Advantages, disadvantages and other issues](#%EF%B8%8F-10-advantages-disadvantages-and-other-issues)
- [11. Conclusion](#-11-conclusion)
- [References](#-references)

<br>

## ⚙️ Installation

**Requirement:** [CoppeliaSim Edu 4.10](https://www.coppeliarobotics.com/) (free for education).

### Cloning for Windows ----->
- Install [Git for Windows](https://git-scm.com/download/win) and open **Git Bash**.
- Create a workspace folder and clone the repository:

```bash
mkdir robotics && cd robotics
git clone https://github.com/aimannaff/PROJECT-AUTOMATION.git
cd PROJECT-AUTOMATION
```
- Unzip `simulation/PCB_SCARA_LS3B401S.zip` (it contains `PCB_SCARA_LS3B401S.ttt`).
- Open CoppeliaSim → **File → Open scene…** → `simulation/PCB_SCARA_LS3B401S.ttt`
- Press ▶ **Start simulation**. The operator panel and the AOI camera view open automatically.

### Cloning for Linux ----->
```bash
mkdir -p ~/robotics && cd ~/robotics
git clone https://github.com/aimannaff/PROJECT-AUTOMATION.git
cd PROJECT-AUTOMATION
unzip simulation/PCB_SCARA_LS3B401S.zip -d simulation
./coppeliaSim.sh "$(pwd)/simulation/PCB_SCARA_LS3B401S.ttt"   # run from your CoppeliaSim folder
```

> 💡 The `.ttt` scene is self-contained. While it runs, the controller writes `joint_log.csv` next to the scene: joint angles, tool position and robot state every 20 ms.

<br>

## 📂 Repository structure

```
PROJECT-AUTOMATION
├── README.md                    ← this report
├── robot/                       ← Epson LS3-B401S 3D model (STL) and renders
├── images/                      ← banner, screenshots, DH diagram, charts, demo GIFs
├── videos/                      ← simulation recordings (.mp4)
├── data/
│   ├── joint_log.csv            ← raw CoppeliaSim log (6,769 samples, 20 ms step)
│   ├── data_scara.xlsx          ← analysis workbook (explanation, cycles, FK check, charts)
│   └── pick_place_poses.csv     ← joint values at all 24 picks and 24 places
└── simulation/
    ├── PCB_SCARA_LS3B401S.zip   ← CoppeliaSim scene (unzip → .ttt → open → ▶)
    ├── scripts/                 ← build_scene.lua · pcb_controller.lua · decorate_lab.lua
    ├── meshes/                  ← LS3-B401S link meshes from the STL model
    └── signs/                   ← sign textures
```

<br>

## 1. Introduction

Assembly lines in electronics manufacturing place thousands of small components on printed circuit boards (PCBs) every hour. Doing this by hand is slow, tiring and error-prone, so most lines now use robot arms.

**Objective.** Simulate a robot arm automating one assembly-line task, picking integrated circuits (ICs) from trays and placing them on a PCB, and evaluate its impact on:

| Focus | Measured as |
|---|---|
| **Efficiency** | Cycle time per board and per IC |
| **Precision** | Kinematic accuracy and camera (AOI) inspection pass rate |
| **Production speed** | Boards and ICs per hour |

<br>

## 🦾 2. Types of robotic arms

| Type | Axes / structure | Typical assembly-line use | Example |
|---|---|---|---|
| **Articulated** | 6 revolute joints | Welding, painting, machine tending | ABB IRB 6700, FANUC M-20 |
| **SCARA** | 2 horizontal revolute + 1 vertical prismatic + 1 tool rotation | Fast pick-and-place, PCB and electronics assembly | Epson LS3-B401S, Yamaha YK-XG |
| **Cartesian / gantry** | 3 linear axes (x, y, z) | Dispensing, large-area handling | Gantry pick-and-place machines |
| **Delta (parallel)** | 3 parallel arms to one platform | Very fast light picking (food, pharma) | ABB IRB 360 FlexPicker |
| **Cylindrical** | Rotary base + linear lift + linear reach | Loading machines, simple transfer | Older handling robots |
| **Collaborative (cobot)** | Usually 6–7 axes, force-limited | Assembly next to workers | Universal Robots UR5 / UR10 |

**Why SCARA for this task?** A SCARA arm is rigid vertically but compliant horizontally, so it presses parts straight down with high repeatability while moving quickly in the horizontal plane. This is exactly what IC placement needs.

<br>

## 🏭 3. Manufacturing processes and assembly types

**Process types:** continuous (chemicals), batch (pharmaceuticals), mass / repetitive (electronics, automotive) and job shop (custom parts). PCB assembly is a **mass, discrete** process.

**Assembly types:**

| Type | Description |
|---|---|
| Manual | Workers place every part |
| Semi-automated | Robots do repetitive steps, workers load and inspect |
| Fixed automation | Dedicated machines for one product at very high volume |
| Programmable / flexible automation | Robots reprogrammed for different products (this project) |

**SMT (surface-mount) PCB assembly line:**

```
Solder paste printer  →  Pick-and-place robot  →  AOI inspection  →  Reflow oven
                         (this project)
```

<br>

## 🔬 4. Case study: SCARA robot in PCB assembly

The simulated cell places **2 QFP and 4 SOIC ICs** on each PCB.

| Item | Value |
|---|---|
| Robot | Epson LS3-B401S, 4-DOF SCARA |
| Arm 1 / Arm 2 | 225 mm / 175 mm → **400 mm reach** |
| J3 vertical stroke | 150 mm |
| Joint limits | J1 ±132°, J2 ±141°, J4 ±360° |
| Rated payload | 3 kg |
| End effector | Vacuum suction cup (25 mm) |

### 🦾 Robot arm model

<p align="center">
  <img src="robot/robot_render.png" width="46%" alt="Epson LS3-B401S render">
  <img src="robot/robot_exploded.png" width="52%" alt="Exploded view of the links">
</p>

The 3D model of the **Epson LS3-B401S** used in the simulation is in [`robot/`](robot):

| File | Part | Joint |
|---|---|---|
| [`LS3-B401S.stl`](robot/LS3-B401S.stl) | Complete robot (original model, mm) | – |
| [`LS3-B401S_base.stl`](robot/LS3-B401S_base.stl) | Base with J1 motor | fixed |
| [`LS3-B401S_arm1.stl`](robot/LS3-B401S_arm1.stl) | Arm 1, 225 mm | J1 (revolute) |
| [`LS3-B401S_arm2.stl`](robot/LS3-B401S_arm2.stl) | Arm 2, 175 mm | J2 (revolute) |
| [`LS3-B401S_shaft.stl`](robot/LS3-B401S_shaft.stl) | Ball-screw spline shaft | J3 (prismatic) + J4 (revolute) |
| [`LS3-B401S_duct.stl`](robot/LS3-B401S_duct.stl) | Cable duct | moves with arm 1 |

The part files are in millimetres, Z-up, with the origin on the J1 axis at the base mounting surface. GitHub shows each STL as an interactive 3D view: click a file to rotate it.

**Cell layout:** IC trays (QFP, SOIC) → PCB conveyor with stopper → overhead AOI camera → output magazine, inside a safety enclosure with a light curtain.

<p align="center">
  <img src="images/top_view.jpg" width="49%" alt="Top view">
  <img src="images/front_view.jpg" width="49%" alt="Operator view">
</p>

**Cycle for one board:** load PCB → 6 × (pick IC from tray → place IC on pad) → AOI camera check → unload PCB to magazine.

<br>

## 📐 5. Denavit–Hartenberg parameters

<p align="center"><img src="images/dh_frames.png" width="95%" alt="DH frames"></p>

All joint axes are vertical, so every twist angle $\alpha_i = 0$.

| Joint *i* | $\theta_i$ | $d_i$ (m) | $a_i$ (m) | $\alpha_i$ | Type | Range used in simulation |
|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| 1 | $\theta_1^*$ | $d_1 = 0.1445$ | 0.225 | 0 | Revolute | −116.0° to 33.8° |
| 2 | $\theta_2^*$ | 0 | 0.175 | 0 | Revolute | 0° to 120.0° |
| 3 | 0 | $-d_3^*$ | 0 | 0 | Prismatic | 0 to 99.5 mm |
| 4 | $\theta_4^*$ | $-d_4 = -0.025$ | 0 | 0 | Revolute | −135.8° to 109.2° |

\* joint variable. $d_3$ is negative because the shaft moves **down**; $d_4$ is the suction tool length.

<details>
<summary><b>Show transformation matrices</b></summary>

General DH form with $\alpha_i = 0$:

$$
{}^{i-1}T_i =
\begin{bmatrix}
\cos\theta_i & -\sin\theta_i & 0 & a_i\cos\theta_i \\
\sin\theta_i & \cos\theta_i & 0 & a_i\sin\theta_i \\
0 & 0 & 1 & d_i \\
0 & 0 & 0 & 1
\end{bmatrix}
$$

$$
{}^{0}T_4 = {}^{0}T_1\,{}^{1}T_2\,{}^{2}T_3\,{}^{3}T_4 =
\begin{bmatrix}
c_{124} & -s_{124} & 0 & a_1c_1 + a_2c_{12} \\
s_{124} & c_{124} & 0 & a_1s_1 + a_2s_{12} \\
0 & 0 & 1 & d_1 - d_3 - d_4 \\
0 & 0 & 0 & 1
\end{bmatrix}
$$

where $c_{12} = \cos(\theta_1+\theta_2)$ and $c_{124} = \cos(\theta_1+\theta_2+\theta_4)$.

</details>

<br>

## ➡️ 6. Forward kinematics

$$x = a_1\cos\theta_1 + a_2\cos(\theta_1+\theta_2) \qquad y = a_1\sin\theta_1 + a_2\sin(\theta_1+\theta_2)$$

$$z = d_1 - d_3 - d_4 \qquad \varphi = \theta_1 + \theta_2 + \theta_4$$

**Worked example** (simulation data, t = 9.62 s, first QFP placed): $\theta_1 = -34.30°$, $\theta_2 = 92.53°$, $d_3 = 56.1$ mm, $\theta_4 = -58.24°$

| | Calculation | Result | CoppeliaSim |
|---|---|:-:|:-:|
| x | 225 cos(−34.30°) + 175 cos(58.24°) = 185.88 + 92.12 | **278.0 mm** | 278.0 mm |
| y | 225 sin(−34.30°) + 175 sin(58.24°) = −126.79 + 148.79 | **22.0 mm** | 22.0 mm |
| z | 144.5 − 56.1 − 25 | **63.4 mm** | 63.4 mm |
| φ | −34.30° + 92.53° − 58.24° | **0.00°** | 0.00° |

Over all **6,769 samples**, the largest difference between the FK equations and the simulated tool position is **0.008 mm**.

<br>

## ⬅️ 7. Inverse kinematics

$$c_2 = \frac{x^2 + y^2 - a_1^2 - a_2^2}{2a_1a_2}, \qquad \theta_2 = \mathrm{atan2}\left(\pm\sqrt{1-c_2^2},\quad c_2\right)$$

$$\theta_1 = \mathrm{atan2}\big((a_1+a_2c_2) y - a_2 s_2 x,\quad (a_1+a_2c_2) x + a_2 s_2 y\big)$$

$$d_3 = d_1 - d_4 - z \qquad \theta_4 = \varphi - (\theta_1 + \theta_2)$$

**Worked example:** QFP pad target $(x, y, z) = (278.0, 22.0, 63.4)$ mm, $\varphi = 0°$

| Step | Value |
|---|---|
| $c_2 = (77768 - 81250) / 78750$ | −0.04422 |
| $s_2 = +\sqrt{1 - c_2^2}$ | 0.99902 |
| $\theta_2$ | **92.53°** |
| $\theta_1$ | **−34.30°** |
| $d_3 = 144.5 - 25 - 63.4$ | **56.1 mm** |
| $\theta_4 = 0 - (−34.30 + 92.53)$ | **−58.24°** |
| Other elbow solution ($s_2 < 0$) | θ1 = 43.35°, θ2 = −92.53° (not used) |

The controller chooses the elbow solution **closest to the current pose**, so the arm never flips. The simulator used exactly the values above.

<br>

## 🖥️ 8. Simulation

### Software choice

| Option | Notes |
|---|---|
| ROS 2 + MATLAB | Powerful, but needs ROS setup and toolboxes |
| Webots | Good robot library, physics-focused |
| ROS + Gazebo | Industry standard, but Linux / ROS knowledge needed |
| **CoppeliaSim** ✔ | Built-in Lua scripting, vision sensors, easy CAD import; runs on Windows |

### Model and controller
- Robot geometry from the **LS3-B401S STL model**, split into base, arm 1, arm 2, shaft and cable duct, and joined by 4 joints.
- **Analytic IK** (Section 7) with smooth minimum-jerk joint trajectories.
- PCB conveyor with stopper, QFP and SOIC trays with auto refill, vacuum gripper, AOI camera and output magazine.
- Data logged every 20 ms to `data/joint_log.csv`.

### Simulation videos

🎬 Full recordings: [`videos/scara_top_view.mp4`](videos/scara_top_view.mp4) · [`videos/scara_front_view.mp4`](videos/scara_front_view.mp4) (front view recorded at 200 % speed)

<br>

## 📊 9. Results: efficiency, precision and production speed

Run: **4 boards, 24 ICs, 135.4 s** of simulated time at 100 % speed.

| Metric | Result |
|---|---|
| Average board cycle (first pick → AOI end) | **25.24 s** |
| Average time per IC (pick + place) | **3.84 s** |
| Average board period (incl. conveyor) | 33.21 s |
| Throughput | **≈ 108 boards/h · ≈ 651 ICs/h** |
| AOI pass rate | **100 %** (4 / 4 boards passed) |
| Max FK error vs simulation | **0.008 mm** |
| Max J3 stroke used | 99.5 mm of 150 mm |

<p align="center"><img src="images/cycle_time.png" width="70%" alt="Cycle time"></p>

<p align="center"><img src="images/joint_angles.png" width="95%" alt="Joint angles"></p>

<p align="center"><img src="images/j3_stroke.png" width="95%" alt="J3 stroke"></p>

<p align="center"><img src="images/tcp_path.png" width="480" alt="Tool path"></p>

**Discussion**
- **Efficiency:** every board took 24.3–26.0 s (less than 2 s variation), so the cycle is steady and predictable. Picking is the slowest step (QFP 2.30 s, SOIC 2.10 s) because the shaft must go down about 100 mm to the tray.
- **Precision:** the DH/FK model matches the simulated robot to within 0.008 mm and all 4 boards passed the camera inspection. SOIC chips were rotated 90° by J4 before placing.
- **Production speed:** about 650 ICs per hour from one robot, running continuously without breaks or fatigue.

<br>

## ⚖️ 10. Advantages, disadvantages and other issues

| Advantages | Disadvantages |
|---|---|
| High speed and constant cycle time | High initial cost (robot, tooling, safety) |
| Repeatable, precise placement | Limited reach and payload (400 mm, 3 kg) |
| Runs 24/7 without fatigue | Needs programming and skilled maintenance |
| Built-in inspection improves quality | Less flexible than humans for unusual tasks |
| Removes workers from repetitive work | Downtime stops the whole line |

**Other issues related to automation**
- **Safety:** robot cells need guarding and light curtains (ISO 10218-1/-2); cobots follow ISO/TS 15066.
- **Workforce:** routine jobs are reduced, while demand grows for technicians and programmers.
- **ESD protection:** ICs can be damaged by static, so the area needs ESD mats and grounding.
- **Simulation vs reality:** the simulation is ideal (no friction, backlash, vibration or sensor noise), so a real robot will have larger errors and slightly longer cycles. It should be validated on hardware.

<br>

## ✅ 11. Conclusion

A 4-DOF Epson LS3-B401S SCARA robot was modelled with DH parameters, solved with forward and inverse kinematics, and simulated in CoppeliaSim performing IC pick-and-place for PCB assembly. The hand-calculated kinematics match the simulation to within 0.008 mm. The cell assembled each board in about 25 s (≈ 108 boards/h, ≈ 651 ICs/h) with 100 % inspection pass. This shows how robot arms improve **efficiency, precision and production speed** in assembly lines, while cost, safety and flexibility still need careful planning.

---


## 📚 References

1. ROS 2 Documentation, *Installation (Webots) on Windows*. https://docs.ros.org/en/humble/Tutorials/Advanced/Simulators/Webots/Installation-Windows.html
2. MathWorks, *Get Started with ROS 2*. https://www.mathworks.com/help/ros/ug/get-started-with-ros-2.html
3. Cyberbotics, *Webots robot simulator*. https://cyberbotics.com/
4. Coppelia Robotics, *CoppeliaSim*. https://www.coppeliarobotics.com/
5. C. Urrea and P. Sari, "Symmetry-Driven Fault-Tolerant Synchronization in Multi-Robot Systems: Comparative Simulation of Adaptive Neural and Classical Controllers," *Symmetry*, vol. 17, 591, 2025. https://doi.org/10.3390/sym17040591
6. Seiko Epson, *LS-B Series SCARA Robots* (LS3-B401S specifications).

<br>

## 👥 Team

**Group 2:** Implementation of Robot Arm Simulation in Assembly Lines.

<p align="center"><sub>Built with CoppeliaSim · Lua · Python (data analysis)</sub></p>
