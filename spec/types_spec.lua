local types = require("pl.types")
local class = require("pl.class")
local List = require("pl.List")
local Map = require("pl.Map")
local OrderedMap = require("pl.OrderedMap")
local Set = require("pl.Set")

-- conditional it/pending blocks for engines with `newproxy`
local function newproxy_it(desc, ...)
  if _G.newproxy then
    it(desc, ...)
  else
    pending("Skip test, newproxy is not available: " .. desc, ...)
  end
end



describe("pl.types", function ()

  describe("is_type()", function ()

    it("checks Lua primitive type names", function ()
      assert.is_true(types.is_type("hello", "string"))
      assert.is_false(types.is_type("hello", "number"))
      assert.is_true(types.is_type(42, "number"))
      assert.is_false(types.is_type("42", "number"))
      assert.is_true(types.is_type({}, "table"))
      assert.is_true(types.is_type(true, "boolean"))
      assert.is_true(types.is_type(false, "boolean"))
      assert.is_false(types.is_type(1, "boolean"))
      assert.is_true(types.is_type(nil, "nil"))
      assert.is_false(types.is_type(false, "nil"))
      assert.is_true(types.is_type(function () end, "function"))

      local m = OrderedMap()
      assert.is_true(types.is_type(m, "table"))
      assert.is_false(types.is_type(m, "OrderedMap"))
    end)


    it("checks exact metatable equality", function ()
      local mt = {}
      local other_mt = {}
      local obj = setmetatable({}, mt)

      assert.is_true(types.is_type(obj, mt))
      assert.is_false(types.is_type(obj, other_mt))
      assert.is_false(types.is_type({}, mt))
      assert.is_false(types.is_type("hello", mt))
    end)


    it("matches direct Penlight classes", function ()
      local m = OrderedMap()
      local l = List()

      assert.is_true(types.is_type(m, OrderedMap))
      assert.is_true(types.is_type(l, List))
      assert.is_false(types.is_type(m, List))
    end)


    it("does not detect inheritance unlike Class:class_of and obj:is_a", function ()
      local m = OrderedMap()
      assert.is_false(types.is_type(m, Map))
      assert.is_true(OrderedMap:class_of(m))
      assert.is_true(Map:class_of(m))
      assert.is_true(m:is_a(OrderedMap))
      assert.is_true(m:is_a(Map))

      local A = class()
      local B = class(A)
      local C = class(B)
      local c = C()
      assert.is_true(types.is_type(c, C))
      assert.is_false(types.is_type(c, B))
      assert.is_false(types.is_type(c, A))
      assert.is_true(C:class_of(c))
      assert.is_true(B:class_of(c))
      assert.is_true(A:class_of(c))
      assert.is_true(c:is_a(C))
      assert.is_true(c:is_a(B))
      assert.is_true(c:is_a(A))

      -- Set derives from Map and sets __index = nil (methodless class)
      local s = Set({ 1, 2 })
      assert.is_true(types.is_type(s, Set))
      assert.is_false(types.is_type(s, Map))
      assert.is_true(Set:class_of(s))
      assert.is_true(Map:class_of(s))
    end)

  end)



  describe("type()", function ()

    it("returns type names for primitives, files, and metatables", function ()
      assert.are.equal("string", types.type("hello"))
      assert.are.equal("number", types.type(42))
      assert.are.equal("table", types.type({}))
      assert.are.equal("file", types.type(io.stdout))
      assert.are.equal("OrderedMap", types.type(OrderedMap()))
      assert.are.equal("unknown table", types.type(setmetatable({}, {})))
    end)


    it("returns 'table' for arrays", function ()
      assert.are.equal("table", types.type({ 10, 20, 30 }))
    end)


    it("returns 'file' for Lua file objects", function ()
      assert.are.equal("file", types.type(io.stdin))
      local f = assert(io.open("spec/types_spec.lua"))
      assert.are.equal("file", types.type(f))
      f:close()
    end)


    it("returns class names", function ()
      assert.are.equal("List", types.type(List()))
    end)


    newproxy_it("returns 'unknown userdata' for userdata with an unknown metatable", function ()
      assert.are.equal("unknown userdata", types.type(_G.newproxy(true)))
    end)

  end)



  describe("is_integer()", function ()

    it("identifies integers and non-integers", function ()
      assert.is_true(types.is_integer(10))
      assert.is_true(types.is_integer(-5))
      assert.is_false(types.is_integer(10.5))
    end)


    it("identifies negative integers and non-integers", function ()
      -- do note that for Lua < 5.3, 10.0 is the same as 10; an integer.
      assert.is_true(types.is_integer(10))
      assert.is_false(types.is_integer(10.1))
      assert.is_true(types.is_integer(-10))
      assert.is_false(types.is_integer(-10.1))
    end)

  end)



  describe("is_callable()", function ()

    it("returns true for functions and callable objects", function ()
      assert.is_true(types.is_callable(function() end))
      assert.is_true(types.is_callable(List))
    end)


    it("returns false for an inherited __call metamethod", function ()
      local mt = setmetatable({}, {
        __index = {
          __call = function() return "ok" end
        }
      })
      -- __call is looked-up through another metatable
      assert.are.equal("function", type(mt.__call))
      local nc = setmetatable({}, mt)
      -- proof-of-pudding, let's call it. To verify Lua behaves the same on all engines
      local success, result = pcall(function() return nc() end)
      assert.are_not.equal("ok", result)
      assert.is_false(success)
      -- NOT callable, since __call is fetched using RAWget by Lua
      assert.is_false(types.is_callable(nc))
    end)

  end)



  describe("is_indexable()", function ()

    it("returns true for tables", function ()
      assert.is_true(types.is_indexable({ 10, 20, 30 }))
    end)


    it("returns nil for strings and numbers", function ()
      assert.is_nil(types.is_indexable("hello"))
      assert.is_nil(types.is_indexable(10))
    end)


    newproxy_it("returns true for userdata with __len and __index", function ()
      local v = _G.newproxy(true)
      local mt = getmetatable(v)
      mt.__len = true
      mt.__index = true
      assert.is_true(types.is_indexable(v))
    end)


    newproxy_it("returns nil for userdata without __len and __index", function ()
      assert.is_nil(types.is_indexable(_G.newproxy(true)))
    end)

  end)



  describe("is_iterable()", function ()

    it("returns true for tables", function ()
      assert.is_true(types.is_iterable({ 10, 20, 30 }))
    end)


    it("returns nil for booleans, numbers and strings", function ()
      assert.is_nil(types.is_iterable(true))
      assert.is_nil(types.is_iterable(42))
      assert.is_nil(types.is_iterable("array"))
    end)


    newproxy_it("returns true for userdata with __pairs", function ()
      local v = _G.newproxy(true)
      getmetatable(v).__pairs = true
      assert.is_true(types.is_iterable(v))
    end)


    newproxy_it("returns nil for userdata without __pairs", function ()
      assert.is_nil(types.is_iterable(_G.newproxy(true)))
    end)

  end)



  describe("is_writeable()", function ()

    it("returns true for tables", function ()
      assert.is_true(types.is_writeable({ 10, 20, 30 }))
    end)


    it("returns nil for booleans, numbers and strings", function ()
      assert.is_nil(types.is_writeable(true))
      assert.is_nil(types.is_writeable(42))
      assert.is_nil(types.is_writeable("array"))
    end)


    newproxy_it("returns true for userdata with __newindex", function ()
      local v = _G.newproxy(true)
      getmetatable(v).__newindex = true
      assert.is_true(types.is_writeable(v))
    end)


    newproxy_it("returns nil for userdata without __newindex", function ()
      assert.is_nil(types.is_writeable(_G.newproxy(true)))
    end)

  end)



  describe("is_empty()", function ()

    it("checks emptiness for nil, tables, and strings", function ()
      assert.is_true(types.is_empty(nil))
      assert.is_true(types.is_empty({}))
      assert.is_false(types.is_empty({ 1 }))
      assert.is_true(types.is_empty(""))
      assert.is_false(types.is_empty("   "))
      assert.is_true(types.is_empty("   ", true))
    end)


    it("returns false for tables with non-array keys", function ()
      assert.is_false(types.is_empty({ [false] = false }))
    end)


    it("returns true for numbers, booleans and functions", function ()
      assert.is_true(types.is_empty(0))
      assert.is_true(types.is_empty(20))
      assert.is_true(types.is_empty(false))
      assert.is_true(types.is_empty(true))
      assert.is_true(types.is_empty(print))
    end)

  end)



  describe("to_bool()", function ()

    it("converts values to booleans", function ()
      assert.is_true(types.to_bool(true))
      assert.is_true(types.to_bool("yes"))
      assert.is_true(types.to_bool(1))
      assert.is_false(types.to_bool(false))
      assert.is_false(types.to_bool("no"))
      assert.is_false(types.to_bool(0))
      assert.is_true(types.to_bool("ja", { "ja" }))
      assert.is_false(types.to_bool({ 1 }))
      assert.is_true(types.to_bool({ 1 }, nil, true))
    end)


    it("converts truthy and falsy strings", function ()
      assert.is_true(types.to_bool("yes"))
      assert.is_true(types.to_bool("true"))
      assert.is_true(types.to_bool("y"))
      assert.is_true(types.to_bool("t"))
      assert.is_true(types.to_bool("YES"))
      assert.is_true(types.to_bool("1"))
      assert.is_false(types.to_bool("no"))
      assert.is_false(types.to_bool("false"))
      assert.is_false(types.to_bool("n"))
      assert.is_false(types.to_bool("f"))
      assert.is_false(types.to_bool("NO"))
      assert.is_false(types.to_bool("0"))
    end)


    it("converts numbers", function ()
      assert.is_true(types.to_bool(1))
      assert.is_false(types.to_bool(0))
    end)


    it("accepts extra true strings", function ()
      local de_fr = { "ja", "oui" }
      assert.is_true(types.to_bool("ja", de_fr))
      assert.is_true(types.to_bool("OUI", de_fr))
    end)


    it("converts tables and other objects only if requested", function ()
      local t_e = {}
      local t_ne = { "not empty" }
      assert.is_false(types.to_bool(t_e, nil, false))
      assert.is_false(types.to_bool(t_e, nil, true))
      assert.is_false(types.to_bool(t_ne, nil, false))
      assert.is_true(types.to_bool(t_ne, nil, true))
      assert.is_true(types.to_bool(coroutine.create(function() end), nil, true))
      assert.is_false(types.to_bool(coroutine.create(function() end), nil, false))
    end)

  end)

end)
