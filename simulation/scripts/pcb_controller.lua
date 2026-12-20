-- =====================================================================
--  Epson LS3-B401S SCARA - Automated IC pick-and-place for PCB assembly
--  Cell controller (simulation script attached to /PCB_Cell)
--
--  * Analytic SCARA inverse kinematics (Urrea & Sari 2025, eqs. 9-16)
--    a1 = 0.225 m, a2 = 0.175 m, J3 stroke 150 mm, J4 +/-360 deg
--  * Quintic (minimum-jerk) joint-space trajectories, elbow configuration
--    chosen closest to the previous state (as in the article)
--  * PCB conveyor with stopper, IC trays (QFP / SOIC) with auto refill,
--    vacuum end effector, overhead AOI camera, output magazine
--  * Operator panel (speed override, pause) and CSV joint log
-- =====================================================================
sim = require('sim')
do local ok, m = pcall(require, 'simUI'); if ok then simUI = m end end

local atan2 = math.atan2 or math.atan
local A1, A2 = 0.225, 0.175
local LIM = { {-math.rad(132), math.rad(132)}, {-math.rad(141), math.rad(141)} }
local STROKE = 0.150
local VMAX = {2.2, 2.6, 0.45, 5.0}          -- J1,J2 rad/s | J3 m/s | J4 rad/s
local HC = 0.0016                           -- IC body height
local HOME = {math.rad(-95), math.rad(120), 0, 0}

-- placement program: board-local pad positions (m) and yaw (rad)
local PADS = {
  {kind='QFP',  x=-0.022, y= 0.022, yaw=0},
  {kind='QFP',  x=-0.022, y=-0.022, yaw=0},
  {kind='SOIC', x= 0.022, y= 0.033, yaw=0},
  {kind='SOIC', x= 0.022, y= 0.011, yaw=0},
  {kind='SOIC', x= 0.022, y=-0.011, yaw=0},
  {kind='SOIC', x= 0.022, y=-0.033, yaw=0},
}
local TRAY = {
  QFP  = {name='Tray_QFP',  offs={-0.022,0,0.022}, yaw=0,          tmpl='QFP_Template'},
  SOIC = {name='Tray_SOIC', offs={-0.024,-0.008,0.008,0.024}, yaw=math.pi/2, tmpl='SOIC_Template'},
}
local Y_IN, Y_STOP, Y_OUT = -0.50, 0.0, 0.50

-- ------------------------------------------------------------- helpers
local H = {}
local function alias(h)
  if sim.getObjectAlias then return sim.getObjectAlias(h) end
  return sim.getObjectName(h)
end
local function getPos(h, rel) return sim.getObjectPosition(h, rel or -1) end
local function setPos(h, p, rel)
  rel = rel or -1
  if not pcall(sim.setObjectPosition, h, p, rel) then sim.setObjectPosition(h, rel, p) end
end
local function setOri(h, e, rel)
  rel = rel or -1
  if not pcall(sim.setObjectOrientation, h, e, rel) then sim.setObjectOrientation(h, rel, e) end
end
local function tree(h) return sim.getObjectsInTree(h, sim.handle_all, 0) end
local function setVis(h, on)
  for _, o in ipairs(tree(h)) do
    sim.setObjectInt32Param(o, sim.objintparam_visibility_layer, on and 1 or 0)
  end
end
local function log(msg)
  if sim.addLog then sim.addLog(sim.verbosity_scriptinfos, msg) else print(msg) end
end
local function color(h, c, emis)
  sim.setShapeColor(h, nil, sim.colorcomponent_ambient_diffuse, c)
  sim.setShapeColor(h, nil, sim.colorcomponent_emission, emis or {0, 0, 0})
end
local function wrapPi(a) return (a + math.pi) % (2 * math.pi) - math.pi end

-- ------------------------------------------------------------- state
local J, Tip, O, tipZ0
local co, paused, speed = nil, false, 1.0
local state, boards, placed, lastCycle, aoiText, placeErr = 'Idle', 0, 0, nil, '-', 0
local spawned, displayChips, slots, marks = {}, {}, {QFP={}, SOIC={}}, {}
local stack = {}
local ui, view, logf, lastUi = nil, nil, nil, -1

local function getQ() local q = {}; for i = 1, 4 do q[i] = sim.getJointPosition(J[i]) end; return q end
local function setQ(q) for i = 1, 4 do sim.setJointPosition(J[i], q[i]) end end

local function tick()
  repeat coroutine.yield() until not paused
  return sim.getSimulationTimeStep() * speed
end
local function waitT(t) local e = 0; while e < t do e = e + tick() end end

