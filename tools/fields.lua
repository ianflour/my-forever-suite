local dir = arg[1]
dofile((arg[0]:gsub("[^/\\]+$", "")) .. "harness.lua")
local H = Harness(dir)
for _, rel in ipairs(H.tocFiles(dir .. "/MyForeverSuite.toc")) do H.run(dir, rel, "MyForeverSuite", H.ns) end
local count = {}
for _, name in ipairs(H.ns.order) do
  for k, v in pairs(H.ns.modules[name]) do count[k] = (count[k] or 0) + 1 end
end
local keys = {} for k, n in pairs(count) do keys[#keys + 1] = k .. "=" .. n end table.sort(keys) print(table.concat(keys, " "))
for _, name in ipairs(H.ns.order) do local m = H.ns.modules[name]
  local flags = {}
  for _, f in ipairs({ "alwaysOn", "locked", "presets", "BuildPage", "perProfile", "IsAvailable", "plugin", "quickToggle" }) do if m[f] then flags[#flags + 1] = f end end
  if #flags > 0 then print(name, table.concat(flags, ",")) end
end
