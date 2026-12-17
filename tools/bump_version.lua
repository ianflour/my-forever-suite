-- Sets "## Version:" in every TOC of the suite (the core and all its packs) to one version.
-- Usage: luajit tools/bump_version.lua <repository root> <version>   e.g. 1.13.0
local root, version = arg[1], arg[2]
assert(root and version and version:match("^%d+%.%d+%.%d+"), "usage: luajit bump_version.lua <root> <x.y.z>")
local sep = package.config:sub(1, 1)
local list = sep == "\\" and io.popen('dir /b /ad "' .. root .. '"') or io.popen('ls -1 "' .. root .. '"')
local count = 0
for name in list:lines() do
	if name:match("^MyForeverSuite") then
		local path = root .. "/" .. name .. "/" .. name .. ".toc"
		local f = io.open(path, "rb")
		if f then
			local text = f:read("*a")
			f:close()
			local new, n = text:gsub("(## Version:)[^\r\n]*", "%1 " .. version, 1)
			if n == 1 then
				f = assert(io.open(path, "wb"))
				f:write(new)
				f:close()
				count = count + 1
			end
		end
	end
end
list:close()
print(("version %s in %d TOC files"):format(version, count))
