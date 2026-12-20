-- =====================================================================
--  Simple open PCB laboratory around the LS3-B401S cell
--  Run AFTER build_scene.lua, from the CoppeliaSim Lua console:
--    dofile('C:/Users/shahq/Documents/SCARA_PCB_Project/decorate_lab.lua')
-- =====================================================================
sim = require('sim')
local DIR = 'C:/Users/shahq/Documents/SCARA_PCB_Project/'
local MODELS = sim.getStringParam(sim.stringparam_application_path) .. '/models/'

-- ------------------------------------------------------------- helpers
local function setPos(h, p) if not pcall(sim.setObjectPosition, h, p, -1) then sim.setObjectPosition(h, -1, p) end end
local function setOri(h, e) if not pcall(sim.setObjectOrientation, h, e, -1) then sim.setObjectOrientation(h, -1, e) end end
local function setMat(h, m) if not pcall(sim.setObjectMatrix, h, m, -1) then sim.setObjectMatrix(h, -1, m) end end
local function name(h, n) if sim.setObjectAlias then sim.setObjectAlias(h, n) else sim.setObjectName(h, n) end end
local function staticShape(h)
  pcall(sim.setObjectInt32Param, h, sim.shapeintparam_static, 1)
  pcall(sim.setObjectInt32Param, h, sim.shapeintparam_respondable, 0)
end
local function color(h, c, o)
  o = o or {}
  sim.setShapeColor(h, nil, sim.colorcomponent_ambient_diffuse, c)
  sim.setShapeColor(h, nil, sim.colorcomponent_specular, o.spec or {0.15, 0.15, 0.15})
  if o.emis then sim.setShapeColor(h, nil, sim.colorcomponent_emission, o.emis) end
  if o.transp then pcall(sim.setShapeColor, h, nil, sim.colorcomponent_transparency, {o.transp}) end
end
local function prim(kind, size)
  local t = ({box = sim.primitiveshape_cuboid, cyl = sim.primitiveshape_cylinder,
              sph = sim.primitiveshape_spheroid, cone = sim.primitiveshape_cone})[kind]
  local h = sim.createPrimitiveShape(t, size, 0)
  staticShape(h)
  return h
end
local LAB
local function S(kind, size, pos, c, o)
  o = o or {}
  local h = prim(kind, size)
  setPos(h, pos)
  if o.ori then setOri(h, o.ori) end
  color(h, c, o)
  if o.name then name(h, o.name) end
  sim.setObjectParent(h, o.parent or LAB, true)
  return h
end
local function group(nm)
  local d = sim.createDummy(0.01); name(d, nm)
  sim.setObjectInt32Param(d, sim.objintparam_visibility_layer, 256)
  sim.setObjectParent(d, LAB, true)
  return d
end
-- textured sign: normal points along yaw (world), image upright
local function sign(file, w, h, pos, yaw, par, nm)
  local sh = sim.createTexture(DIR .. 'signs/' .. file, 0, {w, h}, {1, 1})
  staticShape(sh)
  color(sh, {1, 1, 1}, {emis = {0.22, 0.22, 0.22}})
  local nx, ny = math.cos(yaw), math.sin(yaw)
  local rx, ry = -ny, nx
  setMat(sh, {rx, 0, nx, pos[1], ry, 0, ny, pos[2], 0, 1, 0, pos[3]})
  name(sh, nm or ('Sign_' .. file:gsub('%.png', '')))
  sim.setObjectParent(sh, par or LAB, true)
  return sh
end
local function model(file, pos, yaw, nm, par)
  local ok, h = pcall(sim.loadModel, MODELS .. file)
  if not ok or not h then print('[Lab] could not load model ' .. file); return nil end
  setPos(h, pos); setOri(h, {0, 0, yaw})
  if nm then name(h, nm) end
  sim.setObjectParent(h, par or LAB, true)
  return h
end

-- ------------------------------------------------------------- reset
do
  local ok, old = pcall(sim.getObject, '/Lab_Environment')
  if ok and old and old >= 0 then sim.removeObjects(sim.getObjectsInTree(old, sim.handle_all, 0)) end
  local okF, fl = pcall(sim.getObject, '/Floor')
  if okF and fl and fl >= 0 then
    for _, o in ipairs(sim.getObjectsInTree(fl, sim.handle_all, 0)) do
      sim.setObjectInt32Param(o, sim.objintparam_visibility_layer, 0)
    end
  end
  -- no lamp on top of the robot enclosure
  local okC, cell = pcall(sim.getObject, '/PCB_Cell')
  if okC and cell and cell >= 0 then
    for _, o in ipairs(sim.getObjectsInTree(cell, sim.handle_all, 0)) do
      if sim.getObjectAlias(o) == 'Cell_Lamp' then sim.removeObjects({o}) end
    end
  end
end
LAB = sim.createDummy(0.02); name(LAB, 'Lab_Environment')
sim.setObjectInt32Param(LAB, sim.objintparam_visibility_layer, 256)

