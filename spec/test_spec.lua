-- the `#` operator honours `__len` on tables only from Lua 5.2 onwards
local has_len_mm = #setmetatable({}, { __len = function() return 1 end }) == 1

local function len_it(desc, ...)
  if has_len_mm then
    it(desc, ...)
  else
    pending("Skip test, tables have no __len metamethod: " .. desc, ...)
  end
end



describe("pl.test", function()

  local test, utils
  local old_error_handler
  local failures    -- calls to the error handler, recorded by `record_failure`

  -- replacement error handler; records the failure instead of exiting
  local function record_failure(file, line, got_text, needed_text, msg)
    failures[#failures + 1] = {
      file = file,
      line = line,
      got = got_text,
      needed = needed_text,
      msg = msg,
    }
  end

  setup(function()
    test = require("pl.test")
    utils = require("pl.utils")
  end)


  before_each(function()
    failures = {}
    old_error_handler = test.error_handler
    test.error_handler = record_failure
  end)


  after_each(function()
    test.error_handler = old_error_handler
  end)



  describe("asserteq()", function()

    it("passes on equal values", function()
      test.asserteq(1, 1)
      test.asserteq("hello", "hello")
      test.asserteq(nil, nil)
      assert.same({}, failures)
    end)


    it("passes on tables with equal contents", function()
      test.asserteq({ 1, 2, { a = "x" } }, { 1, 2, { a = "x" } })
      assert.same({}, failures)
    end)


    it("passes on numbers within the tolerance", function()
      test.asserteq(1.2, 1.19, 0.02)
      test.asserteq({ 1.2, 2.0 }, { 1.19, 2.01 }, 0.02)
      assert.same({}, failures)
    end)


    it("fails on numbers outside the tolerance", function()
      test.asserteq(1.2, 1.1, 0.02)
      assert.equal(1, #failures)
    end)


    it("fails on different values", function()
      test.asserteq(1, 2)
      assert.equal(1, #failures)
      assert.equal("1", failures[1].got)
      assert.equal("2", failures[1].needed)
      assert.is_nil(failures[1].msg)
    end)


    it("fails on tables with different contents", function()
      test.asserteq({ 1, 2 }, { 1, 3 })
      assert.equal(1, #failures)
    end)


    it("quotes strings in the failure report", function()
      test.asserteq("a", "b")
      assert.equal('"a"', failures[1].got)
      assert.equal('"b"', failures[1].needed)
    end)


    it("reports the file and line of the caller", function()
      local line = debug.getinfo(1, "l").currentline + 1
      test.asserteq(1, 2)
      assert.matches("test_spec%.lua$", failures[1].file)
      assert.equal(line, failures[1].line)
    end)


    it("reports a caller further up the stack with 'where'", function()
      local function check(x, y)
        test.asserteq(x, y, nil, 1)
      end
      local line = debug.getinfo(1, "l").currentline + 1
      check(1, 2)
      assert.equal(line, failures[1].line)
    end)

  end)



  describe("asserteq2()", function()

    it("passes when both pairs are equal", function()
      test.asserteq2(1, "a", 1, "a")
      assert.same({}, failures)
    end)


    it("fails for each pair that differs", function()
      test.asserteq2(1, "a", 2, "a")
      assert.equal(1, #failures)
      assert.equal("1", failures[1].got)
      assert.equal("2", failures[1].needed)

      failures = {}
      test.asserteq2(1, "a", 2, "b")
      assert.equal(2, #failures)
    end)

  end)



  describe("assertmatch()", function()

    it("passes when the string matches the pattern", function()
      test.assertmatch("hello world", "^hello")
      assert.same({}, failures)
    end)


    it("fails when the string does not match the pattern", function()
      test.assertmatch("hello world", "^world")
      assert.equal(1, #failures)
      assert.equal('"hello world"', failures[1].got)
      assert.equal('"^world"', failures[1].needed)
      assert.equal("these strings did not match", failures[1].msg)
    end)

  end)



  describe("assertraise()", function()

    it("passes when the function raises a matching error", function()
      test.assertraise(function() error("bad input") end, "bad input")
      assert.same({}, failures)
    end)


    it("calls a function with arguments from a table", function()
      test.assertraise({ error, "custom failure" }, "custom failure")
      assert.same({}, failures)
    end)


    it("fails when the error does not match", function()
      test.assertraise(function() error("bad input") end, "other error")
      assert.equal(1, #failures)
      assert.equal("these errors did not match", failures[1].msg)
    end)


    it("fails when the function does not raise an error", function()
      test.assertraise(function() end, "bad input")
      assert.equal(1, #failures)
      assert.equal("these errors did not match", failures[1].msg)
    end)

  end)



  describe("complain()", function()

    it("calls the error handler with the values and message", function()
      local function check()
        test.complain({ 1 }, 2, "custom message")
      end
      local line = debug.getinfo(1, "l").currentline + 1
      check()
      assert.equal(1, #failures)
      assert.equal(line, failures[1].line)
      assert.equal("{\n [1] = 1\n}", failures[1].got)
      assert.equal("2", failures[1].needed)
      assert.equal("custom message", failures[1].msg)
    end)

  end)



  describe("error_handler()", function()

    local old_stderr, old_quit
    local written, quit_args

    before_each(function()
      -- restore the default handler, but capture its output and exit
      test.error_handler = old_error_handler
      written = {}
      old_stderr = io.stderr
      io.stderr = {     -- luacheck: ignore
        write = function(_, ...)
          for _, s in ipairs({ ... }) do
            written[#written + 1] = s
          end
        end,
      }
      old_quit = utils.quit
      utils.quit = function(...)
        quit_args = utils.pack(...)
      end
    end)


    after_each(function()
      io.stderr = old_stderr    -- luacheck: ignore
      utils.quit = old_quit
    end)



    it("writes the failure to stderr and quits", function()
      test.error_handler("/some/dir/file.lua", 12, "1", "2")
      local output = table.concat(written)
      assert.equal("file.lua:12: assertion failed\ngot:\t1\nneeded:\t2\n", output)
      assert.same(utils.pack(1, "these values were not equal"), quit_args)
    end)


    it("quits with the given message", function()
      test.error_handler("file.lua", 1, "1", "2", "custom message")
      assert.same(utils.pack(1, "custom message"), quit_args)
    end)

  end)



  describe("tuple()", function()

    it("compares equal to a tuple with the same values", function()
      assert.is_true(test.tuple(1, "a", nil) == test.tuple(1, "a", nil))
      assert.is_true(test.tuple() == test.tuple())
    end)


    it("compares different to a tuple with other values", function()
      assert.is_false(test.tuple(1, "a") == test.tuple(1, "b"))
    end)


    it("compares different to a tuple with a different length", function()
      assert.is_false(test.tuple(1, nil) == test.tuple(1))
    end)


    it("stores the number of values, including nils", function()
      local t = test.tuple(1, nil, 3, nil)
      assert.equal(4, t.n)
    end)


    len_it("reports the number of values, including nils, with #", function()
      assert.equal(4, #test.tuple(1, nil, 3, nil))
    end)


    it("unpacks the values", function()
      local a, b, c = test.tuple(1, nil, "x"):unpack()
      assert.equal(1, a)
      assert.is_nil(b)
      assert.equal("x", c)
    end)


    it("converts to a string", function()
      assert.equal('tuple(1, nil, "a")', tostring(test.tuple(1, nil, "a")))
      assert.equal("tuple()", tostring(test.tuple()))
    end)


    it("can be compared using asserteq()", function()
      test.asserteq(test.tuple(("ab"):find("a")), test.tuple(1, 1))
      assert.same({}, failures)
    end)

  end)



  describe("timer()", function()

    local old_printf
    local printed

    before_each(function()
      old_printf = utils.printf
      printed = nil
      utils.printf = function(fmt, ...)
        printed = fmt:format(...)
      end
    end)


    after_each(function()
      utils.printf = old_printf
    end)



    it("calls the function n times with the arguments", function()
      local calls = {}
      test.timer("timing", 3, function(...)
        calls[#calls + 1] = utils.pack(...)
      end, "a", "b")
      assert.equal(3, #calls)
      assert.same(utils.pack("a", "b"), calls[3])
    end)


    it("reports the message and the time taken", function()
      test.timer("timing", 1, function() end)
      assert.matches("^timing: took +%d+%.%d%d sec\n$", printed)
    end)

  end)

end)
