# PROJECT-AUTOMATION

## Implementation of Robot Arm Simulation in Assembly Lines

### Automated IC Pick-and-Place for PCB Assembly

### Interactive 3D website

The project website is provided in [index.html](https://github.com/aimannaff/PROJECT-AUTOMATION/blob/main/index.html). It includes the 3D SCARA viewer, robot-motion replay, playback controls, manual joint sliders, workcell layout, videos and project results.

**Quick links**
- [Open the project repository](https://github.com/aimannaff/PROJECT-AUTOMATION)
- [Open the website file (index.html)](https://github.com/aimannaff/PROJECT-AUTOMATION/blob/main/index.html)
- [Open GitHub Pages settings directly](https://github.com/aimannaff/PROJECT-AUTOMATION/settings/pages)
- [Open the published website](https://aimannaff.github.io/PROJECT-AUTOMATION/)

**To publish the website**
1. Click [GitHub Pages settings](https://github.com/aimannaff/PROJECT-AUTOMATION/settings/pages). Sign in to GitHub if asked.
2. In **Build and deployment**, set **Source** to **Deploy from a branch**.
3. Under **Branch**, select **main** and folder **/(root)**.
4. Click **Save**.
5. Wait for GitHub Pages to finish publishing, then open the [project website](https://aimannaff.github.io/PROJECT-AUTOMATION/).

You need permission to change the repository settings. If the settings page says you do not have access, ask the repository owner to enable GitHub Pages.

The 3D viewer uses robot meshes and recorded joint-motion data from this repository. It is a browser-based replay, not a live connection to CoppeliaSim or a physical robot.

This project uses an **Epson LS3-B401S SCARA robot** in **CoppeliaSim**. The robot picks integrated circuit (IC) components from trays and places them on a printed circuit board (PCB).

<p align="center"><img src="images/banner.png" width="100%" alt="Project banner"></p>

## Declaration of AI Assistance

Claude AI and ChatGPT were used as support tools for this assignment. They helped with research, explanations, coding guidance, simulation troubleshooting and report writing. The student is responsible for checking the work and understanding the information submitted.

---

## 1. Robot arm type and name

The robot used in this project is the **Epson LS3-B401S SCARA robot**. SCARA means *Selective Compliance Assembly Robot Arm*.

It has four degrees of freedom (4-DOF):

| Joint | Type | Function |
|---|---|---|
| J1 | Revolute | Rotates the first arm around the base |
| J2 | Revolute | Moves the second arm left and right |
| J3 | Prismatic | Moves the tool up and down |
| J4 | Revolute | Rotates the end effector |

A SCARA robot is suitable for pick-and-place work because it can move quickly in the horizontal direction and move vertically to pick up or place components.

### Other common robot arm types

| Robot type | Common use |
|---|---|
| Articulated | Welding, painting and machine handling |
| SCARA | Electronics assembly and pick-and-place |
| Cartesian | Moving parts along X, Y and Z axes |
| Delta | Fast picking of small and light products |
| Cylindrical | Loading and transferring materials |

### Robot model

<p align="center">
  <img src="robot/robot_render.png" width="46%" alt="Epson LS3-B401S robot">
  <img src="robot/robot_exploded.png" width="52%" alt="Robot parts">
</p>

The robot model and its separated parts are stored in the `robot/` folder.

| Part file | Description |
|---|---|
| `LS3-B401S.stl` | Complete robot |
| `LS3-B401S_base.stl` | Base |
| `LS3-B401S_arm1.stl` | First arm |
| `LS3-B401S_arm2.stl` | Second arm |
| `LS3-B401S_shaft.stl` | Vertical shaft |
| `LS3-B401S_duct.stl` | Cable duct |

The link dimensions used in this simulation are 225 mm for Arm 1 and 175 mm for Arm 2. The total horizontal reach used in the model is 400 mm. The rated payload is 3 kg.

## 2. Case study: IC pick-and-place for PCB assembly

The case study is an electronics assembly line. The robot is used to pick IC components from trays and place them at the correct positions on a PCB.

The simulation uses:
- Two QFP chips and four SOIC chips on each PCB.
- A vacuum suction cup to pick up the chips.
- A conveyor to move the PCB.
- An AOI camera to check the board after placement.

### Assembly cell

<p align="center">
  <img src="images/top_view.jpg" width="49%" alt="Top view of the assembly cell">
  <img src="images/front_view.jpg" width="49%" alt="Front view of the assembly cell">
</p>

### Pick-and-place sequence

1. The PCB moves along the conveyor and stops at the work area.
2. The robot moves to the tray and lowers the suction cup.
3. The suction cup picks up one IC.
4. The robot lifts the IC and moves to the PCB.
5. The robot places the IC at the required position and releases it.
6. The robot repeats the steps for the remaining five ICs.
7. The camera checks the PCB.
8. The completed PCB moves to the output area.

The simulation views are shown below.

<table align="center">
  <tr>
    <td align="center"><b>Top view</b></td>
    <td align="center"><b>Front view</b></td>
  </tr>
  <tr>
    <td><img src="images/demo_top_view.gif" width="420" alt="Top view simulation"></td>
    <td><img src="images/demo_front_view.gif" width="420" alt="Front view simulation"></td>
  </tr>
</table>

## 3. Manufacturing process and assembly type

PCB production is a **discrete manufacturing process** because separate parts are assembled to make a finished product. It is also commonly produced in large quantities, so it is related to **mass production**.

The PCB assembly process used as a reference is:

~~~text
Solder paste printing
        ↓
IC pick-and-place
        ↓
AOI inspection
        ↓
Reflow soldering
~~~

The robot in this project performs the pick-and-place stage.

The assembly method is **programmable automation**. The robot follows a programmed sequence, and its positions can be changed when the PCB layout or component positions are changed.

## 4. Denavit–Hartenberg (DH) parameters

The Denavit–Hartenberg (DH) method is used to describe the links and joints of a robot arm. It uses four parameters:

- **θ (theta):** angle of a revolute joint.
- **d:** distance along the joint axis.
- **a:** length between joint axes.
- **α (alpha):** angle between joint axes.

The DH coordinate frames used for this SCARA model are shown below.

<p align="center"><img src="images/dh_frames.png" width="95%" alt="DH coordinate frames"></p>

For this model, the Z-axes are chosen in the same direction, so the twist angles are zero. This is the frame convention used for the calculations and the CoppeliaSim controller in this project.

### DH parameter table

The dimensions below are the values used in the project model. The downward movement of J3 is represented by a negative displacement.

| Joint | θᵢ | dᵢ (m) | aᵢ (m) | αᵢ |
|---|---|---:|---:|---:|
| 1 | θ₁ | 0.1445 | 0.225 | 0° |
| 2 | θ₂ | 0 | 0.175 | 0° |
| 3 | 0 | −q₃ | 0 | 0° |
| 4 | θ₄ | −0.025 | 0 | 0° |

Here, q₃ is the downward movement of the vertical shaft, and 0.025 m is the distance from the last joint to the suction tool tip.

The lecture notes show that the DH transformation matrix is used to connect one coordinate frame to the next. For the frame convention used here, where α = 0°, it becomes:

$$
{}^{i-1}T_i =
\begin{bmatrix}
\cos\theta_i & -\sin\theta_i & 0 & a_i\cos\theta_i \\
\sin\theta_i & \cos\theta_i & 0 & a_i\sin\theta_i \\
0 & 0 & 1 & d_i \\
0 & 0 & 0 & 1
\end{bmatrix}
$$

The complete transformation is found by multiplying the four joint transformations:

$$
{}^{0}T_4 = {}^{0}T_1\,{}^{1}T_2\,{}^{2}T_3\,{}^{3}T_4
$$

The DH frame assignment can be different depending on the direction chosen for each coordinate axis. The important point is to use one frame convention consistently for the table, equations and robot model.

## 5. Forward kinematics

Forward kinematics calculates the position of the robot tool from the joint values.

For this SCARA robot, the tool position relative to the robot base is:

$$
x = a_1\cos\theta_1 + a_2\cos(\theta_1+\theta_2)
$$

$$
y = a_1\sin\theta_1 + a_2\sin(\theta_1+\theta_2)
$$

$$
z = d_1 - q_3 - 0.025
$$

The tool orientation is:

$$
\phi = \theta_1+\theta_2+\theta_4
$$

### Example calculation

One example from the simulation is the first QFP placement:

| Joint value | Value |
|---|---:|
| θ₁ | −34.30° |
| θ₂ | 92.53° |
| q₃ | 56.1 mm |
| θ₄ | −58.24° |

Using a₁ = 225 mm and a₂ = 175 mm:

$$
x = 225\cos(-34.30^\circ)+175\cos(58.23^\circ)
$$

$$
x \approx 278.0\text{ mm}
$$

$$
y = 225\sin(-34.30^\circ)+175\sin(58.23^\circ)
$$

$$
y \approx 22.0\text{ mm}
$$

$$
z = 144.5-56.1-25 = 63.4\text{ mm}
$$

The calculated tool position is approximately **(278.0, 22.0, 63.4) mm** relative to the robot base.

## 6. Inverse kinematics

Inverse kinematics calculates the joint values needed to move the tool to a given position.

For the two horizontal links:

$$
c_2 = \frac{x^2+y^2-a_1^2-a_2^2}{2a_1a_2}
$$

$$
s_2 = \pm\sqrt{1-c_2^2}
\qquad
\theta_2 = \mathrm{atan2}(s_2,c_2)
$$

$$
\theta_1 =
\mathrm{atan2}(y,x) -
\mathrm{atan2}(a_2s_2,a_1+a_2c_2)
$$

The vertical and tool rotation values are:

$$
q_3 = d_1-z-0.025
\qquad
\theta_4 = \phi-(\theta_1+\theta_2)
$$

### Example result

For the target position (278.0, 22.0, 63.4) mm and tool orientation φ = 0°:

| Step | Result |
|---|---:|
| c₂ | −0.04422 |
| s₂ (positive solution) | 0.99902 |
| θ₂ | 92.53° |
| θ₁ | −34.30° |
| q₃ = 144.5 − 63.4 − 25 | 56.1 mm |
| θ₄ = 0 − (−34.30 + 92.53) | −58.23° (approximately −58.24° in the log) |

There can be more than one solution for the two rotating joints. The controller selects a solution that is closest to the robot's current position and is within the joint limits.

## 7. CoppeliaSim simulation

CoppeliaSim was used to build and run the robot assembly cell. The simulation includes the SCARA robot, joints, suction tool, IC trays, PCB conveyor and AOI camera.

The controller uses inverse kinematics to find the joint positions. It then moves the joints through a smooth sequence to pick and place each IC.

### Simulation files

The repository contains:
- `simulation/PCB_SCARA_LS3B401S.zip` – the prepared CoppeliaSim scene.
- `simulation/scripts/` – Lua scripts used to build the cell and control the robot.
- `simulation/meshes/` – mesh data for the robot parts.

To run the prepared scene:

1. Download and extract `simulation/PCB_SCARA_LS3B401S.zip`.
2. Open CoppeliaSim.
3. Select **File → Open scene**.
4. Open `PCB_SCARA_LS3B401S.ttt`.
5. Press **Start simulation**.

[Open the simulation folder](simulation/)

### Simulation videos

- [Top-view video](videos/scara_top_view.mp4)
- [Front-view video](videos/scara_front_view.mp4)

## 8. Results: efficiency, precision and production speed

The results below are from the project simulation data. They are simulation results, not measurements from a real factory robot.

### Main results

| Measurement | Result |
|---|---:|
| Average time from first pick to end of AOI check | 25.24 s per board |
| Average pick-and-place time | 3.84 s per IC |
| Average board period including conveyor movement | 33.21 s |
| Estimated production rate | About 108 boards/hour |
| Estimated IC production rate | About 651 ICs/hour |
| Maximum FK position difference from simulation log | 0.008 mm |
| AOI check recorded in the simulation run | 4 out of 4 boards passed |

### Results charts

<p align="center"><img src="images/cycle_time.png" width="70%" alt="Cycle time chart"></p>

<p align="center"><img src="images/joint_angles.png" width="95%" alt="Joint angles chart"></p>

<p align="center"><img src="images/j3_stroke.png" width="95%" alt="J3 stroke chart"></p>

<p align="center"><img src="images/tcp_path.png" width="480" alt="Tool path chart"></p>

### Discussion

**Efficiency:** The robot repeats the same pick-and-place steps for each IC. The average time from the first pick until the end of the AOI check was 25.24 seconds per board.

**Precision:** The forward kinematics position was compared with the position recorded in the simulation log. The maximum difference was about 0.008 mm. The AOI camera check also recorded a pass result for the four simulated boards. This camera result is only a simulation check.

**Production speed:** The average board period, including conveyor movement, was 33.21 seconds. This gives an estimated production rate of about 108 boards per hour. Since each board has six ICs, the estimated rate is about 651 ICs per hour.

## 9. Advantages, disadvantages and other issues

| Advantages | Disadvantages |
|---|---|
| Can place components quickly | High initial cost |
| Repeats the same movement consistently | Limited reach and payload |
| Reduces repetitive manual work | Needs programming and maintenance |
| Can work for long periods | A breakdown can stop the process |
| Helps improve production output | Less flexible for unusual parts or tasks |

Other points to consider:
- **Safety:** A real robot cell needs proper guarding and safety devices.
- **ESD protection:** ICs are sensitive to static electricity, so grounding and ESD protection are important.
- **Maintenance:** The robot, gripper and sensors need regular checking.
- **Workers:** Staff need training to operate and maintain the automated system.
- **Simulation limits:** The CoppeliaSim model does not fully include real friction, backlash, vibration or sensor errors. The result should be checked on a real robot before industrial use.

## 10. Conclusion

This project shows how an Epson LS3-B401S SCARA robot can be used for IC pick-and-place in PCB assembly. The robot type, manufacturing process and application were explained. DH parameters were assigned, and forward and inverse kinematics were used to calculate the robot tool position and joint values.

The CoppeliaSim scene demonstrates the robot picking ICs from trays and placing them on a PCB. The simulation results show a board period of about 33.21 seconds and an estimated production rate of about 108 boards per hour. The maximum difference between the forward kinematics calculation and the simulation log was about 0.008 mm.

Overall, the robot can help improve efficiency, placement consistency and production speed. However, cost, safety, maintenance and real-world testing should also be considered.

---

## References

1. KKMM4833 Manufacturing Automation, *Topic 6: Robotic Arm Position Analysis*, lecture slides.
2. KKMM4833 Manufacturing Automation, *Topic 7-1: Introduction to Robot Arm Kinematics*, lecture slides.
3. KKMM4833 Manufacturing Automation, *Topic 8-1b: Forward Kinematics*, lecture slides.
4. KKMM4833 Manufacturing Automation, *Topic 8-2: Denavit–Hartenberg Algorithms*, lecture slides.
5. KKMM4833 Manufacturing Automation, *Topic 8-5: Example of Robot Kinematics*, lecture slides.
6. Coppelia Robotics, *CoppeliaSim*. https://www.coppeliarobotics.com/
7. Seiko Epson, *LS-B Series SCARA Robots*. https://global.epson.com/products/robots/
8. C. Urrea and P. Sari, "Symmetry-Driven Fault-Tolerant Synchronization in Multi-Robot Systems: Comparative Simulation of Adaptive Neural and Classical Controllers," *Symmetry*, vol. 17, 591, 2025. https://doi.org/10.3390/sym17040591

*Note: Reference 8 studies synchronization between two SCARA robots in MATLAB/Simulink. This project is a separate, single-robot PCB pick-and-place simulation in CoppeliaSim.*
