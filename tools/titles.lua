local addons = arg[1]
local here = (arg[0]:gsub("[^/\\]+$", ""))
dofile(here .. "harness.lua")
local core = addons .. "/MyForeverSuite"
local H = Harness(core)
local ns = H.ns
for _, rel in ipairs(H.tocFiles(core .. "/MyForeverSuite.toc")) do H.run(core, rel, "MyForeverSuite", ns) end
MyForeverSuite_Private = ns
for _, name in ipairs(ns.order) do
  local m = ns.modules[name]
  print(name .. " | " .. tostring(m.title) .. " | " .. tostring(m.description):sub(1, 230))
end
