local tablex = require "pl.tablex"
local utils = require "pl.utils"
local L = utils.string_lambda



-- asserts that the order of elements returned by the iterator
-- matches the order of the elements in the list of {key, value} pairs.
local function assert_iter_order(iter, l)
  local i = 0
  for k, v in iter do
    i = i + 1
    assert.equal(l[i][1], k)
    assert.equal(l[i][2], v)
  end
  assert.equal(#l, i)
end



describe("pl.tablex", function()

  describe("copy()", function()

    it("returns a shallow copy", function()
      assert.same({10,20,30}, tablex.copy {10,20,30})
    end)

  end)



  describe("deepcopy()", function()

    it("returns a deep copy", function()
      local t = {10,20,{30,40}}
      local result = tablex.deepcopy(t)
      assert.same({10,20,{30,40}}, result)
      assert.not_equal(t, result)
      assert.not_equal(t[3], result[3])
    end)


    it("copies tables with cycles", function()
      local t = {
        a = "hello",
        b = {
          c = "world"
        }
      }
      t.b.d = t.b

      local tcopy = {
        a = "hello",
        b = {
          c = "world"
        }
      }
      tcopy.b.d = tcopy.b

      local result = tablex.deepcopy(t)
      assert.same(tcopy, result)
      assert.equal(result.b, result.b.d)
      assert.not_equal(t.b, result.b)
    end)

  end)



  describe("pairmap()", function()

    it("maps a list", function()
      assert.same({10,20,30}, tablex.pairmap(function(i,v) return v end, {10,20,30}))
    end)


    it("returns keys using a string lambda", function()
      assert.is_true(tablex.compare_no_order(
        tablex.pairmap(L'_', {fred=10,bonzo=20}),
        {'fred','bonzo'}
      ))
    end)


    it("returns values of a map", function()
      assert.is_true(tablex.compare_no_order(
        tablex.pairmap(function(k,v) return v end, {fred=10,bonzo=20}),
        {10,20}
      ))
    end)


    it("uses the second return value as key", function()
      assert.is_true(tablex.compare_no_order(
        tablex.pairmap(function(i,v) return v,i end, {10,20,30}),
        {10,20,30}
      ))
      assert.same(
        {one={'one',1},two={'two',2}},
        tablex.pairmap(function(k,v) return {k,v},k end, {one=1,two=2})
      )
    end)


    it("accepts string lambdas", function()
      assert.same(
        {one={'one',1},two={'two',2}},
        tablex.pairmap(L'|k,v|{k,v},k', {one=1,two=2})
      )
    end)

  end)



  describe("map()", function()

    it("maps a function over a list", function()
      assert.same({100,400,900}, tablex.map(function(v) return v*v end, {10,20,30}))
    end)


    it("passes extra arguments to the function", function()
      -- can use the abbreviations provided by pl.operator
      assert.same({11,21,31}, tablex.map('+', {10,20,30}, 1))
    end)


    it("accepts string lambdas", function()
      assert.same({11,21,31}, tablex.map(L'_+1', {10,20,30}))
    end)

  end)



  describe("map2()", function()

    it("maps a function over two lists", function()
      assert.same({1,4,3}, tablex.map2(math.max, {1,2,3}, {0,4,2}))
    end)

  end)



  describe("mapn()", function()

    it("maps a function over an arbitrary number of lists", function()
      assert.same(
        {111,222,333},
        tablex.mapn(function(x,y,z) return x+y+z end, {1,2,3}, {10,20,30}, {100,200,300})
      )
      assert.same({100,200,300}, tablex.mapn(math.max, {1,20,300}, {10,2,3}, {100,200,100}))
    end)

  end)



  describe("count_map()", function()

    it("counts the occurrences of values", function()
      assert.same({foo = 2, bar = 1, baz = 1}, tablex.count_map({"foo", "bar", "foo", "baz"}))
    end)

  end)



  describe("zip()", function()

    it("zips lists together", function()
      assert.same({{10,100},{20,200},{30,300}}, tablex.zip({10,20,30}, {100,200,300}))
    end)

  end)



  describe("compare_no_order()", function()

    it("returns true for lists with the same elements", function()
      assert.equal(true, tablex.compare_no_order({1,2,3,4}, {2,1,4,3}))
    end)


    it("returns false for lists with different elements", function()
      assert.equal(false, tablex.compare_no_order({1,2,3,4}, {2,1,4,4}))
    end)

  end)



  describe("range()", function()

    it("returns a range of numbers", function()
      assert.same({}, tablex.range(10,9))
      assert.same({10}, tablex.range(10,10))
      assert.same({10,11}, tablex.range(10,11))
    end)

  end)



  describe("update()", function()

    it("inserts key-value pairs from the second table", function()
      local t1 = {one=1,two=2}
      local t2 = {three=3,two=20,four=4}
      assert.same({one=1,three=3,two=20,four=4}, tablex.update(t1, t2))
    end)

  end)



  describe("move()", function()

    -- the difference between move and icopy is that the second removes
    -- any extra elements in the destination after end of copy

    it("moves elements into the destination", function()
      assert.same({20,30,3,4,5,6}, tablex.move({1,2,3,4,5,6}, {20,30}))
    end)


    it("accepts a destination start index", function()
      assert.same({1,20,30,4,5,6}, tablex.move({1,2,3,4,5,6}, {20,30}, 2))
    end)


    it("accepts a source start index", function()
      assert.same({1,30,3,4,5,6}, tablex.move({1,2,3,4,5,6}, {20,30}, 2, 2))
    end)


    it("modifies the destination in place", function()
      local t = {1,2,3,4,5,6}
      tablex.move(t, {20,30}, 2, 1, 1)
      assert.same({1,20,3,4,5,6}, t)
    end)


    it("handles overlapping ranges in the same table", function()
      local t1 = {1,2,3,4,5,6,7,8,9,10}
      local t2 = tablex.copy(t1)
      local t3 = tablex.copy(t1)

      tablex.move(t1, t2, 4, 1, 4)
      tablex.move(t3, t3, 4, 1, 4)
      assert.same(t1, t3)
    end)

  end)



  describe("icopy()", function()

    it("copies elements and truncates the destination", function()
      -- 3rd arg is the index to start in the destination, defaults to 1
      assert.same({1,20,30}, tablex.icopy({1,2,3,4,5,6}, {20,30}, 2))
    end)


    it("copies a number of elements", function()
      -- 5th arg determines how many elements to copy (default size of source)
      assert.same({1,20}, tablex.icopy({1,2,3,4,5,6}, {20,30}, 2, 1, 1))
    end)


    it("accepts a source start index", function()
      -- 4th arg is where to start copying from the source
      assert.same({1,30}, tablex.icopy({1,2,3,4,5,6}, {20,30}, 2, 2, 1))
      assert.same({1,30}, tablex.icopy({1,2,3,4,5,6}, {20,30}, 2, 2))
    end)

  end)



  describe("insertvalues()", function()

    -- works like table.insert, but inserts a range of values from the given table

    it("inserts values at a position", function()
      assert.same({1,20,30,2,3,4,5,6}, tablex.insertvalues({1,2,3,4,5,6}, 2, {20,30}))
    end)


    it("appends values without a position", function()
      assert.same({1,2,3,4}, tablex.insertvalues({1,2}, {3,4}))
    end)

  end)



  describe("set()", function()

    it("sets a range of elements in place", function()
      local t = {1,2,3,4,5,6}
      tablex.move(t, {20,30}, 2, 1, 1)
      assert.same({1,20,3,4,5,6}, t)
      tablex.set(t, 0, 2, 3)
      assert.same({1,0,0,4,5,6}, t)
      tablex.insertvalues(t, 1, {10,20})
      assert.same({10,20,1,0,0,4,5,6}, t)
    end)

  end)



  describe("merge()", function()

    it("returns the intersection by default", function()
      assert.same({[3]=30}, tablex.merge({10,20,30}, {nil, nil, 30, 40}))
    end)


    it("returns the union when requested", function()
      assert.same({10,20,30,40}, tablex.merge({10,20,30}, {nil, nil, 30, 40}, true))
    end)

  end)



  describe("sort()", function()

    it("iterates in key order", function()
      local t = {a=10,b=9,c=8,d=7,e=6,f=5,g=4,h=3,i=2,j=1}
      assert_iter_order(
        tablex.sort(t),
        {{'a',10},{'b',9},{'c',8},{'d',7},{'e',6},{'f',5},{'g',4},{'h',3},{'i',2},{'j',1}})
    end)

  end)



  describe("sortv()", function()

    it("iterates in value order", function()
      local t = {a=10,b=9,c=8,d=7,e=6,f=5,g=4,h=3,i=2,j=1}
      assert_iter_order(
        tablex.sortv(t),
        {{'j',1},{'i',2},{'h',3},{'g',4},{'f',5},{'e',6},{'d',7},{'c',8},{'b',9},{'a',10}})
    end)

  end)



  describe("difference()", function()

    it("returns an empty table for equal tables", function()
      assert.same({}, tablex.difference({a = true, b = true}, {a = true, b = true}))
    end)


    it("handles false values", function()
      assert.same({}, tablex.difference({v = false}, {v = false}))
    end)


    it("returns the difference", function()
      assert.same({a=true}, tablex.difference({a = true}, {b = true}))
    end)


    it("returns the symmetric difference", function()
      assert.same({a=true,b=true}, tablex.difference({a = true}, {b = true}, true))
    end)

  end)



  describe("index_map()", function()

    it("maps values to indices", function()
      assert.same({[10]=1,[20]=2,[30]=3}, tablex.index_map({10,20,30}))
    end)


    it("returns multiple indices for repeated values", function()
      assert.same({[10]=1,[20]=2,[30]={3,4,5}}, tablex.index_map({10,20,30,30,30}))
    end)

  end)



  describe("reduce()", function()

    it("returns the initial value for an empty list", function()
      assert.equal(2, tablex.reduce('-', {}, 2))
    end)


    it("returns nil for an empty list without initial value", function()
      assert.is_nil(tablex.reduce('-', {}))
    end)


    it("reduces a list", function()
      assert.equal(-13, tablex.reduce('-', {1,2,3,4,5}))
    end)


    it("reduces a list with an initial value", function()
      assert.equal(-14, tablex.reduce('-', {1,2,3,4,5}, 1))
    end)


    it("accepts false as the initial value", function()
      local any_negative = function(acc, x) return acc or x < 0 end
      assert.is_false(tablex.reduce(any_negative, {1,2,3}, false))
      assert.is_true(tablex.reduce(any_negative, {1,-2,3}, false))
    end)


    it("keeps a false result for the first element", function()
      local all_positive = function(acc, x) return acc and x > 0 end
      assert.is_false(tablex.reduce(all_positive, {-1,2,3}, true))
    end)

  end)



  describe("compare()", function()

    it("compares empty tables", function()
      assert.equal(true, tablex.compare({}, {}, "=="))
    end)


    it("compares lists", function()
      assert.equal(true, tablex.compare({1,2,3}, {1,2,3}, "=="))
      assert.equal(false, tablex.compare({1,"hello",3}, {1,2,3}, "=="))
    end)


    it("only compares the list part", function()
      assert.equal(true, tablex.compare(
        {1,2,3, hello = "world"},
        {1,2,3},
        function(v1, v2) return v1 == v2 end))
    end)

  end)



  describe("rfind()", function()

    local lst



    before_each(function()
      lst = { "Rudolph", "the", "red-nose", "raindeer" }
    end)



    it("returns nil when not found", function()
      assert.is_nil(tablex.rfind(lst, "Santa"))
    end)


    it("returns the index of a value", function()
      assert.equal(4, tablex.rfind(lst, "raindeer"))
      assert.equal(1, tablex.rfind(lst, "Rudolph"))
    end)


    it("accepts a negative start index", function()
      assert.is_nil(tablex.rfind(lst, "raindeer", -2))
      assert.equal(2, tablex.rfind(lst, "the", -3))
      assert.is_nil(tablex.rfind(lst, "the", -30))
    end)


    it("returns the last matching index", function()
      assert.equal(3, tablex.rfind({10,10,10}, 10))
    end)

  end)



  describe("find_if()", function()

    local lst



    before_each(function()
      lst = { "Rudolph", true, false, 15 }
    end)



    it("finds values using an operator", function()
      assert.same({1, true}, {tablex.find_if(lst, "==", "Rudolph")})
      assert.same({2, true}, {tablex.find_if(lst, "==", true)})
      assert.same({3, true}, {tablex.find_if(lst, "==", false)})
      assert.same({4, true}, {tablex.find_if(lst, "==", 15)})
    end)


    it("returns the value returned by the comparison function", function()
      local cmp = function(v1, v2) return v1 == v2 and v2 end
      assert.same({1, "Rudolph"}, {tablex.find_if(lst, cmp, "Rudolph")})
      assert.same({2, true}, {tablex.find_if(lst, cmp, true)})
      assert.same({}, {tablex.find_if(lst, cmp, false)}) -- 'false' cannot be returned!
      assert.same({4, 15}, {tablex.find_if(lst, cmp, 15)})
    end)

  end)



  describe("map_named_method()", function()

    it("calls the named method on each object", function()
      local Car = {}
      Car.__index = Car
      function Car.new(car)
        return setmetatable(car or {}, Car)
      end
      Car.speed = 0
      function Car:faster(increase)
        self.speed = self.speed + (increase or 1)
        return self.speed
      end
      function Car:slower(self, decrease)
        self.speed = self.speed - (decrease or 1)
        return self.speed
      end

      local ferrari = Car.new{ name = "Ferrari" }
      local lamborghini = Car.new{ name = "Lamborghini", speed = 50 }
      local cars = { ferrari, lamborghini }

      assert.equal(0, ferrari.speed)
      assert.equal(50, lamborghini.speed)
      assert.same({10, 60}, tablex.map_named_method("faster", cars, 10))
      assert.equal(10, ferrari.speed)
      assert.equal(60, lamborghini.speed)
    end)

  end)



  describe("foreach()", function()

    it("calls the function for all elements", function()
      local lst = { "one", "two", "three", hello = "world" }
      tablex.foreach(lst, function(v, k, sep)
        lst[k] = tostring(k) .. sep .. v
      end, " = ")
      assert.same({"1 = one", "2 = two", "3 = three", hello = "hello = world"}, lst)
    end)

  end)



  describe("foreachi()", function()

    it("calls the function for list elements only", function()
      local lst = { "one", "two", "three", hello = "world" }
      tablex.foreachi(lst, function(v, k, sep)
        lst[k] = tostring(k) .. sep .. v
      end, " = ")
      assert.same({"1 = one", "2 = two", "3 = three", hello = "world"}, lst)
    end)

  end)



  describe("new()", function()

    it("creates a table filled with a value", function()
      assert.same({ "hi", "hi", "hi" }, tablex.new(3, "hi"))
    end)

  end)



  describe("search()", function()

    local t



    before_each(function()
      t = {
        penlight = {
          battery = {
            type = "AA",
            capacity = "1500mah",
          },
        },
        hello = {
          world = {
            also = "AA"
          }
        }
      }
    end)



    it("returns the path to a value", function()
      assert.equal("penlight.battery.capacity", tablex.search(t, "1500mah"))
    end)


    it("skips excluded tables", function()
      assert.equal("hello.world.also", tablex.search(t, "AA", {t.penlight}))
    end)


    it("returns nil when not found", function()
      assert.is_nil(tablex.search(t, "xxx"))
    end)

  end)



  describe("readonly()", function()

    local ro



    before_each(function()
      ro = tablex.readonly { 1,2,3, hello = "world" }
    end)



    it("errors on assignment", function()
      assert.equal(false, pcall(function() ro.hello = "hi there" end))
    end)


    it("protects the metatable", function()
      assert.equal(false, getmetatable(ro))
    end)


    it("supports the length operator", function()
      if utils.lua51 then
        pending("__len is not supported on tables in Lua 5.1")
        return
      end
      assert.equal(3, #ro)
    end)


    it("supports pairs()", function()
      if utils.lua51 then
        pending("__pairs is not supported in Lua 5.1")
        return
      end
      local r = {}
      for k,v in pairs(ro) do r[k] = v end
      assert.same({ 1,2,3, hello = "world" }, r)
    end)


    it("supports ipairs()", function()
      if utils.lua51 then
        pending("__ipairs is not supported in Lua 5.1")
        return
      end
      local r = {}
      for k,v in ipairs(ro) do r[k] = v end
      assert.same({ 1,2,3 }, r)
    end)

  end)

end)
