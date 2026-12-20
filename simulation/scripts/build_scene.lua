-- =====================================================================
--  Scene builder: Epson LS3-B401S IC pick-and-place PCB assembly cell
--  Run once from the CoppeliaSim Lua console (simulation stopped):
--    dofile('C:/Users/shahq/Documents/SCARA_PCB_Project/build_scene.lua')
-- =====================================================================
sim = require('sim')
local DIR = 'C:/Users/shahq/Documents/SCARA_PCB_Project/'
local RB = {-0.25, 0.0, 0.75}          -- robot base origin (J1 axis on table top)
local TZ = 0.75                         -- table top height
local CX = RB[1] + 0.30                 -- conveyor centre line (x)
local BELT_TOP = TZ + 0.06

-- ------------------------------------------------------------- helpers
local function setPos(h, p, rel)
  rel = rel or -1
  if not pcall(sim.setObjectPosition, h, p, rel) then sim.setObjectPosition(h, rel, p) end
end
local function setOri(h, e, rel)
  rel = rel or -1
  if not pcall(sim.setObjectOrientation, h, e, rel) then sim.setObjectOrientation(h, rel, e) end
end
local function setMat(h, m)
  if not pcall(sim.setObjectMatrix, h, m, -1) then sim.setObjectMatrix(h, -1, m) end
end
local function name(h, n)
  if sim.setObjectAlias then sim.setObjectAlias(h, n) else sim.setObjectName(h, n) end
end
local function parent(h, p) sim.setObjectParent(h, p, true) end
local function hide(h) sim.setObjectInt32Param(h, sim.objintparam_visibility_layer, 256) end
local function staticShape(h)
  pcall(sim.setObjectInt32Param, h, sim.shapeintparam_static, 1)
  pcall(sim.setObjectInt32Param, h, sim.shapeintparam_respondable, 0)
end
local function color(h, c, o)
  o = o or {}
  sim.setShapeColor(h, nil, sim.colorcomponent_ambient_diffuse, c)
  sim.setShapeColor(h, nil, sim.colorcomponent_specular, o.spec or {0.2, 0.2, 0.2})
  if o.emis then sim.setShapeColor(h, nil, sim.colorcomponent_emission, o.emis) end
  if o.transp then pcall(sim.setShapeColor, h, nil, sim.colorcomponent_transparency, {o.transp}) end
end

local function prim(kind, size)
  local h
  if sim.createPrimitiveShape then
    local t = ({box = sim.primitiveshape_cuboid, cyl = sim.primitiveshape_cylinder,
                sph = sim.primitiveshape_spheroid, cone = sim.primitiveshape_cone})[kind]
    h = sim.createPrimitiveShape(t, size, 0)
  else
    local t = ({box = 0, sph = 1, cyl = 2, cone = 3})[kind]
    h = sim.createPureShape(t, 16, size, 0.1, nil)
  end
  staticShape(h)
  return h
end

-- make a shape: kind, size, pos, colour, parent, options {name, ori, spec, emis, transp}
local function S(kind, size, pos, c, par, o)
  o = o or {}
  local h = prim(kind, size)
  setPos(h, pos)
  if o.ori then setOri(h, o.ori) end
  color(h, c, o)
  if o.name then name(h, o.name) end
  if par then parent(h, par) end
  return h
end

