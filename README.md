# PROJECT-AUTOMATION

## Declaration of AI Assistance

This assignment was completed with help from **Claude AI and ChatGPT**. They were used as support tools for research, explanations, coding, CoppeliaSim simulation, troubleshooting and report preparation. The student is responsible for checking the information and understanding the work submitted.

---

## Implementation of Robot Arm Simulation in Assembly Lines

This project uses an **Epson LS3-B401S SCARA robot** in **CoppeliaSim**. The robot picks integrated circuit (IC) components from trays and places them onto a printed circuit board (PCB).

[![Project banner](images/banner.png)](images/banner.png)

The simulation represents a surface-mount technology (SMT) assembly line. It uses QFP and SOIC chips, trays, a PCB conveyor and a camera to check the completed board.

<table align="center">
  <tr>
    <td align="center"><b>Top view</b></td>
    <td align="center"><b>Operator view (200% speed)</b></td>
  </tr>
  <tr>
    <td><img src="images/demo_top_view.gif" width="420" alt="Top view demo"></td>
    <td><img src="images/demo_front_view.gif" width="420" alt="Front view demo"></td>
  </tr>
</table>

### Main simulation results

| Measurement | Result |
|---|---:|
| Time for one board (6 ICs) | 25.24 s |
| Time for one IC | 3.84 s |
| Estimated production | About 108 boards/hour |
| Maximum FK difference from simulation | 0.008 mm |
| AOI inspection result | 100% pass |

## Contents

1. Installation
2. Project folder structure
3. Introduction
4. Types of robotic arms
5. Manufacturing process and assembly types
6. Case study
7. Denavit–Hartenberg (DH) parameters
8. Forward kinematics
9. Inverse kinematics
10. CoppeliaSim simulation
11. Results
12. Advantages, disadvantages and other issues
13. Conclusion
14. References

---

## 1. Installation

