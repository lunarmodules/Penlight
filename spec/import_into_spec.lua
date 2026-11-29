-- the mod52 fixture uses `_ENV`, which is not available on Lua 5.1/LuaJIT
local function it52(desc, ...)
  if _VERSION == "Lua 5.1" then
    pending("Skip test on Lua 5.1: " .. desc, ...)
  else
    it(desc, ...)
  end
end



describe("pl.import_into", function()

  local import_into
  local old_path, old_mt
  local added_globals
  local old_stdmt_index



  before_each(function()
    import_into = require "pl.import_into"
    -- import_into replaces the __index of the utils.stdmt metatables
    old_stdmt_index = {}
    for name, klass in pairs(require("pl.utils").stdmt) do
      old_stdmt_index[name] = rawget(klass, "__index")
    end
    old_path = package.path
    package.path = "./spec/fixtures/lua/?.lua;" .. package.path
    old_mt = getmetatable(_G)
    added_globals = { "STRICT", "utils", "tablex", "data" }
    for _, name in ipairs(added_globals) do
      assert(rawget(_G, name) == nil, "global '" .. name .. "' already set")
    end
  end)


  after_each(function()
    package.path = old_path
    package.loaded.mod52 = nil
    setmetatable(_G, old_mt)
    for _, name in ipairs(added_globals) do
      rawset(_G, name, nil)
    end
    for name, klass in pairs(require("pl.utils").stdmt) do
      rawset(klass, "__index", old_stdmt_index[name])
    end
  end)



  describe("in a module", function()

    it52("returns an environment that loads Penlight modules on demand", function()
      local m = require "mod52"
      assert.equal('{"10","20","30"}', m.answer())
      assert.is_not_nil(m.utils)  -- !! implementation is leaky!
    end)


    it52("returns a module table with only exported functions when passed true", function()
      -- if 'pl.import_into' is passed true, then the returned module will
      -- _only_ contain the newly defined functions
      rawset(_G, "STRICT", true)
      local m = require "mod52"
      assert.is_not_nil(m.answer) -- as before
      assert.is_nil(m.utils) -- cool! No underwear showing
    end)

  end)



  describe("without an environment", function()

    it("returns a new table that loads Penlight modules on demand", function()
      local pl = import_into()
      assert.is_not_nil(pl.utils)
      assert.is_not_nil(pl.tablex)
      assert.is_not_nil(pl.data)
      assert.is_nil(_G.utils)
      assert.is_nil(_G.tablex)
      assert.is_nil(_G.data)
    end)

  end)



  describe("with the global table", function()

    it("loads Penlight modules on demand into the globals", function()
      import_into(_G)
      assert.is_not_nil(_G.utils)
      assert.is_not_nil(_G.tablex)
      assert.is_not_nil(_G.data)
    end)


    it("can be applied repeatedly", function()
      import_into(_G)
      import_into(_G)
      assert.is_not_nil(_G.utils)
      assert.is_not_nil(_G.tablex)
      assert.is_not_nil(_G.data)
    end)

  end)

end)