local function loadMesh(file, off, c, par, nm, spec)
  local f = assert(io.open(file, 'r'), 'cannot open ' .. file)
  local s = f:read('*a'); f:close()
  local it = s:gmatch('%S+')
  local nv, nf = tonumber(it()), tonumber(it())
  local V, I = {}, {}
  for i = 1, nv do
    V[#V+1] = tonumber(it()) + off[1]; V[#V+1] = tonumber(it()) + off[2]; V[#V+1] = tonumber(it()) + off[3]
  end
  for i = 1, nf * 3 do I[i] = tonumber(it()) end
  local h = sim.createMeshShape(0, math.rad(32), V, I)
  staticShape(h)
  color(h, c, {spec = spec or {0.35, 0.35, 0.35}})
  name(h, nm)
  if par then parent(h, par) end
  return h
end

local function joint(kind, pos, nm, lo, range, par)
  local jt = (kind == 'rev') and sim.joint_revolute_subtype or sim.joint_prismatic_subtype
  local mode = sim.jointmode_kinematic or sim.jointmode_passive
  local h = sim.createJoint(jt, mode, 0, {0.05, 0.012})
  setPos(h, pos)
  sim.setJointInterval(h, false, {lo, range})
  name(h, nm); hide(h)
  if par then parent(h, par) end
  return h
end

-- ------------------------------------------------------------- clean old build
do
  local ok, old = pcall(sim.getObject, '/PCB_Cell')
  if not ok or not old or old < 0 then
    ok, old = pcall(sim.getObjectHandle, 'PCB_Cell@silentError')
  end
  if ok and old and old >= 0 then
    sim.removeObjects(sim.getObjectsInTree(old, sim.handle_all, 0))
  end
end

local CELL = sim.createDummy(0.02); name(CELL, 'PCB_Cell'); hide(CELL)

-- ------------------------------------------------------------- colours
local AL   = {0.74, 0.76, 0.79}
local DARK = {0.18, 0.19, 0.21}
local WHITE= {0.93, 0.93, 0.91}
local ICB  = {0.025, 0.025, 0.03}
local PIN  = {0.80, 0.80, 0.82}
local GOLD = {0.85, 0.66, 0.22}
local PCBG = {0.04, 0.36, 0.14}
local MET  = {spec = {0.7, 0.7, 0.7}}

-- ------------------------------------------------------------- workbench
local env = sim.createDummy(0.01); name(env, 'Workcell'); hide(env); parent(env, CELL)
S('box', {1.2, 0.9, 0.04}, {0, 0, TZ - 0.02}, {0.60, 0.62, 0.64}, env, {name = 'Table_Top'})
S('box', {0.92, 0.80, 0.002}, {-0.04, 0, TZ + 0.001}, {0.24, 0.31, 0.36}, env, {name = 'ESD_Mat'})
for _, sx in ipairs({-1, 1}) do
  for _, sy in ipairs({-1, 1}) do
    S('box', {0.06, 0.06, TZ - 0.04}, {sx * 0.55, sy * 0.40, (TZ - 0.04) / 2}, DARK, env)
    S('box', {0.08, 0.08, 0.01}, {sx * 0.55, sy * 0.40, 0.005}, {0.1, 0.1, 0.1}, env)
  end
end
S('box', {1.12, 0.84, 0.02}, {0, 0, 0.16}, {0.35, 0.37, 0.4}, env, {name = 'Table_Shelf'})
-- robot controller (RC90 style) on the shelf
S('box', {0.42, 0.35, 0.15}, {-0.25, 0.18, 0.245}, {0.92, 0.92, 0.9}, env, {name = 'Robot_Controller'})
S('box', {0.004, 0.33, 0.13}, {-0.038, 0.18, 0.245}, {0.15, 0.25, 0.45}, env)
S('cyl', {0.012, 0.012, 0.004}, {-0.035, 0.30, 0.29}, {0.1, 0.9, 0.2}, env, {ori = {0, math.pi/2, 0}, emis = {0.1, 0.8, 0.2}})
S('box', {0.36, 0.3, 0.2}, {0.25, 0.1, 0.27}, {0.55, 0.58, 0.62}, env, {name = 'Vacuum_Pump_Unit'})
-- emergency stop
S('box', {0.06, 0.06, 0.05}, {0.56, -0.36, TZ + 0.025}, {0.95, 0.8, 0.05}, env, {name = 'EStop_Box'})
S('cyl', {0.04, 0.04, 0.02}, {0.56, -0.36, TZ + 0.06}, {0.85, 0.05, 0.05}, env, {name = 'EStop'})

-- ------------------------------------------------------------- safety enclosure
local XE, YE, HE = 0.78, 0.70, 2.0
for _, sx in ipairs({-1, 1}) do
  for _, sy in ipairs({-1, 1}) do
    S('box', {0.04, 0.04, HE}, {sx * XE, sy * YE, HE / 2}, AL, env, MET)
  end
end
for _, sy in ipairs({-1, 1}) do
  S('box', {0.04, 0.04, HE}, {0, sy * YE, HE / 2}, AL, env, MET)
  S('box', {2 * XE, 0.04, 0.04}, {0, sy * YE, HE - 0.02}, AL, env, MET)
  S('box', {2 * XE, 0.04, 0.04}, {0, sy * YE, 0.08}, AL, env, MET)
  S('box', {2 * XE - 0.04, 0.006, HE - 0.2}, {0, sy * YE, HE / 2 + 0.04}, {0.75, 0.85, 0.95}, env, {transp = 0.25, name = 'Guard_Panel'})
end
for _, sx in ipairs({-1, 1}) do
  S('box', {0.04, 2 * YE, 0.04}, {sx * XE, 0, HE - 0.02}, AL, env, MET)
end
S('box', {0.04, 2 * YE, 0.04}, {-XE, 0, 0.08}, AL, env, MET)
S('box', {0.006, 2 * YE - 0.04, HE - 0.2}, {-XE, 0, HE / 2 + 0.04}, {0.75, 0.85, 0.95}, env, {transp = 0.25, name = 'Guard_Panel'})
-- light curtain on the open operator side
for _, sy in ipairs({-1, 1}) do
  S('box', {0.03, 0.03, 1.2}, {XE + 0.03, sy * (YE - 0.05), 0.95}, {0.95, 0.8, 0.05}, env, {name = 'Light_Curtain'})
  S('box', {0.005, 0.012, 1.1}, {XE + 0.03, sy * (YE - 0.05) - sy * 0.016, 0.95}, {0.9, 0.1, 0.1}, env, {emis = {0.6, 0.05, 0.05}})
end
-- overhead lamp
S('box', {0.9, 0.12, 0.02}, {0, 0, HE - 0.05}, {1, 1, 0.97}, env, {emis = {0.9, 0.9, 0.85}, name = 'Cell_Lamp'})
-- signal tower on front-left post
local tz = HE
S('cyl', {0.04, 0.04, 0.03}, {XE, YE, tz + 0.015}, {0.1, 0.1, 0.1}, env)
local towers = {{'Tower_Red', {0.95, 0.1, 0.1}}, {'Tower_Amber', {1, 0.65, 0.05}}, {'Tower_Green', {0.1, 0.9, 0.2}}}
for i, t in ipairs(towers) do
  local z = tz + 0.03 + 0.045 * (4 - i) - 0.0225
  S('cyl', {0.045, 0.045, 0.043}, {XE, YE, z}, {t[2][1]*0.3, t[2][2]*0.3, t[2][3]*0.3}, env, {name = t[1]})
end
S('cyl', {0.04, 0.04, 0.01}, {XE, YE, tz + 0.03 + 0.135 + 0.005}, {0.1, 0.1, 0.1}, env)
-- HMI
S('box', {0.03, 0.03, 0.5}, {XE + 0.06, -YE + 0.02, 1.25}, AL, env, MET)
S('box', {0.025, 0.34, 0.24}, {XE + 0.08, -YE + 0.17, 1.45}, {0.12, 0.12, 0.13}, env, {name = 'HMI'})
S('box', {0.002, 0.31, 0.21}, {XE + 0.094, -YE + 0.17, 1.45}, {0.1, 0.35, 0.65}, env, {emis = {0.08, 0.25, 0.5}})
-- floor safety marking
local function line(p, s) S('box', s, p, {0.95, 0.8, 0.05}, env) end
line({0, YE + 0.15, 0.001}, {2 * XE + 0.35, 0.05, 0.002})
line({0, -YE - 0.15, 0.001}, {2 * XE + 0.35, 0.05, 0.002})
line({XE + 0.15, 0, 0.001}, {0.05, 2 * YE + 0.35, 0.002})
line({-XE - 0.15, 0, 0.001}, {0.05, 2 * YE + 0.35, 0.002})

-- ------------------------------------------------------------- conveyor
local conv = sim.createDummy(0.01); name(conv, 'PCB_Conveyor'); hide(conv); parent(conv, CELL)
local CL = 1.10
for _, sx in ipairs({-1, 1}) do
  S('box', {0.03, CL, 0.05}, {CX + sx * 0.065, 0, TZ + 0.025}, AL, conv, MET)
  S('box', {0.006, CL - 0.02, 0.012}, {CX + sx * 0.049, 0, BELT_TOP + 0.006}, {0.55, 0.57, 0.6}, conv, MET)
  for _, sy in ipairs({-1, 1}) do
    S('box', {0.03, 0.03, TZ}, {CX + sx * 0.065, sy * 0.53, TZ / 2}, AL, conv, MET)
  end
end
S('box', {0.10, CL - 0.02, 0.006}, {CX, 0, BELT_TOP - 0.003}, {0.15, 0.16, 0.17}, conv, {name = 'Belt'})
for _, sy in ipairs({-1, 1}) do
  S('cyl', {0.03, 0.03, 0.10}, {CX, sy * (CL / 2 - 0.01), BELT_TOP - 0.015}, {0.6, 0.62, 0.65}, conv, {ori = {0, math.pi / 2, 0}, spec = {0.6, 0.6, 0.6}})
end
for i = 0, 11 do
  S('box', {0.085, 0.006, 0.0006}, {CX, -0.53 + i * (1.06 / 12), BELT_TOP + 0.0003}, {0.5, 0.52, 0.55}, conv, {name = 'BeltMark_' .. i})
end
S('box', {0.06, 0.004, 0.012}, {CX, 0.054, BELT_TOP - 0.008}, {0.9, 0.35, 0.05}, conv, {name = 'Stopper'})
S('box', {0.012, 0.02, 0.02}, {CX + 0.062, 0.02, BELT_TOP + 0.022}, {0.1, 0.1, 0.12}, conv, {name = 'Board_Sensor'})
S('cyl', {0.006, 0.006, 0.004}, {CX + 0.055, 0.02, BELT_TOP + 0.022}, {0.9, 0.2, 0.1}, conv, {ori = {0, math.pi / 2, 0}, emis = {0.6, 0.1, 0.05}})
-- input / output magazines
for _, my in ipairs({-0.50, 0.50}) do
  for _, sx in ipairs({-1, 1}) do
    S('box', {0.004, 0.12, 0.20}, {CX + sx * 0.057, my, BELT_TOP + 0.10}, AL, conv, {transp = 0.6})
  end
  S('box', {0.118, 0.004, 0.20}, {CX, my + (my > 0 and 0.06 or -0.06), BELT_TOP + 0.10}, AL, conv, {transp = 0.6})
  S('box', {0.12, 0.12, 0.006}, {CX, my, BELT_TOP + 0.203}, AL, conv, MET)
end
for k = 1, 5 do  -- bare boards waiting in the input magazine
  S('box', {0.09, 0.10, 0.0016}, {CX, -0.50, BELT_TOP + 0.03 + k * 0.014}, PCBG, conv)
end

-- ------------------------------------------------------------- AOI camera
local cam = sim.createDummy(0.01); name(cam, 'AOI_Station'); hide(cam); parent(cam, CELL)
local PX, CZ = RB[1] + 0.48, TZ + 0.64
S('box', {0.04, 0.04, CZ - TZ}, {PX, 0, (CZ + TZ) / 2}, AL, cam, MET)
S('box', {PX - CX + 0.04, 0.04, 0.04}, {(PX + CX) / 2, 0, CZ}, AL, cam, MET)
S('box', {0.05, 0.05, 0.07}, {CX, 0, CZ - 0.05}, {0.1, 0.1, 0.12}, cam, {name = 'AOI_Camera_Body'})
S('cyl', {0.08, 0.08, 0.01}, {CX, 0, CZ - 0.09}, {0.95, 0.95, 0.9}, cam, {emis = {0.8, 0.8, 0.75}, name = 'Ring_Light'})
do
  local vs = sim.createVisionSensor(2, {256, 256, 0, 0}, {0.02, 1.5, math.rad(30), 0.02, 0, 0, 0.15, 0.15, 0.15, 0, 0})
  setPos(vs, {CX, 0, CZ - 0.1}); setOri(vs, {math.pi, 0, 0})
  name(vs, 'AOI_Camera'); hide(vs); parent(vs, cam)
end

-- ------------------------------------------------------------- IC models
local function chip(kind, pos, yaw, nm, par)
  local body
  if kind == 'QFP' then
    body = S('box', {0.012, 0.012, 0.0016}, {0, 0, 0}, ICB, nil, {spec = {0.05, 0.05, 0.05}})
    for _, s in ipairs({-1, 1}) do
      S('box', {0.0105, 0.0014, 0.0004}, {0, s * 0.0068, -0.0006}, PIN, body, MET)
      S('box', {0.0014, 0.0105, 0.0004}, {s * 0.0068, 0, -0.0006}, PIN, body, MET)
    end
    S('cyl', {0.0016, 0.0016, 0.0002}, {-0.0042, 0.0042, 0.0009}, {0.85, 0.85, 0.85}, body)
  else
    body = S('box', {0.009, 0.0039, 0.0016}, {0, 0, 0}, ICB, nil, {spec = {0.05, 0.05, 0.05}})
    for _, s in ipairs({-1, 1}) do
      S('box', {0.0085, 0.0012, 0.0004}, {0, s * 0.00255, -0.0006}, PIN, body, MET)
    end
    S('cyl', {0.0012, 0.0012, 0.0002}, {-0.0035, 0.001, 0.0009}, {0.85, 0.85, 0.85}, body)
  end
  name(body, nm)
  setPos(body, pos); setOri(body, {0, 0, yaw})
  if par then parent(body, par) end
  return body
end

local function board(pos, nm, par)
  local b = S('box', {0.09, 0.10, 0.0016}, {0, 0, 0}, PCBG, nil, {spec = {0.3, 0.3, 0.3}})
  local zt = 0.0008
  for _, y in ipairs({0.022, -0.022}) do
    S('box', {0.0146, 0.0146, 0.0002}, {-0.022, y, zt + 0.0001}, GOLD, b, MET)
    S('box', {0.017, 0.017, 0.00005}, {-0.022, y, zt + 0.00003}, {0.92, 0.92, 0.92}, b)
  end
  for _, y in ipairs({0.033, 0.011, -0.011, -0.033}) do
    S('box', {0.0095, 0.0062, 0.0002}, {0.022, y, zt + 0.0001}, GOLD, b, MET)
  end
  for _, sx in ipairs({-1, 1}) do
    for _, sy in ipairs({-1, 1}) do
      S('cyl', {0.0035, 0.0035, 0.0002}, {sx * 0.04, sy * 0.045, zt + 0.0001}, GOLD, b, MET)
    end
  end
  for i = 0, 5 do
    S('box', {0.002, 0.0012, 0.001}, {0.0, -0.03 + i * 0.012, zt + 0.0005}, {0.72, 0.6, 0.4}, b)
    S('box', {0.002, 0.0012, 0.0006}, {0.004, -0.03 + i * 0.012, zt + 0.0003}, {0.08, 0.08, 0.08}, b)
  end
  S('box', {0.006, 0.03, 0.006}, {0.038, 0, zt + 0.003}, {0.95, 0.95, 0.92}, b)
  S('box', {0.005, 0.0025, 0.0012}, {-0.022, 0.0, zt + 0.0006}, {0.8, 0.8, 0.82}, b, MET)
  name(b, nm)
  setPos(b, pos)
  if par then parent(b, par) end
  return b
end

-- ------------------------------------------------------------- IC trays (JEDEC style)
local feed = sim.createDummy(0.01); name(feed, 'IC_Feeders'); hide(feed); parent(feed, CELL)
local function tray(nm, cx, cy, size, offs, kind, yaw)
  S('box', {size + 0.02, size + 0.02, 0.006}, {cx, cy, TZ + 0.003}, AL, feed, MET)
  local t = S('box', {size, size, 0.012}, {cx, cy, TZ + 0.012}, {0.06, 0.06, 0.08}, feed, {name = nm})
  local top = TZ + 0.018
  local n = 0
  for _, ox in ipairs(offs) do
    for _, oy in ipairs(offs) do
      n = n + 1
      local pw = (kind == 'QFP') and {0.016, 0.016} or (yaw ~= 0 and {0.008, 0.012} or {0.012, 0.008})
      S('box', {pw[1], pw[2], 0.0004}, {cx + ox, cy + oy, top + 0.0002}, {0.2, 0.2, 0.24}, t, {name = 'Pocket'})
      chip(kind, {cx + ox, cy + oy, top + 0.0004 + 0.0008}, yaw, kind .. '_' .. n, t)
    end
  end
  return t
end
tray('Tray_QFP',  RB[1] + 0.10,  0.24, 0.08,  {-0.022, 0, 0.022}, 'QFP', 0)
tray('Tray_SOIC', RB[1] + 0.10, -0.24, 0.075, {-0.024, -0.008, 0.008, 0.024}, 'SOIC', math.pi / 2)

-- hidden templates used by the controller to spawn new parts
local tmp = sim.createDummy(0.01); name(tmp, 'Templates'); hide(tmp); parent(tmp, CELL)
local function hideTree(h)
  for _, o in ipairs(sim.getObjectsInTree(h, sim.handle_all, 0)) do
    sim.setObjectInt32Param(o, sim.objintparam_visibility_layer, 0)
  end
end
hideTree(chip('QFP',  {1.5, 1.5, -0.5}, 0, 'QFP_Template',  tmp))
hideTree(chip('SOIC', {1.5, 1.6, -0.5}, 0, 'SOIC_Template', tmp))
hideTree(board({1.5, 1.8, -0.5}, 'PCB_Template', tmp))

-- ------------------------------------------------------------- Epson LS3-B401S
local M = DIR .. 'meshes/'
local base = loadMesh(M .. 'base.txt', RB, WHITE, CELL, 'LS3_B401S')
local J1 = joint('rev', {RB[1], RB[2], RB[3] + 0.16}, 'J1', -math.rad(132), math.rad(264), base)
local arm1 = loadMesh(M .. 'arm1.txt', RB, WHITE, J1, 'Arm1')
loadMesh(M .. 'duct.txt', RB, {0.22, 0.22, 0.24}, arm1, 'Cable_Duct', {0.2, 0.2, 0.2})
local J2 = joint('rev', {RB[1] + 0.225, RB[2], RB[3] + 0.23}, 'J2', -math.rad(141), math.rad(282), arm1)
local arm2 = loadMesh(M .. 'arm2.txt', RB, WHITE, J2, 'Arm2')
local J3 = joint('pri', {RB[1] + 0.40, RB[2], RB[3] + 0.30}, 'J3', -0.150, 0.150, arm2)
local J4 = joint('rev', {RB[1] + 0.40, RB[2], RB[3] + 0.30}, 'J4', -2 * math.pi, 4 * math.pi, J3)
local shaft = loadMesh(M .. 'shaft.txt', RB, {0.78, 0.80, 0.83}, J4, 'Ball_Screw_Spline', {0.8, 0.8, 0.8})
-- vacuum end effector
local SB = RB[3] + 0.1445
local tx, ty = RB[1] + 0.40, RB[2]
S('cyl', {0.022, 0.022, 0.016}, {tx, ty, SB - 0.008}, {0.25, 0.27, 0.3}, shaft, {name = 'Vacuum_Tool', spec = {0.5, 0.5, 0.5}})
S('cyl', {0.004, 0.004, 0.02}, {tx + 0.012, ty, SB - 0.002}, {0.2, 0.5, 0.9}, shaft, {ori = {0, math.pi / 2, 0}, name = 'Vacuum_Hose'})
S('box', {0.006, 0.006, 0.004}, {tx, ty - 0.012, SB - 0.006}, {0.35, 0.05, 0.05}, shaft, {name = 'VacLED'})
S('cyl', {0.008, 0.008, 0.006}, {tx, ty, SB - 0.019}, {0.7, 0.7, 0.72}, shaft, MET)
S('cone', {0.013, 0.013, 0.003}, {tx, ty, SB - 0.0235}, {0.05, 0.05, 0.05}, shaft, {name = 'Suction_Cup', ori = {math.pi, 0, 0}})
local tip = sim.createDummy(0.004)
setPos(tip, {tx, ty, SB - 0.025}); name(tip, 'Tip'); hide(tip); parent(tip, J4)

-- ------------------------------------------------------------- controller script
do
  local f = assert(io.open(DIR .. 'pcb_controller.lua', 'r')); local code = f:read('*a'); f:close()
  local stype = sim.scripttype_simulation or sim.scripttype_childscript
  if sim.createScript then
    local ok, s = pcall(sim.createScript, stype, code, 0, 'lua')
    if not ok then s = sim.createScript(stype, code) end
    sim.setObjectParent(s, CELL, false)
    pcall(name, s, 'PCB_Cell_Controller')
  else
    local s = sim.addScript(stype)
    if sim.setScriptStringParam then sim.setScriptStringParam(s, sim.scriptstringparam_text, code)
    else sim.setScriptText(s, code) end
    sim.associateScriptWithObject(s, CELL)
  end
end

-- ------------------------------------------------------------- camera & settings
pcall(sim.setFloatParam, sim.floatparam_simulation_time_step, 0.02)
do
  local ok, c = pcall(sim.getObject, '/DefaultCamera')
  if not ok or not c or c < 0 then ok, c = pcall(sim.getObjectHandle, 'DefaultCamera') end
  if ok and c and c >= 0 then
    local e, t = {1.1, 0.6, 1.3}, {-0.1, 0.0, 0.8}
    local f = {t[1] - e[1], t[2] - e[2], t[3] - e[3]}
    local n = math.sqrt(f[1]^2 + f[2]^2 + f[3]^2); f = {f[1]/n, f[2]/n, f[3]/n}
    local up = {0, 0, 1}
    local x = {up[2]*f[3] - up[3]*f[2], up[3]*f[1] - up[1]*f[3], up[1]*f[2] - up[2]*f[1]}
    n = math.sqrt(x[1]^2 + x[2]^2 + x[3]^2); x = {x[1]/n, x[2]/n, x[3]/n}
    local y = {f[2]*x[3] - f[3]*x[2], f[3]*x[1] - f[1]*x[3], f[1]*x[2] - f[2]*x[1]}
    setMat(c, {x[1], y[1], f[1], e[1], x[2], y[2], f[2], e[2], x[3], y[3], f[3], e[3]})
  end
end

local ok, err = pcall(sim.saveScene, DIR .. 'LS3_B401S_PCB_Assembly.ttt')
print(ok and ('[PCB cell] Scene built and saved: ' .. DIR .. 'LS3_B401S_PCB_Assembly.ttt')
         or ('[PCB cell] Scene built (save failed: ' .. tostring(err) .. ')'))