-- quintic (minimum-jerk) joint-space move
local function moveJ(qt)
  local q0, T = getQ(), 0.18
  for i = 1, 4 do T = math.max(T, 1.875 * math.abs(qt[i] - q0[i]) / VMAX[i]) end
  local t = 0
  while t < T do
    t = t + tick()
    local s = math.min(t / T, 1)
    local b = s * s * s * (10 - 15 * s + 6 * s * s)
    local q = {}
    for i = 1, 4 do q[i] = q0[i] + (qt[i] - q0[i]) * b end
    setQ(q)
  end
  setQ(qt)
end

-- analytic inverse kinematics (article eqs. 9-16); d = J3 downward stroke
local function ik(xw, yw, d, phi)
  local x, y = xw - O[1], yw - O[2]
  local r2 = x * x + y * y
  local c2 = (r2 - A1 * A1 - A2 * A2) / (2 * A1 * A2)
  if c2 > 1 or c2 < -1 then error(string.format('target (%.3f, %.3f) out of reach', xw, yw)) end
  local cur, best, bestc = getQ(), nil, nil
  for _, sg in ipairs({1, -1}) do
    local s2 = sg * math.sqrt(1 - c2 * c2)
    local t2 = atan2(s2, c2)
    local s1 = ((A1 + A2 * c2) * y - (A2 * s2) * x) / r2
    local c1 = ((A1 + A2 * c2) * x + (A2 * s2) * y) / r2
    local t1 = atan2(s1, c1)
    if t1 >= LIM[1][1] and t1 <= LIM[1][2] and t2 >= LIM[2][1] and t2 <= LIM[2][2] then
      local t4 = cur[4] + wrapPi(phi - (t1 + t2) - cur[4])
      if t4 > 2 * math.pi then t4 = t4 - 2 * math.pi elseif t4 < -2 * math.pi then t4 = t4 + 2 * math.pi end
      local cost = math.abs(t1 - cur[1]) + math.abs(t2 - cur[2])
      if not best or cost < bestc then best, bestc = {t1, t2, -d, t4}, cost end
    end
  end
  if not best then error('no IK solution within joint limits') end
  return best
end
local function dFor(zTop) return math.max(0, math.min(STROKE, tipZ0 - zTop)) end

-- ------------------------------------------------------------- devices
local function lamp(which)
  local defs = {Tower_Green={0.1,0.9,0.2}, Tower_Amber={1,0.65,0.05}, Tower_Red={0.95,0.1,0.1}}
  for n, c in pairs(defs) do
    if H[n] then
      if n == which then color(H[n], c, {c[1]*0.9, c[2]*0.9, c[3]*0.9})
      else color(H[n], {c[1]*0.25, c[2]*0.25, c[3]*0.25}) end
    end
  end
end
local function vacuum(on)
  if H.VacLED then color(H.VacLED, on and {0.1,1,0.2} or {0.35,0.05,0.05}, on and {0.1,0.9,0.2} or nil) end
end
local function stopper(up)
  local p = getPos(H.Stopper); p[3] = H.stopZ + (up and 0.011 or 0); setPos(H.Stopper, p)
end

