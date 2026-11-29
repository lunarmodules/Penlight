local List = require "pl.List"
local class = require "pl.class"



describe("pl.List", function()

  describe("List()", function()

    it("turns a plain table into a list", function()
      local t = {10,20,30}
      local ls = List(t)
      assert.equal(t, ls)
    end)

  end)



  describe("reverse()", function()

    it("reverses a list", function()
      assert.same({}, List({}):reverse())
      assert.same({1}, List({1}):reverse())
      assert.same({2,1}, List({1,2}):reverse())
      assert.same({3,2,1}, List({1,2,3}):reverse())
      assert.same({4,3,2,1}, List({1,2,3,4}):reverse())
    end)

  end)



  describe("derived classes", function()

    -- you may derive classes from pl.List, and the result is covariant.
    -- That is, slice() etc will return a list of the derived type, not List.

    local NA



    setup(function()
      NA = class(List)

      local function mapm(a1,op,a2)
        local M = type(a2)=='table' and List.map2 or List.map
        return M(a1,op,a2)
      end

      --- elementwise arithmetric operations
      function NA.__unm(a) return a:map '|X|-X' end
      function NA.__pow(a,s) return a:map '|X,Y|X^Y' end
      function NA.__add(a1,a2) return mapm(a1,'|X,Y|X+Y',a2) end
      function NA.__sub(a1,a2) return mapm(a1,'|X,Y|X-Y',a2) end
      function NA.__div(a1,a2) return mapm(a1,'|X,Y|X/Y',a2) end
      function NA.__mul(a1,a2) return mapm(a2,'|X,Y|X*Y',a1) end

      function NA:minmax ()
        local min,max = math.huge,-math.huge
        for i = 1,#self do
          local val = self[i]
          if val > max then max = val end
          if val < min then min = val end
        end
        return min,max
      end

      function NA:sum ()
        local res = 0
        for i = 1,#self do
          res = res + self[i]
        end
        return res
      end

      function NA:normalize ()
        return self:transform('|X,Y|X/Y',self:sum())
      end
    end)



    it("returns results of the derived type", function()
      local n1 = NA{10,20,30}
      local n2 = NA{1,2,3}
      local ns = n1 + 2*n2

      assert.equal(true, List:class_of(ns))
      assert.equal(true, NA:class_of(ns))
      assert.equal(true, ns:is_a(NA))
      assert.same({12,24,36}, ns)
      assert.same({12, 24}, {ns:slice(1,2):minmax()})
    end)


    it("supports methods of the derived type", function()
      local n1 = NA{10,20,30}
      assert.near(1, n1:normalize():sum(), 1e-8)
    end)

  end)

end)
