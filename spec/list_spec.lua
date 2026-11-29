local List = require "pl.List"
local class = require "pl.class"



describe("pl.List", function()

  describe("List()", function()

    it("turns a plain table into a list", function()
      local t = {10,20,30}
      local ls = List(t)
      assert.equal(t, ls)
    end)


    it("splits a string into characters", function()
      assert.same(List{'a','b','c','d'}, List('abcd'))
    end)

  end)



  describe("append()", function()

    it("builds a list together with extend() and put()", function()
      local lst = List()
      lst:append(20)
      lst:extend{30,40,50}
      lst:put(10)
      assert.same(List{10,20,30,40,50}, lst)
      assert.equal(5, lst:len())
    end)

  end)



  describe("insert()", function()

    it("inserts a value at a position", function()
      local lst = List{10,20,30,40,50}
      lst:insert(3,11)
      lst:remove_value(40)
      assert.same(List{10,20,11,30,50}, lst)
    end)

  end)



  describe("contains()", function()

    it("returns whether a value is in the list", function()
      local lst = List{10,20,11,30,50}
      assert.equal(true, lst:contains(11))
      assert.equal(false, lst:contains(40))
    end)

  end)



  describe("pop()", function()

    it("removes the last element", function()
      local lst = List{10,20,11,30,50}
      local _ = lst:pop()
      assert.equal(4, lst:index(30))
      assert.equal(1, lst:count(10))
      assert.same(List{10,20,11,30}, lst)
    end)

  end)



  describe("sort()", function()

    it("sorts the list, reversed with reverse()", function()
      local lst = List{10,20,11,30}
      lst:sort()
      lst:reverse()
      assert.same(List{30,20,11,10}, lst)
      assert.equal(10, lst[#lst])
      assert.equal(20, lst[#lst-2])
    end)

  end)



  describe("__tostring()", function()

    it("returns a string representation", function()
      assert.equal('{30,20,11,10}', tostring(List{30,20,11,10}))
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



  describe("slice()", function()

    local lst



    before_each(function()
      lst = List {10,20,30,40,50}
    end)



    it("returns a slice from a start index", function()
      assert.same({20,30,40,50}, lst:slice(2))
      assert.same({40,50}, lst:slice(-2))
    end)


    it("returns a slice up to an end index", function()
      assert.same({10,20,30}, lst:slice(nil,3))
    end)


    it("returns a slice between indices", function()
      assert.same({20,30,40}, lst:slice(2,4))
      assert.same({20,30,40}, lst:slice(-4,-2))
    end)

  end)



  describe("range()", function()

    it("returns a range of numbers", function()
      assert.same(List{0,1,2,3,4,5,6,7,8,9}, List.range(0,9))
      assert.same({1,2,3,4}, List.range(4))
      assert.same({0,2,4,6,8}, List.range(0,8,2))
    end)


    it("supports fractional steps", function()
      local r = List.range(0,1,0.2)
      local expected = {0,0.2,0.4,0.6,0.8,1}
      assert.equal(#expected, #r)
      for i = 1, #expected do
        assert.near(expected[i], r[i], 1e-9)
      end
    end)

  end)



  describe("reduce()", function()

    it("reduces a list", function()
      assert.equal(45, List.range(0,9):reduce '+')
    end)

  end)



  describe("partition()", function()

    it("partitions a list by a function", function()
      local seq = List{0,1,2,3,4,5,6,7,8,9}
      local part = seq:partition(function(v) return v % 2 end)
      assert.same(List{0,2,4,6,8}, part[0])
      assert.same(List{1,3,5,7,9}, part[1])
    end)

  end)



  describe("foreach()", function()

    it("calls a function for each element", function()
      local caps = List()
      List('abcd'):foreach(function(v) caps:append(v:upper()) end)
      assert.same(List{'A','B','C','D'}, caps)
    end)

  end)



  describe("slice_assign()", function()

    it("replaces a slice", function()
      local ls = List{10,20,30,40}
      ls:slice_assign(2,3,{21,31})
      assert.same(List{10,21,31,40}, ls)
    end)

  end)



  describe("remove()", function()

    it("removes an element by index and returns the list", function()
      local ls = List{10,21,31,40}
      assert.same(List{10,31,40}, ls:remove(2))
    end)

  end)



  describe("clear()", function()

    it("empties the list", function()
      local ls = List{10,31,40}
      assert.same(List{}, ls:clear())
      assert.equal(0, ls:len())
    end)

  end)



  describe("split()", function()

    it("splits on whitespace by default", function()
      local s = 'here the dog is just a dog'
      assert.equal(List{'here', 'the', 'dog', 'is', 'just', 'a', 'dog'}, List.split(s))
    end)


    it("splits on a delimiter", function()
      assert.equal(List{'foo', 'bar', 'baz'}, List.split('foo;bar;baz', ';'))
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
