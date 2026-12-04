local input = require "pl.input"
local seq = require "pl.seq"
local utils = require "pl.utils"
local stringio = require "pl.stringio"
local unpack = utils.unpack

local L = utils.string_lambda
local S = seq.list
local C = seq.copy
local C2 = seq.copy2



describe("pl.seq", function()

  describe("sum()", function()

    it("sums a sequence", function()
      assert.equal(150, seq.sum(input.numbers '10 20 30 40 50'))
    end)

  end)



  describe("copy()", function()

    it("copies a sequence into a list", function()
      local x,y = unpack(C(input.numbers('10 20')))
      assert.equal(10, x)
      assert.equal(20, y)
    end)

  end)



  describe("copy2()", function()

    it("copies a double-valued sequence into a list of pairs", function()
      assert.same({{1,10},{2,20},{3,30}}, C2(ipairs{10,20,30}))
    end)


    it("copies fields from input", function()
      local res = C2(input.fields({1,2},',','1,10\n2,20\n3,30\n'))
      assert.same({{1,10},{2,20},{3,30}}, res)
    end)

  end)



  describe("filter()", function()

    it("accepts a plain table", function()
      assert.same({1,10,2}, seq.copy(seq.filter({1,-2,10,-1,2}, '>', 0)))
    end)


    it("filters using greater_than()", function()
      assert.same({20,15}, seq.copy(seq.filter(seq.list{10,20,5,15},seq.greater_than(10))))
    end)


    it("filters using less_than()", function()
      assert.same({10,5}, seq.copy(seq.filter(seq.list{10,20,5,15},seq.less_than(15))))
    end)


    it("filters using equal_to()", function()
      assert.equal(2, #C(seq.filter(seq.list{10,20,5,10,15},seq.equal_to(10))))
      assert.equal(2, #seq{'green','yellow','red','blue','red'}:filter(seq.equal_to'red'):copy())
    end)


    it("filters using matching()", function()
      assert.same(
        {'apple','pineapple'},
        seq{'apple','orange','pineapple'}:filter(seq.matching'apple'):copy()
      )
    end)

  end)



  describe("sort()", function()

    it("sorts the keys of a table", function()
      assert.same({11,17,23}, C(seq.sort(seq.keys{[11] = true, [17]= true, [23] = true})))
    end)

  end)



  describe("range()", function()

    it("returns a range of numbers", function()
      assert.same({2,3,4,5}, C(seq.range(2,5)))
    end)

  end)



  describe("reduce()", function()

    it("reduces a table", function()
      assert.equal(-13, seq.reduce('-',{1,2,3,4,5}))
    end)


    it("reduces a sequence", function()
      assert.equal(120, seq {1,2,3,4,5}:reduce ('*'))
    end)


    it("reduces with an initial value", function()
      assert.equal(57, seq {1,2,3,4,5}:reduce ('+', 42))
    end)


    it("reduces a short sequence", function()
      assert.equal(7, seq {7}:reduce ('+'))
      assert.equal(8, seq {5}:reduce ('/', 40))
    end)


    it("reduces an empty sequence", function()
      assert.equal(42, seq {}:reduce ('+', 42))
      assert.is_nil(seq {}:reduce ('-'))
    end)

  end)



  describe("count()", function()

    it("counts the elements matching a predicate", function()
      assert.equal(2, seq.count(S{10,20,30,40},L'|x| x > 20'))
    end)

  end)



  describe("zip()", function()

    it("zips two lists", function()
      assert.same({{1,10},{2,20},{3,30}}, C2(seq.zip({1,2,3},{10,20,30})))
    end)

  end)



  describe("splice()", function()

    it("concatenates two sequences", function()
      assert.same({10,20,30,40}, C(seq.splice({10,20},{30,40})))
    end)

  end)



  describe("map()", function()

    it("maps a function over a table", function()
      assert.same({3,2}, C(seq.map(L'#_',{'one','tw'})))
    end)


    it("maps a function over a sequence", function()
      assert.same({11,21,31}, seq{10,20,30}:map(L'_+1'):copy())
    end)

  end)



  describe("last()", function()

    it("returns pairs of the current and previous value", function()
      assert.same({{20,10},{30,20}}, C2(seq.last{10,20,30}))
    end)


    it("returns nothing for short sequences", function()
      assert.same({}, C2(seq.last{40}))
      assert.same({}, C2(seq.last{}))
    end)

  end)



  describe("method chaining", function()

    it("calls string methods on the elements", function()
      assert.same({'ONE','TWO'}, seq{'one','two'}:upper():copy())
    end)

  end)



  describe("skip()", function()

    it("skips elements", function()
      assert.same({'two','three'}, seq{'one','two','three'}:skip(1):copy())
    end)


    it("returns an empty sequence when skipping past the end", function()
      assert.same({}, seq{'one','two','three'}:skip(4):copy())
    end)


    it("accepts a plain table", function()
      assert.same({'two','three'}, seq.copy(seq.skip({'one','two','three'}, 1)))
      assert.same({}, seq.copy(seq.skip({'one','two','three'}, 4)))
    end)

  end)



  describe("take()", function()

    it("takes elements", function()
      assert.same({7,8,9}, seq{7,8,9,10}:take(3):copy())
    end)


    it("takes all elements when taking past the end", function()
      assert.same({7,8,9,10}, seq{7,8,9,10}:take(6):copy())
    end)


    it("returns an empty sequence for zero or negative counts", function()
      assert.same({}, seq{7,8,9,10}:take(0):copy())
      assert.same({}, seq{7,8,9,10}:take(-1):copy())
    end)

  end)



  describe("random()", function()

    local l, u



    setup(function()
      l, u = 50, 100
    end)



    it("returns numbers in a range", function()
      local rand_seq = seq(seq.random(7, l, u))
      assert.equal(7, #rand_seq:filter(seq.less_than(u+1)):filter(seq.greater_than(l-1)):copy())
    end)


    it("returns numbers up to a maximum", function()
      local rand_seq = seq(seq.random(7, u))
      assert.equal(7, #rand_seq:filter(seq.less_than(u+1)):filter(seq.greater_than(0)):copy())
    end)


    it("returns numbers between 0 and 1", function()
      local rand_seq = seq(seq.random(7))
      assert.equal(7, #rand_seq:filter(seq.less_than(1)):filter(seq.greater_than(0)):copy())
    end)

  end)



  describe("minmax()", function()

    it("returns the minimum and maximum", function()
      local test = {275,127,286,590,961,687,802,453,705,182}
      assert.same({127,961}, C(seq.sort{seq(test):minmax()}))
    end)

  end)



  describe("enum()", function()

    it("returns index-value pairs", function()
      local test = {275,127,286,590,961,687,802,453,705,182}
      assert.same(
        {{1,275},{2,127},{3,286},{4,590},{5,961}},
        seq(test):take(5):enum():copy_tuples()
      )
    end)

  end)



  describe("unique()", function()

    it("returns unique values", function()
      assert.same({1,2,3}, C(seq.unique(seq.list{1,2,3,2,1})))
    end)

  end)



  describe("printall()", function()

    local iowrite



    before_each(function()
      iowrite = io.write
    end)


    after_each(function()
      io.write = iowrite -- luacheck: ignore 122
    end)



    it("writes all values formatted", function()
      local test = {275,127,286,590,961,687,802,453,705,182}
      local actualstr = {}
      local expectedstr = "275.00 127.00 286.00 590.00 961.00 687.00 802.00\n"..
                          "453.00 705.00 182.00 \n"
      local function proxywrite_printall(head, ...)
        table.insert(actualstr, tostring(head))
        if select('#', ...) == 0 then return true end
        return proxywrite_printall(...)
      end

      io.write = proxywrite_printall -- luacheck: ignore 122
      seq(test):printall(nil,nil,'%.2f')
      io.write = iowrite -- luacheck: ignore 122
      assert.equal(expectedstr, table.concat(actualstr))
    end)

  end)



  describe("lines()", function()

    it("accepts format specifiers", function()
      -- seq.lines may take format specifiers if using Lua 5.2, or a 5.2-compatible
      -- file object like that returned by stringio.
      local f = stringio.open '1 2 3 4'
      assert.same({1,2,3,4}, seq.lines(f,'*n'):copy())
    end)

  end)



  describe("seq()", function()

    it("accepts an iterator consisting of a function and an object", function()
      -- as returned e.g. by lfs.dir()
      local function my_iter(T)
        local idx = 0
        return function(self)
          idx = idx + 1
          return self[idx]
        end,
        T
      end

      assert.same({10,20,30}, seq(my_iter{10,20,30}):copy())
    end)

  end)

end)