local DARK = {0.18, 0.19, 0.21}
local AL   = {0.74, 0.76, 0.79}
local ESDT = {0.36, 0.46, 0.55}

-- ------------------------------------------------------------- open floor
S('box', {5.0, 4.4, 0.02}, {-0.5, 0, -0.01}, {0.72, 0.74, 0.74}, {spec = {0.3, 0.3, 0.3}, name = 'Lab_Floor'})
S('box', {2.4, 2.2, 0.001}, {0, 0, 0.0005}, {0.30, 0.48, 0.40}, {name = 'ESD_Floor_Zone'})

-- ------------------------------------------------------------- one simple ESD workbench
local bench = group('ESD_Workbench')
local bx, by = -1.95, -0.25
S('box', {0.75, 1.6, 0.04}, {bx, by, 0.78}, ESDT, {parent = bench, name = 'Workbench_Top'})
for _, sx in ipairs({-1, 1}) do for _, sy in ipairs({-1, 1}) do
  S('box', {0.05, 0.05, 0.76}, {bx + sx * 0.33, by + sy * 0.74, 0.38}, AL, {parent = bench})
end end
S('box', {0.03, 0.55, 0.33}, {bx - 0.2, by + 0.3, 1.08}, {0.1, 0.1, 0.11}, {parent = bench, name = 'Monitor'})
S('box', {0.004, 0.52, 0.30}, {bx - 0.183, by + 0.3, 1.08}, {0.2, 0.35, 0.6}, {parent = bench, emis = {0.15, 0.28, 0.5}})
S('box', {0.04, 0.04, 0.12}, {bx - 0.22, by + 0.3, 0.86}, DARK, {parent = bench})
S('box', {0.16, 0.13, 0.1}, {bx, by - 0.5, 0.85}, {0.25, 0.3, 0.38}, {parent = bench, name = 'Soldering_Station'})
S('box', {0.004, 0.06, 0.03}, {bx + 0.082, by - 0.5, 0.87}, {0.9, 0.15, 0.1}, {parent = bench, emis = {0.8, 0.1, 0.05}})
S('box', {0.2, 0.32, 0.17}, {bx - 0.15, by - 0.15, 0.885}, {0.85, 0.86, 0.88}, {parent = bench, name = 'Oscilloscope'})
S('box', {0.004, 0.18, 0.11}, {bx - 0.048, by - 0.2, 0.89}, {0.1, 0.4, 0.4}, {parent = bench, emis = {0.05, 0.45, 0.4}})
S('box', {0.09, 0.1, 0.0016}, {bx + 0.15, by + 0.05, 0.801}, {0.04, 0.36, 0.14}, {parent = bench})

-- one small storage cabinet next to the bench
S('box', {0.5, 0.8, 1.0}, {-1.95, 1.3, 0.5}, {0.85, 0.86, 0.88}, {name = 'Storage_Cabinet'})
S('box', {0.004, 0.002, 0.9}, {-1.698, 1.3, 0.5}, DARK)
S('box', {0.004, 0.02, 0.12}, {-1.697, 1.25, 0.55}, DARK)
S('box', {0.004, 0.02, 0.12}, {-1.697, 1.35, 0.55}, DARK)

-- ------------------------------------------------------------- GROUP 2 sign and safety signs on the cell
sign('banner_group2.png', 1.4, 0.35, {0.81, 0.0, 2.2}, 0, nil, 'Banner_Group2')
for _, y in ipairs({-0.45, 0.45}) do S('box', {0.01, 0.01, 0.2}, {0.81, y, 2.1}, DARK) end
sign('caution_robot.png', 0.48, 0.36, {-0.5, 0.71, 1.35}, math.pi / 2)

-- ------------------------------------------------------------- one supervisor
model('people/Standing Bill.ttm', {1.35, -0.9, 0}, math.pi - 0.35, 'Supervisor')

-- ------------------------------------------------------------- view camera and save
do
  local ok, c = pcall(sim.getObject, '/DefaultCamera')
  if ok and c and c >= 0 then
    local e, t = {3.2, 2.7, 2.3}, {-0.5, 0.0, 0.7}
    local f = {t[1] - e[1], t[2] - e[2], t[3] - e[3]}
    local n = math.sqrt(f[1]^2 + f[2]^2 + f[3]^2); f = {f[1]/n, f[2]/n, f[3]/n}
    local x = {-f[2], f[1], 0}; n = math.sqrt(x[1]^2 + x[2]^2); x = {x[1]/n, x[2]/n, 0}
    local y = {f[2]*x[3] - f[3]*x[2], f[3]*x[1] - f[1]*x[3], f[1]*x[2] - f[2]*x[1]}
    setMat(c, {x[1], y[1], f[1], e[1], x[2], y[2], f[2], e[2], x[3], y[3], f[3], e[3]})
  end
end
pcall(sim.setObjectSel, {})
local ok, err = pcall(sim.saveScene, DIR .. 'LS3_B401S_PCB_Assembly.ttt')
print(ok and '[Lab] simple open laboratory added and scene saved' or ('[Lab] added (save failed: ' .. tostring(err) .. ')'))