local function copyOf(tmplName)
  local root = H[tmplName]
  local t = tree(root)
  local c = sim.copyPasteObjects(t, 0)
  local r
  for i, h in ipairs(t) do if h == root then r = c[i] end end
  pcall(sim.setObjectParent, r, H.PCB_Cell, true)
  setVis(r, true)
  spawned[#spawned + 1] = r
  return r
end

local function refillTray(kind)
  local T = TRAY[kind]
  local tray = H[T.name]
  local tp = getPos(tray)
  local z = tp[3] + 0.006 + 0.0004 + HC / 2
  slots[kind] = {}
  for _, ox in ipairs(T.offs) do
    for _, oy in ipairs(T.offs) do
      local c = copyOf(T.tmpl)
      setPos(c, {tp[1] + ox, tp[2] + oy, z}); setOri(c, {0, 0, T.yaw})
      slots[kind][#slots[kind] + 1] = c
    end
  end
end

local function takeChip(kind)
  if #slots[kind] == 0 then
    local prev = state
    state = 'Tray change (' .. kind .. ')'; lamp('Tower_Amber')
    waitT(1.0); refillTray(kind)
    state = prev; lamp('Tower_Green')
  end
  return table.remove(slots[kind], 1)
end

local function moveMarks(dy)
  for _, m in ipairs(marks) do
    local p = getPos(m); p[2] = p[2] + dy
    if p[2] > 0.53 then p[2] = p[2] - 1.06 end
    setPos(m, p)
  end
end
local function convey(b, y0, y1)
  local p = getPos(b); p[2] = y0; setPos(b, p)
  while p[2] < y1 do
    local dy = 0.16 * tick()
    p[2] = math.min(p[2] + dy, y1); setPos(b, p); moveMarks(dy)
  end
end

local function darkCount()
  if not H.AOI_Camera then return nil end
  local ok, img = pcall(function()
    if sim.getVisionSensorImg then return (sim.getVisionSensorImg(H.AOI_Camera)) end
    return (sim.getVisionSensorCharImage(H.AOI_Camera))
  end)
  if ok and img ~= nil and type(img) ~= 'string' then img = tostring(img) end   -- 4.10 returns a buffer object
  if not ok or type(img) ~= 'string' or #img < 3 then return nil end
  local n = 0
  for i = 1, #img - 2, 3 do
    local r, g, bl = string.byte(img, i, i + 2)
    if r + g + bl < 90 then n = n + 1 end
  end
  return n
end

-- ------------------------------------------------------------- tasks
local function pick(c, kind)
  local p = getPos(c)
  local yaw = sim.getObjectOrientation(c, -1)[3]
  local top = p[3] + HC / 2
  state = 'Picking ' .. kind
  moveJ(ik(p[1], p[2], 0, yaw))
  moveJ(ik(p[1], p[2], dFor(top), yaw))
  vacuum(true); waitT(0.12)
  sim.setObjectParent(c, Tip, true)
  setPos(c, {0, 0, -HC / 2}, Tip); setOri(c, {0, 0, 0}, Tip)
  moveJ(ik(p[1], p[2], 0, yaw))
end

local function place(c, b, pad)
  local bp = getPos(b)
  local x, y = bp[1] + pad.x, bp[2] + pad.y
  local surf = bp[3] + 0.0008 + 0.0002
  state = 'Placing ' .. pad.kind
  moveJ(ik(x, y, 0, pad.yaw))
  moveJ(ik(x, y, dFor(surf + HC), pad.yaw))
  local cp = getPos(c)
  placeErr = math.sqrt((cp[1]-x)^2 + (cp[2]-y)^2 + (cp[3]-(surf+HC/2))^2)
  sim.setObjectParent(c, b, true)
  setPos(c, {pad.x, pad.y, 0.0018}, b); setOri(c, {0, 0, pad.yaw}, b)
  vacuum(false); waitT(0.10)
  moveJ(ik(x, y, 0, pad.yaw))
  placed = placed + 1
end

local function stackOutput(b)
  local p = getPos(b)
  local zt = p[3] + 0.014 * (#stack + 1)
  state = 'Magazine elevator'
  while p[3] < zt do p[3] = math.min(zt, p[3] + 0.06 * tick()); setPos(b, p) end
  stack[#stack + 1] = b
  if #stack >= 8 then
    state = 'Output magazine exchange'; waitT(1.0)
    for _, s in ipairs(stack) do pcall(sim.removeObjects, tree(s)) end
    stack = {}
  end
end

local function mainTask()
  state = 'Homing'; lamp('Tower_Amber'); moveJ(HOME)
  while true do
    state = 'Loading PCB'; lamp('Tower_Amber')
    local b = copyOf('PCB_Template')
    local z = H.beltTop + 0.0008
    setPos(b, {H.convX, Y_IN, z})
    stopper(true)
    convey(b, Y_IN, Y_STOP)
    waitT(0.25)
    local base = darkCount()
    lamp('Tower_Green')
    local t0 = sim.getSimulationTime()
    for _, pad in ipairs(PADS) do
      local c = takeChip(pad.kind)
      pick(c, pad.kind)
      place(c, b, pad)
    end
    state = 'AOI inspection'; moveJ(HOME); waitT(0.4)
    local after = darkCount()
    if base and after then
      local delta = after - base
      aoiText = string.format('%s  (%d new IC pixels)', delta > 120 and 'PASS' or 'CHECK', delta)
    else
      aoiText = 'camera image not available'
    end
    lastCycle = sim.getSimulationTime() - t0
    log(string.format('[PCB cell] board %d done, cycle %.2f s, AOI %s', boards + 1, lastCycle, aoiText))
    stopper(false); lamp('Tower_Amber'); state = 'Unloading PCB'
    convey(b, Y_STOP, Y_OUT)
    stackOutput(b)
    boards = boards + 1
  end
end

-- ------------------------------------------------------------- UI callbacks
function onSpeedChange(u, id, v)
  speed = v / 100
  if ui then simUI.setLabelText(ui, 8, string.format('Speed override: %d %%', v)) end
end
function onPauseClick(u, id)
  paused = not paused
  if paused then lamp('Tower_Red') else lamp((state:find('Plac') or state:find('Pick')) and 'Tower_Green' or 'Tower_Amber') end
end

-- ------------------------------------------------------------- sysCalls
function sysCall_init()
  local okR, root = pcall(sim.getObject, '/PCB_Cell')
  if not okR or not root or root < 0 then root = sim.getObjectHandle('PCB_Cell') end
  for _, h in ipairs(tree(root)) do
    local a = alias(h)
    if H[a] == nil then H[a] = h end
    if a:match('^BeltMark') then marks[#marks + 1] = h end
  end
  J = {H.J1, H.J2, H.J3, H.J4}
  Tip = H.Tip
  setQ({0, 0, 0, 0})
  local o = getPos(H.J1); O = {o[1], o[2]}
  tipZ0 = getPos(Tip)[3]
  H.stopZ = getPos(H.Stopper)[3]
  local cp = getPos(H.Belt); H.convX = cp[1]; H.beltTop = cp[3] + 0.003

  -- hide the static display ICs and spawn working ICs into the trays
  for _, T in pairs(TRAY) do
    for _, ch in ipairs(sim.getObjectsInTree(H[T.name], sim.handle_all, 1)) do
      if sim.getObjectParent(ch) == H[T.name] and alias(ch):match('^[QS]') then
        displayChips[#displayChips + 1] = ch; setVis(ch, false)
      end
    end
  end
  refillTray('QFP'); refillTray('SOIC')
  vacuum(false); lamp('Tower_Amber')

  if simUI then
    local xml = [[<ui title="Epson LS3-B401S | IC Pick-and-Place Cell" closeable="false" resizable="false" placement="relative" position="-20,20" layout="vbox">
      <label id="1" text="State: -" />
      <label id="2" text="Boards completed: 0" />
      <label id="3" text="ICs placed: 0" />
      <label id="4" text="Last board cycle time: -" />
      <label id="5" text="AOI: -" />
      <label id="6" text="q = -" />
      <label id="7" text="TCP = -" />
      <label id="9" text="Placement error: -" />
      <label id="8" text="Speed override: 100 %" />
      <hslider id="10" minimum="25" maximum="200" value="100" on-change="onSpeedChange" />
      <button id="11" text="Pause / Resume" on-click="onPauseClick" />
    </ui>]]
    local ok, u = pcall(simUI.create, xml); if ok then ui = u end
  end
  if H.AOI_Camera then
    pcall(function()
      view = sim.floatingViewAdd(0.83, 0.24, 0.3, 0.42, 0)
      sim.adjustView(view, H.AOI_Camera, 64)
    end)
  end
  pcall(function()
    local dir = sim.getStringParam(sim.stringparam_scene_path)
    if dir and #dir > 0 then
      logf = io.open(dir .. '/joint_log.csv', 'w')
      if logf then logf:write('t,theta1_rad,theta2_rad,d3_m,theta4_rad,tcp_x,tcp_y,tcp_z,state\n') end
    end
  end)
  co = coroutine.create(mainTask)
end

function sysCall_actuation()
  if co and coroutine.status(co) ~= 'dead' then
    local ok, err = coroutine.resume(co)
    if not ok then
      if sim.addLog then sim.addLog(sim.verbosity_scripterrors, 'PCB cell: ' .. tostring(err)) else print(err) end
      state = 'FAULT: ' .. tostring(err); lamp('Tower_Red'); co = nil
    end
  end
end

function sysCall_sensing()
  local t = sim.getSimulationTime()
  local q = getQ(); local p = getPos(Tip)
  if logf then
    logf:write(string.format('%.3f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%s\n',
      t, q[1], q[2], -q[3], q[4], p[1], p[2], p[3], state))
  end
  if ui and t - lastUi > 0.1 then
    lastUi = t
    simUI.setLabelText(ui, 1, 'State: ' .. (paused and 'PAUSED' or state))
    simUI.setLabelText(ui, 2, 'Boards completed: ' .. boards)
    simUI.setLabelText(ui, 3, 'ICs placed: ' .. placed)
    simUI.setLabelText(ui, 4, 'Last board cycle time: ' .. (lastCycle and string.format('%.2f s', lastCycle) or '-'))
    simUI.setLabelText(ui, 5, 'AOI: ' .. aoiText)
    simUI.setLabelText(ui, 6, string.format('q = [%.1f deg, %.1f deg, %.1f mm, %.1f deg]',
      math.deg(q[1]), math.deg(q[2]), -q[3] * 1000, math.deg(q[4])))
    simUI.setLabelText(ui, 7, string.format('TCP = (%.1f, %.1f, %.1f) mm', p[1]*1000, p[2]*1000, p[3]*1000))
    simUI.setLabelText(ui, 9, string.format('Placement error: %.3f um', placeErr * 1e6))
  end
end

function sysCall_cleanup()
  if logf then logf:close(); logf = nil end
  if ui then pcall(simUI.destroy, ui) end
  if view then pcall(sim.floatingViewRemove, view) end
  for _, s in ipairs(spawned) do pcall(function() sim.removeObjects(tree(s)) end) end
  for _, c in ipairs(displayChips) do pcall(setVis, c, true) end
  pcall(setQ, {0, 0, 0, 0})
  pcall(stopper, false)
  pcall(vacuum, false)
  pcall(lamp, 'Tower_Amber')
end
