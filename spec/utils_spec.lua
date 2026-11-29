local utils = require("pl.utils")

-- conditional it/pending blocks per platform
local function nix_it(desc, ...)
  if package.config:sub(1,1) == "\\" then
    pending("Skip test on Windows: " .. desc, ...)
  else
    it(desc, ...)
  end
end
local function win_it(desc, ...)
  if package.config:sub(1,1) == "\\" then
    it(desc, ...)
  else
    pending("Skip test on Unix: " .. desc, ...)
  end
end

-- runs a Lua snippet in a separate interpreter, using the Penlight sources
-- from this repository. Returns the results of `utils.executeex`.
local function run_lua(code)
  local quote = utils.quote_arg
  local cmd = require("pl.app").lua() ..
    " -e " .. quote("package.path=[[./lua/?.lua;./lua/?/init.lua;]]..package.path")
  if package.loaded["luacov.runner"] then
    -- collect coverage in the child process as well
    cmd = cmd .. " -e " .. quote("pcall(require, 'luacov')")
  end
  cmd = cmd .. " -e " .. quote(code)
  return utils.executeex(cmd)
end

-- exit code of a Lua process calling `os.exit(-1)`
local function minus_one_exit_code()
  return utils.is_windows and -1 or 255
end



describe("pl.utils", function()

  describe("quit()", function()

    it("exits with -1 and writes the message to stderr", function()
      local success, code, stdout, stderr = run_lua("require([[pl.utils]]).quit([[hello world]])")
      assert.is_false(success)
      assert.equal(minus_one_exit_code(), code)
      assert.equal("", stdout)
      assert.equal("hello world\n", stderr)
    end)


    it("exits with the given code", function()
      local success, code, stdout, stderr = run_lua("require([[pl.utils]]).quit(2, [[hello world]])")
      assert.is_false(success)
      assert.equal(2, code)
      assert.equal("", stdout)
      assert.equal("hello world\n", stderr)
    end)


    it("formats the message", function()
      local success, code, stdout, stderr = run_lua("require([[pl.utils]]).quit(2, [[hello %s]], 42)")
      assert.is_false(success)
      assert.equal(2, code)
      assert.equal("", stdout)
      assert.equal("hello 42\n", stderr)
    end)


    it("writes nothing without a message", function()
      local success, code, stdout, stderr = run_lua("require([[pl.utils]]).quit(2)")
      assert.is_false(success)
      assert.equal(2, code)
      assert.equal("", stdout)
      assert.equal("", stderr)
    end)

  end)



  describe("import()", function()

    local added

    before_each(function()
      added = {}
      for k in pairs(math) do
        if rawget(_G, k) == nil then
          added[#added + 1] = k
        end
      end
    end)


    after_each(function()
      for _, k in ipairs(added) do
        rawset(_G, k, nil)
      end
    end)



    it("imports module tables into the global table", function()
      utils.import(math)
      assert.equal("function", type(_G.sin))
      assert.equal("function", type(_G.abs))
    end)

  end)



  describe("patterns", function()

    it("matches floats, integers and identifiers", function()
      local P = utils.patterns
      assert.is_not_nil(("+0.1e10"):match(P.FLOAT))
      assert.is_not_nil(("-23430"):match(P.INTEGER))
      assert.is_not_nil(("my_little_pony99"):match(P.IDEN))
    end)

  end)



  describe("escape()", function()

    it("escapes magic characters", function()
      assert.equal("%[a%]", utils.escape("[a]"))
      assert.equal("%$%(bonzo%)", utils.escape("$(bonzo)"))
    end)

  end)



  describe("split()", function()

    it("splits on whitespace by default", function()
      assert.same({ "hello", "dolly" }, utils.split("hello dolly"))
    end)


    it("splits on a delimiter", function()
      assert.same({ "hello", "dolly" }, utils.split("hello,dolly", ","))
    end)


    it("drops a trailing empty field", function()
      assert.same({ "hello", "dolly" }, utils.split("hello,dolly,", ","))
    end)

  end)



  describe("splitv()", function()

    it("returns the fields as multiple values", function()
      assert.same({ "hello", "dolly" }, { utils.splitv("hello:dolly", ":") })
    end)


    it("honours the maximum number of fields", function()
      assert.same({ "hello", "dolly:parton" }, { utils.splitv("hello:dolly:parton", ":", false, 2) })
    end)


    it("splits on a pattern", function()
      assert.same({ "hello", "dolly", "parton" }, { utils.splitv("hello=dolly:parton", "[:=]") })
      assert.same({ "hello", "dolly:parton" }, { utils.splitv("hello=dolly:parton", "[:=]", false, 2) })
    end)

  end)



  describe("array_tostring()", function()

    it("converts values to strings", function()
      assert.same({ "1", "2", "3" }, utils.array_tostring({ 1, 2, 3 }))
    end)


    it("writes into an existing table", function()
      local tmp = {}
      utils.array_tostring({ 1, 2, 3 }, tmp)
      assert.same({ "1", "2", "3" }, tmp)
    end)

  end)



  describe("memoize()", function()

    it("calls the function only once per argument", function()
      local count = 0
      local f = utils.memoize(function(x)
        count = count + 1
        return x * x
      end)
      assert.equal(4, f(2))
      assert.equal(100, f(10))
      assert.equal(4, f(2))
      assert.equal(2, count)
    end)

  end)



  describe("string_lambda()", function()

    it("creates functions with named arguments", function()
      local L = utils.string_lambda
      assert.equal("h", L"|x| x:sub(1,1)"("hello"))
      assert.equal(8, L"|x,y| x - y"(10, 2))
    end)


    it("accepts the '_' form for a single argument", function()
      assert.equal(8, utils.string_lambda("2 * _")(4))
    end)


    it("is usable throughout Penlight", function()
      local List = require("pl.List")
      assert.same({ 11, 21, 31 }, List({ 10, 20, 30 }):map("_+1"))
    end)

  end)



  describe("function_arg()", function()

    it("accepts functions", function()
      local f = utils.function_arg(1, function(x) return x + 1 end)
      assert.equal(11, f(10))
    end)


    it("accepts string lambdas", function()
      local f = utils.function_arg(1, "_ + 1")
      assert.equal(11, f(10))
    end)


    it("errors on non-callable tables", function()
      assert.error_matches(function()
        utils.function_arg(1, {})
      end, "not a callable object")
    end)


    it("errors on other types", function()
      assert.error_matches(function()
        utils.function_arg(1, 0)
      end, "must be callable")
    end)

  end)



  describe("bind1()", function()

    it("binds the first argument", function()
      local f = utils.bind1(function(x, y) return x - y end, 10)
      assert.equal(8, f(2))
    end)

  end)



  describe("bind2()", function()

    it("binds the second argument", function()
      local f = utils.bind2(function(x, y) return x - y end, 2)
      assert.equal(8, f(10))
    end)

  end)



  describe("is_type()", function()

    it("checks the type name of values without a metatable", function()
      assert.is_true(utils.is_type("one", "string"))
      assert.is_true(utils.is_type({}, "table"))
    end)


    it("checks the metatable of objects", function()
      local List = require("pl.List")
      assert.is_true(utils.is_type(List({ 10, 20, 30 }), List))
    end)

  end)



  describe("load()", function()

    after_each(function()
      _G.a = nil
    end)



    it("loads a chunk", function()
      local chunk = utils.load("return 42")
      assert.equal(42, chunk())
    end)


    it("uses the global environment by default", function()
      local chunk = utils.load("a = 42")
      chunk()
      assert.equal(42, _G.a)
    end)


    it("uses the given environment", function()
      local t = {}
      local chunk = utils.load("b = 42", "<str>", "t", t)
      chunk()
      assert.equal(42, t.b)
    end)


    it("reads values from the given environment", function()
      local chunk = utils.load("return x+y", "tmp", "t", { x = 1, y = 2 })
      assert.equal(3, chunk())
    end)


    it("refuses a binary chunk in text mode", function()
      local f = string.dump(function() end)
      local _, err = utils.load(f, "tmp", "t")
      assert.matches("attempt to load", err)
    end)


    it("returns an error on a syntax error", function()
      local chunk, err = utils.load("a = ?", "<str>")
      assert.is_nil(chunk)
      assert.matches([[[string "<str>"]:1: unexpected symbol near '?']], err, 1, true)
    end)

  end)



  describe("quote_arg()", function()

    it("does not quote plain arguments", function()
      assert.equal("foo", utils.quote_arg("foo"))
    end)


    win_it("quotes arguments for Windows", function()
      assert.equal('^"^"', utils.quote_arg(""))
      assert.equal('^"', utils.quote_arg('"'))
      assert.equal([[^" \\^"]], utils.quote_arg([[ \]]))
      assert.equal([[^"foo\\ bar\\\\\^" baz\\^"]], utils.quote_arg([[foo\\ bar\\" baz\]]))
      assert.equal([[^"^%path^% ^^^^^!()^"]], utils.quote_arg("%path% ^^!()"))
    end)


    nix_it("quotes arguments for Unix", function()
      assert.equal("''", utils.quote_arg(""))
      assert.equal([[''\''']], utils.quote_arg("'"))
      assert.equal([[''\''a\'\''b']], utils.quote_arg([['a\'b]]))
    end)

  end)



  describe("pack()", function()

    it("counts all arguments, including trailing nils", function()
      local t = utils.pack(nil, nil, "hello", nil)
      assert.equal(4, t.n)
    end)

  end)



  describe("unpack()", function()

    it("unpacks up to 'n', including nils", function()
      local t = utils.pack(nil, nil, "hello", nil)
      local arg1, arg2, arg3, arg4 = utils.unpack(t)
      assert.is_nil(arg1)
      assert.is_nil(arg2)
      assert.equal("hello", arg3)
      assert.is_nil(arg4)
    end)


    it("unpacks a plain array", function()
      local a, b = utils.unpack({ 10, "wow" })
      assert.equal(10, a)
      assert.equal("wow", b)
    end)

  end)



  describe("assert_arg()", function()

    it("errors with the message of a failing condition", function()
      local ok, err = pcall(function()
        utils.assert_arg(4, '!@#$%^&*', 'string', require("pl.path").isdir, 'not a directory')
      end)
      assert.is_false(ok)
      assert.equal("argument 4: '!@#$%^&*' not a directory", err:match("(argument .+)$"))
    end)


    it("errors on a wrong type", function()
      local ok, err = pcall(function()
        utils.assert_arg(1, "hello", "table")
      end)
      assert.is_false(ok)
      assert.equal("argument 1 expected a 'table', got a 'string'", err:match("(argument .+)$"))
    end)


    it("returns the value if valid", function()
      local ok, value = pcall(function()
        return utils.assert_arg(1, "hello", "string")
      end)
      assert.is_true(ok)
      assert.equal("hello", value)
    end)

  end)



  describe("assert_string()", function()

    it("errors on a non-string", function()
      local ok, err = pcall(utils.assert_string, 2, 5)
      assert.is_false(ok)
      assert.equal("argument 2 expected a 'string', got a 'number'", err:match("(argument .+)$"))
    end)


    it("returns the value if valid", function()
      assert.equal("5", utils.assert_string(2, "5"))
    end)

  end)



  describe("printf()", function()

    it("prints without a template", function()
      local success, code, stdout, stderr = run_lua("require([[pl.utils]]).printf([[hello world]])")
      assert.is_true(success)
      assert.equal(0, code)
      assert.equal("hello world", stdout)
      assert.equal("", stderr)
    end)


    it("prints with a template", function()
      local success, code, stdout, stderr = run_lua("require([[pl.utils]]).printf([[hello %s]], [[world]])")
      assert.is_true(success)
      assert.equal(0, code)
      assert.equal("hello world", stdout)
      assert.equal("", stderr)
    end)


    it("errors on a bad template", function()
      local success, code, stdout, stderr = run_lua("require([[pl.utils]]).printf(42)")
      assert.is_false(success)
      assert.equal(1, code)
      assert.equal("", stdout)
      assert.matches("argument 1 expected a 'string', got a 'number'", stderr, 1, true)
    end)

  end)



  describe("on_error()", function()

    after_each(function()
      utils.on_error("default")
    end)



    it("makes raise() return nil and the error in 'default' mode", function()
      utils.on_error("default")
      local ok, err = utils.raise("some error")
      assert.is_nil(ok)
      assert.equal("some error", err)
    end)


    it("returns an error on a bad mode in 'default' mode", function()
      utils.on_error("default")
      local ok, err = pcall(utils.on_error, "bad one")
      assert.is_false(ok)
      assert.equal("Bad argument expected string; 'default', 'quit', or 'error'. Got 'bad one'", err)
    end)


    it("makes raise() throw in 'error' mode", function()
      utils.on_error("error")
      local ok, err = pcall(utils.raise, "some error")
      assert.is_false(ok)
      assert.equal("some error", err)
    end)


    it("throws on a bad mode in 'error' mode", function()
      utils.on_error("error")
      local ok, err = pcall(utils.on_error, "bad one")
      assert.is_false(ok)
      assert.matches("Bad argument expected string; 'default', 'quit', or 'error'. Got 'bad one'", err, 1, true)
    end)


    it("makes raise() quit in 'quit' mode", function()
      assert.has_no_error(function() utils.on_error("quit") end)
      local success, code, stdout, stderr = run_lua(
        "local u=require([[pl.utils]]) u.on_error([[quit]]) u.raise([[some error]])")
      assert.is_false(success)
      assert.equal(minus_one_exit_code(), code)
      assert.equal("", stdout)
      assert.equal("some error\n", stderr)
    end)


    it("quits on a bad mode in 'quit' mode", function()
      local success, code, stdout, stderr = run_lua(
        "local u=require([[pl.utils]]) u.on_error([[quit]]) u.on_error([[bad one]])")
      assert.is_false(success)
      assert.equal(minus_one_exit_code(), code)
      assert.equal("", stdout)
      assert.equal("Bad argument expected string; 'default', 'quit', or 'error'. Got 'bad one'\n", stderr)
    end)

  end)



  describe("readlines()", function()

    it("returns the lines of a file", function()
      local lines = utils.readlines("spec/utils_spec.lua")
      assert.equal("table", type(lines))
      local v = "some extraordinary string this is only in this file for test purposes so we can go and find it"
      local found = false
      for _, line in ipairs(lines) do
        if line:find(v) then
          found = true
          break
        end
      end
      assert.is_true(found)
    end)

  end)



  describe("executeex()", function()

    -- { command, success, exit code }
    local win_exits = {
      { "exit",       true,      0 },
      { "exit 0",     true,      0 },
      { "exit 1",     false,     1 },
      { "exit 13",    false,    13 },
      { "exit 255",   false,   255 },
      { "exit 256",   false,   256 },
      { "exit 257",   false,   257 },
      { "exit 3809",  false,  3809 },
      { "exit -1",    false,    -1 },
      { "exit -13",   false,   -13 },
      { "exit -255",  false,  -255 },
      { "exit -256",  false,  -256 },
      { "exit -257",  false,  -257 },
      { "exit -3809", false, -3809 },
    }
    local nix_exits = {
      { "exit",       true,      0 },
      { "exit 0",     true,      0 },
      { "exit 1",     false,     1 },
      { "exit 13",    false,    13 },
      { "exit 255",   false,   255 },
      -- on posix anything other than 0-255 is undefined
      { "exit 256",   true,      0 },
      { "exit 257",   false,     1 },
      { "exit 3809",  false,   225 },
    }

    for _, case in ipairs(win_exits) do
      win_it("returns exit code " .. case[3] .. " for '" .. case[1] .. "' on Windows", function()
        assert.same({ case[2], case[3], "", "" }, { utils.executeex(case[1]) })
      end)
    end

    for _, case in ipairs(nix_exits) do
      nix_it("returns exit code " .. case[3] .. " for '" .. case[1] .. "' on Unix", function()
        assert.same({ case[2], case[3], "", "" }, { utils.executeex(case[1]) })
      end)
    end


    it("captures stdout", function()
      local eol = utils.is_windows and " \n" or "\n"
      assert.same({ true, 0, "stdout" .. eol, "" }, { utils.executeex("echo stdout") })
    end)


    it("captures stderr", function()
      local eol = utils.is_windows and " \n" or "\n"
      assert.same({ true, 0, "", "stderr" .. eol }, { utils.executeex("(echo stderr 1>&2)") })
    end)


    it("captures stdout and stderr", function()
      local eol = utils.is_windows and " \n" or "\n"
      assert.same({ true, 0, "stdout" .. eol, "stderr" .. eol },
                  { utils.executeex("(echo stdout && (echo stderr 1>&2))") })
    end)

  end)



  describe("execute()", function()

    it("returns true and 0 on success", function()
      local _, lua = require("pl.app").lua()
      local ok, code = utils.execute(lua .. " -v")
      assert.is_true(ok)
      assert.equal(0, code)
    end)


    it("returns false on failure", function()
      assert.is_false(utils.execute("most-likely-nonexistent-command"))
    end)

  end)



  describe("table.pack()", function()

    it("is available and sets 'n'", function()
      local t = table.pack(1, nil, "hello")
      assert.equal(3, t.n)
      assert.equal(1, t[1])
      assert.equal("hello", t[3])
    end)

  end)



  describe("package.searchpath()", function()

    local old_path

    before_each(function()
      old_path = package.path
      -- depends on ./?.lua being in the package.path
      if not package.path:find(".[/\\]%?") then
        package.path = "./?.lua;" .. package.path
      end
    end)


    after_each(function()
      package.path = old_path
    end)



    it("finds a module file", function()
      local found = package.searchpath("spec.utils_spec", package.path)
      assert.equal("./spec/utils_spec.lua", (found:gsub("\\", "/")))
    end)

  end)



  describe("setfenv()", function()

    it("sets the environment of a function", function()
      local function test()
        return X + Y + Z -- luacheck: ignore 113
      end
      local t = { X = 1, Y = 2, Z = 3 }
      utils.setfenv(test, t)
      assert.equal(6, test())
      t.X = 10
      assert.equal(15, test())
    end)


    it("sets the environment of the running function by level", function()
      local setfenv, getfenv = utils.setfenv, utils.getfenv
      local function test()
        local env = { x = 2 }
        setfenv(1, env)
        return env, getfenv(1), x -- luacheck: ignore 113
      end
      local env, current, x = test()
      assert.equal(env, current)
      assert.equal(2, x)
    end)

  end)

end)
