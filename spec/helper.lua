-- Busted itself depends on Penlight, so some `pl.*` modules are already loaded
-- (and cached in `package.loaded`) before the specs run, and before LuaCov
-- starts collecting coverage. Drop them, so the specs load the modules under
-- test fresh, and their module level code is included in the coverage report.
for name in pairs(package.loaded) do
  if name == "pl" or name:match("^pl%.") then
    package.loaded[name] = nil
  end
end
