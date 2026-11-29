local app = require("pl.app")
local utils = require("pl.utils")
local path = require("pl.path")



describe("pl.app", function ()

  local cmd

  -- writes the Lua code in a temporary script and runs it in a separate
  -- interpreter. Returns the results of `utils.executeex`.
  local function run_script(s, fname)
    local tmpname = path.tmpname()
    if fname then
      tmpname = path.join(path.dirname(tmpname), fname)
    end
    assert(utils.writefile(tmpname, s))
    local success, code, stdout, stderr = utils.executeex(cmd .. " " .. tmpname)
    os.remove(tmpname)
    return success, code, stdout, stderr
  end

  setup(function()
    local _, lua = app.lua()
    cmd = lua .. " " .. utils.quote_arg({ "-e", "package.path=[[./lua/?.lua;./lua/?/init.lua;]]..package.path" })
    if package.loaded["luacov.runner"] then
      -- collect coverage in the child process as well
      cmd = cmd .. " " .. utils.quote_arg({ "-e", "pcall(require, 'luacov')" })
    end
  end)



  describe("script_name()", function ()

    it("returns the script name", function ()
      local _, _, stdout, stderr = run_script([[
        print(require("pl.app").script_name())
      ]], "justsomescriptname.lua")
      assert.equal("", stderr)
      assert.equal("justsomescriptname.lua\n", stdout:match("(justsome.+)$"))
    end)


    it("returns an error without a script name", function ()
      local _, _, stdout, stderr = run_script([[
        arg[0] = nil  -- simulate no scriptname
        local name, err = require("pl.app").script_name()
        io.stdout:write(tostring(name))
        io.stderr:write(err)
      ]])
      assert.matches("No script name found", stderr, 1, true)
      assert.equal("nil", stdout)
    end)


    it("returns an error without an arg table", function ()
      local _, _, stdout, stderr = run_script([[
        arg = nil  -- simulate no arg table
        local name, err = require("pl.app").script_name()
        io.stdout:write(tostring(name))
        io.stderr:write(err)
      ]])
      assert.matches("No script name found", stderr, 1, true)
      assert.equal("nil", stdout)
    end)

  end)



  describe("require_here()", function ()

    local cd

    before_each(function()
      cd = path.currentdir()
    end)



    it("prefixes the current directory for a plain script name", function ()
      local _, _, stdout, stderr = run_script([[
        arg[0] = "justsomescriptname.lua"
        local p = package.path
        require("pl.app").require_here()
        print(package.path:sub(1, -#p-1))
      ]])
      assert.equal("", stderr)
      stdout = path.normcase(stdout)
      assert.matches(path.normcase(cd .. "/?.lua;"), stdout, 1, true)
      assert.matches(path.normcase(cd .. "/?/init.lua;"), stdout, 1, true)
    end)


    it("appends a relative base path", function ()
      local _, _, stdout, stderr = run_script([[
        arg[0] = "justsomescriptname.lua"
        local p = package.path
        require("pl.app").require_here("basepath/to/somewhere")
        print(package.path:sub(1, -#p-1))
      ]])
      assert.equal("", stderr)
      stdout = path.normcase(stdout)
      assert.matches(path.normcase(cd .. "/basepath/to/somewhere/?.lua;"), stdout, 1, true)
      assert.matches(path.normcase(cd .. "/basepath/to/somewhere/?/init.lua;"), stdout, 1, true)
    end)


    it("uses an absolute base path", function ()
      local _, _, stdout, stderr = run_script([[
        arg[0] = "justsomescriptname.lua"
        local p = package.path
        require("pl.app").require_here("/basepath/to/somewhere")
        print(package.path:sub(1, -#p-1))
      ]])
      assert.equal("", stderr)
      stdout = path.normcase(stdout)
      assert.equal(path.normcase("/basepath/to/somewhere/?.lua;/basepath/to/somewhere/?/init.lua;\n"), stdout)
    end)


    it("resolves a script name with a relative path", function ()
      local _, _, stdout, stderr = run_script([[
        arg[0] = "relative/prefix/justsomescriptname.lua"
        local p = package.path
        require("pl.app").require_here()
        print(package.path:sub(1, -#p-1))
        os.exit()
      ]])
      assert.equal("", stderr)
      stdout = path.normcase(stdout)
      assert.matches(path.normcase(cd .. "/relative/prefix/?.lua;"), stdout, 1, true)
      assert.matches(path.normcase(cd .. "/relative/prefix/?/init.lua;"), stdout, 1, true)
    end)


    it("uses a script name with an absolute path", function ()
      local _, _, stdout, stderr = run_script([[
        arg[0] = "/fixed/justsomescriptname.lua"
        local p = package.path
        require("pl.app").require_here()
        print(package.path:sub(1, -#p-1))
      ]])
      assert.equal("", stderr)
      stdout = path.normcase(stdout)
      assert.equal(path.normcase("/fixed/?.lua;/fixed/?/init.lua;\n"), stdout)
    end)



    describe("with a symlinked script", function ()

      local tadir, scrl, linkdir

      before_each(function()
        tadir = path.normcase(path.join(cd, "spec", "fixtures", "test-app"))
        scrl = path.tmpname()
        linkdir = path.normcase(path.dirname(scrl))
        os.remove(scrl)
        assert(require("lfs").link(path.join(tadir, "require_here-link-target.lua"), scrl, true))
      end)


      after_each(function()
        os.remove(scrl)
      end)



      it("looks beside the target of the link", function ()
        local _, _, stdout = utils.executeex(cmd .. " " .. scrl)
        stdout = path.normcase(stdout)
        assert.matches(path.normcase(path.join(tadir, "?.lua;")), stdout, 1, true)
        assert.matches(path.normcase(path.join(tadir, "?/init.lua;")), stdout, 1, true)
        assert.not_matches(path.normcase(path.join(linkdir, "?.lua;")), stdout, 1, true)
        assert.not_matches(path.normcase(path.join(linkdir, "?/init.lua;")), stdout, 1, true)
      end)


      it("looks beside the link with 'nofollow'", function ()
        local _, _, stdout = utils.executeex(cmd .. " " .. scrl .. " x")
        stdout = path.normcase(stdout)
        assert.not_matches(path.normcase(path.join(tadir, "?.lua;")), stdout, 1, true)
        assert.not_matches(path.normcase(path.join(tadir, "?/init.lua;")), stdout, 1, true)
        assert.matches(path.normcase(path.join(linkdir, "?.lua;")), stdout, 1, true)
        assert.matches(path.normcase(path.join(linkdir, "?/init.lua;")), stdout, 1, true)
      end)

    end)

  end)



  describe("appfile()", function ()

    local fname

    before_each(function()
      fname = path.normcase(path.expanduser("~/.justsomescriptname_for_penlight_testing/filename.data"))
    end)


    after_each(function()
      path.rmdir(path.dirname(fname))
    end)



    it("returns a file in the application directory and creates it", function ()
      local _, _, stdout, stderr = run_script([[
        arg[0] = "some/path/justsomescriptname_for_penlight_testing.lua"
        print(require("pl.app").appfile("filename.data"))
      ]])
      assert.equal("", stderr)
      assert.equal(fname .. "\n", path.normcase(stdout))
      assert.is_true(path.isdir(path.dirname(fname)))
    end)

  end)



  describe("lua()", function ()

    it("returns the interpreter and options of a script", function ()
      local _, _, stdout, stderr = run_script([[
        arg[0] = "justsomescriptname.lua"
        local a,b = require("pl.app").lua()
        print(a)
      ]])
      assert.equal("", stderr)
      assert.equal(cmd .. "\n", stdout)
    end)


    it("is reusable to invoke Lua", function ()
      local ok, _, code = os.execute(app.lua() .. ' -e "os.exit(0)"')
      -- Lua 5.1 returns the status directly; later versions return a status triple.
      assert.is_true(ok == 0 or (ok == true and code == 0))
    end)



    describe("with a synthetic command line", function ()

      local saved_arg

      before_each(function ()
        saved_arg = _G.arg
      end)


      after_each(function ()
        _G.arg = saved_arg
      end)



      it("returns only the interpreter and its options", function ()
        local exe = "path with spaces/lua"
        _G.arg = {
          [-4] = exe, [-3] = "-lpl.path", [-2] = "-e", [-1] = "n = 1",
          [0] = "script.lua", [1] = "script argument",
        }

        local command, executable = app.lua()
        assert.are.equal(utils.quote_arg(exe) .. " -lpl.path -e " .. utils.quote_arg("n = 1"), command)
        assert.are.equal(exe, executable)
      end)


      it("returns the interpreter when there are no options", function ()
        _G.arg = { [-1] = "lua", [0] = "script.lua" }
        local command, executable = app.lua()
        assert.are.equal("lua", command)
        assert.are.equal("lua", executable)
      end)


      it("reports when there is no main program", function ()
        _G.arg = nil
        local command, err = app.lua()
        assert.is_nil(command)
        assert.are.equal("not in a main program", err)
      end)

    end)

  end)



  describe("platform()", function ()

    -- TODO: Find a reliable alternate way to determine platform to check that
    -- this is returning the right answer, not just any old answer.
    it("returns a valid platform", function ()
      local platforms = { Linux = true, OSX = true, Windows = true }
      local detected = app.platform()
      assert.is.truthy(platforms[detected])
    end)

  end)



  describe("parse_args()", function ()

    it("returns an error when a value is missing", function ()
      local t, s = app.parse_args(utils.split("-a -b"), { a = true })
      assert.is_nil(t)
      assert.equal("no value for 'a'", s)
    end)


    it("accepts space separated values", function ()
      local t, s = app.parse_args(utils.split("-a -b value -c"), { b = true })
      assert.same({ a = true, b = "value", c = true }, t)
      assert.same({}, s)
    end)


    it("accepts flags with values as a list", function ()
      local t, s = app.parse_args(utils.split("-a -b value -c"), { "b" })
      assert.same({ a = true, b = "value", c = true }, t)
      assert.same({}, s)
    end)


    it("returns an error when a value is missing at the end", function ()
      local t, s = app.parse_args(utils.split("-a -b"), { "b" })
      assert.is_nil(t)
      assert.equal("no value for 'b'", s)
    end)


    it("returns an error on an unknown flag", function ()
      local t, s = app.parse_args(utils.split("-a -b value -c"), { b = true }, { "b", "c" })
      assert.is_nil(t)
      assert.equal("unknown flag 'a'", s)
    end)


    it("accepts a ':' separated value for flags without a value", function ()
      local t, s = app.parse_args(utils.split("-a -b:value"), {})
      assert.same({ a = true, b = "value" }, t)
      assert.same({}, s)
    end)


    it("parses values with spaces, ':', '=' and multiple ':' or '='", function ()
      local t, s = app.parse_args(utils.split("-a value -b value:one=two -c=value2:2"), { "a", "b", "c" })
      assert.same({
        a = "value",
        b = "value:one=two",
        c = "value2:2",
      }, t)
      assert.same({}, s)
    end)


    it("parses many values, duplicates and parameters", function ()
      local args = utils.split(
        "-a -b -cde --long1 --ff:ffvalue --gg=ggvalue -h:hvalue -i=ivalue " ..
        "-i=2ndvalue param -i:3rdvalue -j1 -k2 -1:hello remaining values")
      local t, s = app.parse_args(args)
      assert.same({
        i = "3rdvalue",
        ["1"] = "hello",
        ff = "ffvalue",
        long1 = true,
        c = true,
        b = true,
        gg = "ggvalue",
        j = "1",
        k = "2",
        d = true,
        h = "hvalue",
        a = true,
        e = true
      }, t)
      assert.same({
        "param",
        "remaining",
        "values"
      }, s)
    end)


    it("reports valid flags by their aliases", function ()
      local t, s = app.parse_args(utils.split("-a -b value -e -f3"), {
        "b",
        f = true,
      }, {
        bully = "b",   -- b with value will be reported as 'bully', alias as string
        a = true,      -- hash-type value
        c = { "d", "e" }, -- e will be reported as c, aliases as list/table
      })
      assert.same({
        a = true,
        bully = "value",
        c = true,
        f = "3",
      }, t)
      assert.same({}, s)
    end)


    it("returns an error on an unknown flag in a chain of short ones", function ()
      local t, s = app.parse_args(utils.split("-b value -cd"), { b = true }, { "b", "c" })
      assert.is_nil(t)
      assert.equal("unknown flag 'd'", s)
    end)


    it("converts a flag in a chain of short ones to its alias", function ()
      local t, s = app.parse_args(utils.split("-dbc"), nil, { "d", full_name = "b", "c" })
      assert.same({
        full_name = true,  -- specified as b in a chain of short ones
        c = true,
        d = true,
      }, t)
      assert.same({}, s)
    end)

  end)

end)
