local pretty = require("pl.pretty")

describe("pl.pretty", function ()

  describe("number()", function ()

    it("should format memory", function ()
      local function assert_memory (expected, input)
        assert.is.equal(expected, pretty.number(input, "M"))
      end
      assert_memory("123B", 123)
      assert_memory("1.2KiB", 1234)
      assert_memory("10.0KiB", 10*1024)
      assert_memory("1.0MiB", 1024*1024)
      assert_memory("1.0GiB", 1024*1024*1024)
    end)


    it("should format postfixes", function ()
      local function assert_postfix(expected, input)
        assert.is.equal(expected, pretty.number(input, "N", 2))
      end
      assert_postfix("123", 123)
      assert_postfix("1.23K", 1234)
      assert_postfix("10.24K", 10*1024)
      assert_postfix("1.05M", 1024*1024)
      assert_postfix("1.07B", 1024*1024*1024)
    end)


    it("should format postfixes", function ()
      local function assert_separator(expected, input)
        assert.is.equal(expected, pretty.number(input, "T"))
      end
      assert_separator('123', 123)
      assert_separator('1,234', 1234)
      assert_separator('12,345', 12345)
      assert_separator('123,456', 123456)
      assert_separator('1,234,567', 1234567)
      assert_separator('12,345,678', 12345678)
    end)

  end)



  describe("read()", function ()

    it("reads back the output of write()", function ()
      local t1 = {
        'one','two','three',{1,2,3},
        alpha=1,beta=2,gamma=3,['&']=true,[0]=false,
        _fred = {true,true},
        s = [[
hello dolly
you're so fine
]]
      }
      local t2, err = pretty.read(pretty.write(t1))
      assert.is_nil(err)
      assert.same(t1, t2)
    end)


    it("reads keywords as keys", function ()
      assert.truthy(pretty.read [[
  {
	['function'] = true,
	['do'] = true,
  }
]])
      assert.truthy(pretty.read [[
  {
    ['function'] = true,
    ['do'] = "no function here...",
  }
]])
    end)


    it("returns an error on functions", function ()
      local _, err = pretty.read [[
  {
    ['function'] = true,
    ['do'] = function() return end
  }
]]
      assert.matches('cannot have functions in table definition', err)
    end)


    it("returns an error on string methods", function ()
      -- string functions called implicitly as methods
      local _, err = pretty.read [[
{s = ('woo'):gsub('w','wwwwww'):gsub('w','wwwwww')}
]]
      assert.matches((_VERSION ~= "Lua 5.2") and 'attempt to index a string value'
                     or "attempt to index constant 'woo'", err)
    end)

  end)



  describe("load()", function ()

    it("loads assignments, allowing comments", function ()
      local res = pretty.load([[
-- comments are ok
a = 2
bonzo = 'dog'
t = {1,2,3}
]])
      assert.same({a=2,bonzo='dog',t={1,2,3}}, res)
    end)


    it("returns an error on loops in paranoid mode", function ()
      local _, err = pretty.load([[
k = 0
for i = 1,1e12 do k = k + 1 end
]],{},true)
      assert.matches('looping not allowed', err)
    end)

  end)



  describe("write()", function ()

    it("writes no spaces with an empty space argument", function ()
      local tbl = { "a", 2, "c", false, 23, 453, "poot", 34 }
      assert.equal([[{"a",2,"c",false,23,453,"poot",34}]], pretty.write(tbl, ""))
    end)


    it("prevents cycles", function ()
      local t1,t2 = {},{}
      t1[1] = t1
      assert.equal([[{<cycle>}]], pretty.write(t1,""))
      t1[1],t1[2],t2[1] = 42,t2,t1
      assert.equal([[{42,{<cycle>}}]], pretty.write(t1,""))
    end)


    it("does not report a table occurring twice as a cycle", function ()
      local t1,t2 = {},{}
      t1[1],t1[2] = t2,t2
      assert.equal([[{{},{}}]], pretty.write(t1,""))
    end)


    it("writes keys that are no number or string", function ()
      local t1 = { [true] = "boolean", [false] = "untrue", a = "a", b = "b", [1] = 1, [0] = 0 }
      assert.equal([[{1,["false"]="untrue",["true"]="boolean",a="a",b="b",[0]=0}]], pretty.write(t1,""))
    end)


    it("formats numbers", function ()
      assert.equal("{Inf,-Inf,NaN,1,0.5}", pretty.write({1/0, -1/0, 0/0, 1, 1/2}, ""))
      if _VERSION == "Lua 5.3" or _VERSION == "Lua 5.4" then
        assert.equal("{1.0}", pretty.write({1.0}, ""))
      else
        assert.equal("{1}", pretty.write({1.0}, ""))
      end
    end)


    it("formats large floats and integers", function ()
      local float = 1e100
      local max_int = 9007199254740991 -- 1 << 53 - 1
      local min_int = -9007199254740991

      assert.equal("1.0e+100", pretty.write(float))
      if _VERSION == "Lua 5.3" or _VERSION == "Lua 5.4" then
        --There is no way to portably format with %d before 5.3
        assert.equal("-9007199254740994", pretty.write(min_int - 3))
        assert.equal("9007199254740994", pretty.write(max_int + 3))
        assert.equal("-9007199254740991", pretty.write(min_int))
        assert.equal("9007199254740991", pretty.write(max_int))
      end
    end)


    it("does not crash on a table used as its own key", function ()
      -- issue #203, item 3
      local t = {}; t[t] = 1
      assert.has_no.errors(function() pretty.write(t) end)
    end)


    it("does not fail if an __index metamethod raises an error", function ()
      -- issue #257, only applies to 5.3+ where iterators respect metamethods
      local t = setmetatable({},{
        __index = function(self, key)
          error("oops... couldn't find " .. tostring(key))
        end
      })
      assert.equal("{\n}", pretty.write(t))
    end)

  end)



  describe("output functions", function ()

    -- exercise the documented output forms without opening any files
    local utils
    local original_print, original_writefile
    local printed, writes
    local t, all

    local function get_values()
      return t, "second value"
    end

    before_each(function ()
      utils = require("pl.utils")
      original_print, original_writefile = _G.print, utils.writefile
      printed, writes = {}, {}
      _G.print = function(s) printed[#printed + 1] = s end
      utils.writefile = function(name, s)
        writes[#writes + 1] = { name, s }
        return true
      end
      t = { answer = 42 }
      all = pretty.write({ ["arg 1"] = t, ["arg 2"] = "second value" })
    end)


    after_each(function ()
      _G.print, utils.writefile = original_print, original_writefile
    end)



    describe("dump()", function ()

      it("prints a table", function ()
        local first = get_values()
        pretty.dump(first)
        pretty.dump((get_values()))
        assert.same({ pretty.write(t), pretty.write(t) }, printed)
        assert.equal(0, #writes)
      end)


      it("writes a table to a file", function ()
        pretty.dump(t, "output.txt")
        assert.same({ { "output.txt", pretty.write(t) } }, writes)
        assert.equal(0, #printed)
      end)

    end)



    describe("debug()", function ()

      it("prints all arguments", function ()
        pretty.debug(get_values())
        assert.same({ all }, printed)
        assert.equal(0, #writes)
      end)

    end)



    describe("__call()", function ()

      it("prints all arguments", function ()
        pretty(get_values())
        assert.same({ all }, printed)
        assert.equal(0, #writes)
      end)

    end)

  end)

end)