The project uses [CoppeliaSim Edu 4.10](https://www.coppeliarobotics.com/).

### Windows

1. Install [Git for Windows](https://git-scm.com/download/win).
2. Open Git Bash and enter:

~~~bash
mkdir robotics && cd robotics
git clone https://github.com/aimannaff/PROJECT-AUTOMATION.git
cd PROJECT-AUTOMATION
~~~

3. Extract `simulation/PCB_SCARA_LS3B401S.zip`. It contains the CoppeliaSim scene.
4. Open CoppeliaSim.
5. Select **File → Open scene** and open `simulation/PCB_SCARA_LS3B401S.ttt`.
6. Press **Start simulation**.

### Linux

~~~bash
mkdir -p ~/robotics && cd ~/robotics
git clone https://github.com/aimannaff/PROJECT-AUTOMATION.git
cd PROJECT-AUTOMATION
unzip simulation/PCB_SCARA_LS3B401S.zip -d simulation
./coppeliaSim.sh "$(pwd)/simulation/PCB_SCARA_LS3B401S.ttt"
~~~

During the simulation, the controller records the joint angles, tool position and robot state every 20 ms in a CSV file.

## 2. Project folder structure

The repository is arranged into these folders:

~~~text
PROJECT-AUTOMATION
├── README.md
├── robot/                       Robot 3D model and renders
├── images/                      Project pictures, diagrams and charts
├── videos/                      Simulation videos
├── data/
│   ├── joint_log.csv             Simulation data
│   ├── data_scara.xlsx            Data analysis and charts
│   └── pick_place_poses.csv       Robot joint values for pick and place
└── simulation/
    ├── PCB_SCARA_LS3B401S.zip    CoppeliaSim scene
    ├── scripts/                  Lua scripts
    ├── meshes/                   Robot link meshes
    └── signs/                    Sign images
~~~

## 3. Introduction

Robots are often used in electronics manufacturing because they can place small components quickly and repeatedly. Manual placement can take more time and may cause mistakes when many components need to be placed.

The aim of this project is to simulate an Epson LS3-B401S SCARA robot picking IC components from trays and placing them onto a PCB.

The project looks at three main points:

| Focus | What is measured |
|---|---|
| Efficiency | Time needed to complete one board and one IC |
| Precision | Difference between the calculated and simulated robot position |
| Production speed | Number of boards and ICs completed in one hour |

## 4. Types of robotic arms

There are different types of robots used in manufacturing.

| Robot type | Main movement | Common use |
|---|---|---|
| Articulated | Several rotating joints | Welding, painting and machine handling |
| SCARA | Two horizontal rotating joints, one vertical linear joint and one tool rotation | Pick-and-place and electronics assembly |
| Cartesian / gantry | Linear movement in X, Y and Z | Moving parts over a large area |
| Delta | Parallel arms connected to one moving platform | Fast handling of light products |
| Cylindrical | Rotating base and linear movement | Loading and transferring parts |
| Collaborative robot (cobot) | Usually 6 or 7 joints, designed to work near people | Assembly and handling tasks |

### Why was a SCARA robot selected?

A SCARA robot can move quickly in the horizontal direction and move vertically to pick up or place a component. This makes it suitable for placing IC components onto a PCB.

## 5. Manufacturing process and assembly types

Manufacturing processes can be divided into several types:

- **Continuous production:** Products or materials are made continuously.
- **Batch production:** Products are made in groups.
- **Mass production:** Large quantities of the same product are made.
- **Job shop production:** Different products are made based on specific orders.

PCB assembly is a type of mass production because many boards can be assembled using a similar process.

### Types of assembly

| Type | Explanation |
|---|---|
| Manual assembly | Workers place the components by hand. |
| Semi-automated assembly | Machines or robots help workers with some tasks. |
| Fixed automation | Equipment is designed for a specific product or task. |
| Programmable automation | The equipment can be reprogrammed for different tasks. |

### PCB assembly process

The main steps in a typical SMT line are:

~~~text
Solder paste printing
        ↓
Pick-and-place robot
        ↓
AOI inspection
        ↓
Reflow oven
~~~

This project focuses on the pick-and-place stage.

## 6. Case study: SCARA robot in PCB assembly

The project uses an Epson LS3-B401S SCARA robot to place six IC components on each PCB: two QFP chips and four SOIC chips.

### Robot specifications used in the project

| Item | Value |
|---|---|
| Robot | Epson LS3-B401S |
| Robot type | 4-DOF SCARA |
| Arm 1 length | 225 mm |
| Arm 2 length | 175 mm |
| Total reach used | 400 mm |
| J3 vertical stroke | 150 mm |
| Joint limits | J1 ±132°, J2 ±141°, J4 ±360° |
| Rated payload | 3 kg |
| End effector | 25 mm vacuum suction cup |

### Robot model

<p align="center">
  <img src="robot/robot_render.png" width="46%" alt="Epson LS3-B401S render">
  <img src="robot/robot_exploded.png" width="52%" alt="Exploded view of the links">
</p>

The robot model files are stored in the `robot/` folder.

| File | Part |
|---|---|
| `LS3-B401S.stl` | Complete robot model |
| `LS3-B401S_base.stl` | Robot base |
| `LS3-B401S_arm1.stl` | First arm, 225 mm |
| `LS3-B401S_arm2.stl` | Second arm, 175 mm |
| `LS3-B401S_shaft.stl` | Vertical shaft |
| `LS3-B401S_duct.stl` | Cable duct |

The model dimensions are in millimetres. The parts are arranged with the Z-axis pointing upwards and the origin at the J1 axis on the base mounting surface.

### Layout of the assembly cell

The cell contains IC trays, a PCB conveyor, a stopper, an overhead AOI camera, an output magazine and a safety enclosure.

<p align="center">
  <img src="images/top_view.jpg" width="49%" alt="Top view">
  <img src="images/front_view.jpg" width="49%" alt="Operator view">
</p>

### Pick-and-place steps

1. A PCB moves along the conveyor.
2. The robot moves to the IC tray.
3. The vacuum gripper picks up an IC.
4. The robot moves the IC to the PCB.
5. The robot places the IC in the correct position.
6. The robot repeats the process until all six ICs are placed.
7. The AOI camera checks the PCB.
8. The completed PCB moves to the output magazine.

## 7. Denavit–Hartenberg (DH) parameters

The DH method is used to describe the position and movement of each robot joint. It uses four parameters: θ, d, a and α.

The DH frame diagram used in this project is shown below.

<p align="center"><img src="images/dh_frames.png" width="95%" alt="DH frames"></p>

In this model, all joint axes are vertical, so the twist angle α is zero for every joint.

| Joint | θ | d (m) | a (m) | α | Joint type | Range used in simulation |
|:-:|:-:|:-:|:-:|:-:|---|---|
| 1 | θ₁* | d₁ = 0.1445 | 0.225 | 0 | Revolute | −116.0° to 33.8° |
| 2 | θ₂* | 0 | 0.175 | 0 | Revolute | 0° to 120.0° |
| 3 | 0 | −d₃* | 0 | 0 | Prismatic | 0 to 99.5 mm |
| 4 | θ₄* | −d₄ = −0.025 | 0 | 0 | Revolute | −135.8° to 109.2° |

*The starred values are joint variables. The d₃ value is negative because the shaft moves downwards. The d₄ value represents the suction tool length.*

<details>
<summary><b>Show transformation matrices</b></summary>

The general DH transformation matrix when α = 0 is:

$$
{}^{i-1}T_i =
\begin{bmatrix}
\cos\theta_i & -\sin\theta_i & 0 & a_i\cos\theta_i \\
\sin\theta_i & \cos\theta_i & 0 & a_i\sin\theta_i \\
0 & 0 & 1 & d_i \\
0 & 0 & 0 & 1
\end{bmatrix}
$$

The complete transformation matrix is:

$$
{}^{0}T_4 = {}^{0}T_1\,{}^{1}T_2\,{}^{2}T_3\,{}^{3}T_4 =
\begin{bmatrix}
c_{124} & -s_{124} & 0 & a_1c_1 + a_2c_{12} \\
s_{124} & c_{124} & 0 & a_1s_1 + a_2s_{12} \\
0 & 0 & 1 & d_1 - d_3 - d_4 \\
0 & 0 & 0 & 1
\end{bmatrix}
$$

where:

- $c_{12} = \cos(\theta_1+\theta_2)$
- $c_{124} = \cos(\theta_1+\theta_2+\theta_4)$

</details>

## 8. Forward kinematics

Forward kinematics is used to calculate the robot tool position from the joint values.

The equations used in this project are:

$$
x = a_1\cos\theta_1 + a_2\cos(\theta_1+\theta_2)
$$

$$
y = a_1\sin\theta_1 + a_2\sin(\theta_1+\theta_2)
$$

$$
z = d_1 - d_3 - d_4
\qquad
\varphi = \theta_1 + \theta_2 + \theta_4
$$

### Example calculation

The following values are taken from the simulation at t = 9.62 s, when the first QFP chip was placed:

- θ₁ = −34.30°
- θ₂ = 92.53°
- d₃ = 56.1 mm
- θ₄ = −58.24°

| Position | Calculation | Result | CoppeliaSim |
|---|---|---:|---:|
| x | 225 cos(−34.30°) + 175 cos(58.24°) | 278.0 mm | 278.0 mm |
| y | 225 sin(−34.30°) + 175 sin(58.24°) | 22.0 mm | 22.0 mm |
| z | 144.5 − 56.1 − 25 | 63.4 mm | 63.4 mm |
| φ | −34.30° + 92.53° − 58.24° | 0.00° | 0.00° |

For all 6,769 simulation samples, the largest difference between the forward kinematics calculation and the simulated tool position was 0.008 mm.

## 9. Inverse kinematics

Inverse kinematics is used to calculate the joint values needed to move the robot tool to a target position.

The equations used are:

$$
c_2 = \frac{x^2 + y^2 - a_1^2 - a_2^2}{2a_1a_2},
\qquad
\theta_2 = \mathrm{atan2}\left(\pm\sqrt{1-c_2^2},\quad c_2\right)
$$

$$
\theta_1 = \mathrm{atan2}\big((a_1+a_2c_2)y-a_2s_2x,\quad (a_1+a_2c_2)x+a_2s_2y\big)
$$

$$
d_3 = d_1 - d_4 - z
\qquad
\theta_4 = \varphi - (\theta_1 + \theta_2)
$$

### Example calculation

The target position for the QFP pad is:

- x = 278.0 mm
- y = 22.0 mm
- z = 63.4 mm
- φ = 0°

| Step | Result |
|---|---:|
| c₂ = (77768 − 81250) / 78750 | −0.04422 |
| s₂ = +√(1 − c₂²) | 0.99902 |
| θ₂ | 92.53° |
| θ₁ | −34.30° |
| d₃ = 144.5 − 25 − 63.4 | 56.1 mm |
| θ₄ = 0 − (−34.30 + 92.53) | −58.24° |
| Other elbow solution (s₂ < 0) | θ₁ = 43.35°, θ₂ = −92.53° |

The controller selects the elbow solution closest to the robot's current position. This helps prevent the arm from suddenly changing to the other elbow position.

## 10. CoppeliaSim simulation

CoppeliaSim was selected because it supports robot models, Lua scripts and vision sensors. It also allows the robot movement to be tested in a virtual environment.

### Robot model and controller

The simulation includes:

- The LS3-B401S robot model, separated into the base, arm 1, arm 2, shaft and cable duct.
- Four robot joints.
- A vacuum gripper for picking up IC components.
- QFP and SOIC component trays.
- A PCB conveyor and stopper.
- An AOI camera and an output magazine.
- A Lua controller for the robot movement and pick-and-place process.

The simulation records data every 20 ms in `data/joint_log.csv`.

### Simulation videos

The full simulation recordings are available below:

- [Top-view simulation video](videos/scara_top_view.mp4)
- [Front-view simulation video](videos/scara_front_view.mp4) (recorded at 200% speed)

## 11. Results

The simulation run included four PCBs and 24 IC components. The total simulated time was 135.4 seconds at 100% speed.

| Measurement | Result |
|---|---:|
| Average time for one board (first pick to AOI end) | 25.24 s |
| Average time for one IC (pick and place) | 3.84 s |
| Average board period, including conveyor | 33.21 s |
| Estimated production rate | About 108 boards/hour |
| Estimated IC production rate | About 651 ICs/hour |
| AOI inspection pass rate | 100% (4 out of 4 boards) |
| Maximum FK difference from simulation | 0.008 mm |
| Maximum J3 stroke used | 99.5 mm out of 150 mm |

### Result charts

<p align="center"><img src="images/cycle_time.png" width="70%" alt="Cycle time"></p>

<p align="center"><img src="images/joint_angles.png" width="95%" alt="Joint angles"></p>

<p align="center"><img src="images/j3_stroke.png" width="95%" alt="J3 stroke"></p>

<p align="center"><img src="images/tcp_path.png" width="480" alt="Tool path"></p>

### Discussion

**Efficiency:** Each board took between 24.3 and 26.0 seconds. The time difference between boards was small. Picking the ICs took the longest because the vertical shaft needed to move down to the trays.

**Precision:** The forward kinematics results were close to the CoppeliaSim tool positions, with a maximum difference of 0.008 mm. All four boards passed the simulated camera inspection. The J4 joint also rotated the SOIC chips by 90° before placement.

**Production speed:** The simulation result was about 108 boards or 651 ICs per hour. This is an estimated rate based on the simulated process.

## 12. Advantages, disadvantages and other issues

| Advantages | Disadvantages |
|---|---|
| Fast movement and consistent cycle time | High initial cost |
| Repeatable component placement | Limited reach and payload (400 mm and 3 kg) |
| Can work continuously | Needs programming and maintenance |
| Camera inspection can help check product quality | Less flexible for unusual tasks |
| Reduces repetitive manual work | A machine breakdown can stop production |

### Other issues

- **Safety:** The robot area needs suitable guarding and safety systems, such as light curtains.
- **Workers:** Automation can reduce repetitive tasks, but trained technicians and programmers are still needed.
- **ESD protection:** IC components can be damaged by static electricity. ESD mats and grounding should be used.
- **Simulation and real operation:** The simulation does not fully represent friction, backlash, vibration or sensor noise. A real robot may have larger errors and longer cycle times. Further testing on the actual robot would be needed.

## 13. Conclusion

This project demonstrates how an Epson LS3-B401S SCARA robot can be used for IC pick-and-place in PCB assembly. The robot model was studied using DH parameters, forward kinematics and inverse kinematics, and its movement was simulated in CoppeliaSim.

Based on the simulation, one board took an average of 25.24 seconds to complete, with an estimated production rate of about 108 boards per hour. The maximum difference between the forward kinematics calculation and the simulated position was 0.008 mm.

The project shows that a SCARA robot can help make PCB assembly faster and more consistent. However, cost, safety, maintenance and testing with a real robot should also be considered.

---

## 14. References

1. ROS 2 Documentation, *Installation (Webots) on Windows*. https://docs.ros.org/en/humble/Tutorials/Advanced/Simulators/Webots/Installation-Windows.html
2. MathWorks, *Get Started with ROS 2*. https://www.mathworks.com/help/ros/ug/get-started-with-ros-2.html
3. Cyberbotics, *Webots robot simulator*. https://cyberbotics.com/
4. Coppelia Robotics, *CoppeliaSim*. https://www.coppeliarobotics.com/
5. C. Urrea and P. Sari, "Symmetry-Driven Fault-Tolerant Synchronization in Multi-Robot Systems: Comparative Simulation of Adaptive Neural and Classical Controllers," *Symmetry*, vol. 17, 591, 2025. https://doi.org/10.3390/sym17040591
6. Seiko Epson, *LS-B Series SCARA Robots* (LS3-B401S specifications).

## Team

**Group 2:** Implementation of Robot Arm Simulation in Assembly Lines.
