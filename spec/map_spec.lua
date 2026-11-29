local Map = require "pl.Map"
local Set = require "pl.Set"
local tablex = require "pl.tablex"



describe("pl.Map", function()

  describe("Map()", function()

    it("constructs from a plain table", function()
      local m = Map{alpha=1,beta=2,gamma=3}
      assert.is_true(tablex.compare_no_order(m:values(), {1, 2, 3}))
      assert.is_true(tablex.compare_no_order(m:keys(), {'alpha', 'beta', 'gamma'}))
      assert.same({
        {'alpha', 1},
        {'beta', 2},
        {'gamma', 3},
      }, m:items())
      assert.same({1,3}, m:getvalues {'alpha','gamma'})
    end)


    it("constructs from a set", function()
      local m = Map(Set{'red','orange','green','blue'})
      assert.same({
        {'blue', true},
        {'green', true},
        {'orange', true},
        {'red', true},
      }, m:items())
    end)

  end)



  describe("iter()", function()

    it("iterates over all key-value pairs", function()
      local m = Map{alpha=1,beta=2,gamma=3}
      local t = {alpha=1,beta=2,gamma=3}
      for k,v in m:iter() do
        assert.equal(t[k], v)
        t[k] = nil
      end
      assert.is_nil(next(t), "expected the table to be empty by now")
    end)

  end)



  describe("setdefault()", function()

    local m



    before_each(function()
      m = Map{alpha=1,beta=2,gamma=3}
    end)



    it("sets and returns the default for a missing key", function()
      assert.equal(4, m:setdefault("charlie", 4))
      assert.equal(1, m:setdefault("alpha", 10))
      assert.same({
        {'alpha', 1},
        {'beta', 2},
        {'charlie', 4},
        {'gamma', 3},
      }, m:items())
    end)


    it("does not alter a falsy value", function()
      m:set("alpha", false)
      m:setdefault("alpha", true)
      assert.equal(false, m:get("alpha"))
    end)

  end)



  describe("len()", function()

    it("returns the number of entries", function()
      assert.equal(3, Map{alpha=1,beta=2,gamma=3}:len())
      local m = Map{}
      assert.equal(0, m:len())
      m:set("charlie", 4)
      assert.equal(1, m:len())
    end)

  end)



  describe("set()", function()

    it("sets, overwrites and clears values", function()
      local m = Map{}
      m:set("charlie", 4)
      assert.equal(4, m:get("charlie"))
      m:set("charlie", 5)
      assert.equal(5, m:get("charlie"))
      m:set("charlie", nil)
      assert.is_nil(m:get("charlie"))
    end)

  end)



  describe("getvalues()", function()

    it("returns the values for the given keys in order", function()
      local m = Map{alpha=1,beta=2,gamma=3}
      assert.same({3, 2}, m:getvalues{"gamma", "beta"})
    end)

  end)



  describe("__eq()", function()

    it("returns true for maps with equal contents", function()
      assert.is_true(Map{alpha=1,beta=2,gamma=3} == Map{alpha=1,beta=2,gamma=3})
    end)


    it("returns true for empty maps", function()
      assert.is_true(Map() == Map())
    end)

  end)



  describe("__tostring()", function()

    it("returns a string representation", function()
      assert.equal("{}", tostring(Map()))
      assert.equal("{alpha=1}", tostring(Map{alpha=1}))
    end)


    it("returns a string representation with multiple entries", function()
      -- test 2 versions, since we cannot rely on order
      assert.is_true(({
        ["{alpha=1,beta=2}"] = true,
        ["{beta=2,alpha=1}"] = true,
      })[tostring(Map{alpha=1,beta=2})])
    end)

  end)

end)
