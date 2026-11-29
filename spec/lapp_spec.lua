local path = require("pl.path")



describe("pl.lapp", function()

  local lapp, saved_lapp, saved_arg, this_file

  -- parses `args` and compares the result with `expected`. Opened files are
  -- closed and replaced by the string "<file>".
  local function check(spec, args, expected)
    local result = lapp(spec, args)
    for k, v in pairs(result) do
      if type(v) == "userdata" then
        result[k]:close()
        result[k] = "<file>"
      end
    end
    assert.same(expected, result)
  end

  -- parses the global `arg` and checks the error message against a pattern
  local function check_error(spec, args, msg)
    _G.arg = args
    local ok, err = pcall(lapp, spec)
    assert.is_false(ok)
    assert.matches(msg, err)
  end

  -- checks that parsing `args` fails on a missing required parameter `name`
  local function missing(options, args, name)
    local success, message = pcall(lapp, options, args)
    local ending = "missing required parameter: " .. name
    assert.is_false(success, "expected missing parameter " .. name)
    assert.is_string(message)
    assert.equal(ending, message:sub(-#ending))
    assert.equal(saved_arg, _G.arg, "explicit arguments changed global arg")
  end

  before_each(function()
    saved_arg = _G.arg
    saved_lapp = package.loaded["pl.lapp"]
    package.loaded["pl.lapp"] = nil
    lapp = require("pl.lapp")
    -- force Lapp to throw an error, rather than just calling os.exit()
    lapp.show_usage_error = "throw"
    this_file = path.normpath("spec/lapp_spec.lua")
  end)


  after_each(function()
    _G.arg = saved_arg
    package.loaded["pl.lapp"] = saved_lapp
  end)



  describe("lapp()", function()

    local parmtest, simple, extended

    before_each(function()
      parmtest = [[
Testing 'array' parameter handling
    -o,--output... (string)
    -v...
]]
      simple = [[
Various flags and option types
    -p          A simple optional flag, defaults to false
    -q,--quiet  A simple flag with long name
    -o  (string)  A required option with argument
    <input> (default stdin)  Optional input file parameter...
]]
      extended = [[
    --foo (string default 1)
    -s,--speed (slow|medium|fast default medium)
    -n (1..10 default 1)
    -p print
    -v verbose
]]
    end)



    it("collects array parameters", function()
      check(parmtest, { "-o", "one" }, { output = { "one" }, v = { false } })
      check(parmtest, { "-o", "one", "-v" }, { output = { "one" }, v = { true } })
      check(parmtest, { "-o", "one", "-vv" }, { output = { "one" }, v = { true, true } })
      check(parmtest, { "-o", "one", "-o", "two" }, { output = { "one", "two" }, v = { false } })
    end)


    it("parses flags and options", function()
      check(simple,
        { "-o", "in" },
        { quiet = false, p = false, o = "in", input = "<file>", input_name = "stdin" })
    end)


    it("accepts '=' or ':' to separate a flag value", function()
      check(simple,
        { "-o=in" },
        { quiet = false, p = false, o = "in", input = "<file>", input_name = "stdin" })
      check(simple,
        { "-o:in" },
        { quiet = false, p = false, o = "in", input = "<file>", input_name = "stdin" })
    end)


    it("parses long options", function()
      check("    --open (string)\n", { "--open", "folder" }, { open = "folder" })
    end)


    it("opens a file for a long option", function()
      check("    --open (default stdin)\n",
        { "--open", this_file },
        { open = "<file>", open_name = this_file })
    end)


    it("collects variadic parameters", function()
      check("    <files...> (string) A bunch of files\n", { "one", "two" }, { files = { "one", "two" } })
    end)


    it("puts extra parameters in the array part", function()
      check("    <file> (string) A file\n", { "one", "two" }, { file = "one", "two" })
    end)


    it("uses defaults, enums and ranges", function()
      check(extended, {}, { foo = "1", speed = "medium", n = 1, p = false, v = false })
      check(extended, { "-pv" }, { foo = "1", speed = "medium", n = 1, p = true, v = true })
      check(extended, { "--foo", "2", "-s", "fast" }, { foo = "2", speed = "fast", n = 1, p = false, v = false })
      check(extended, { "--foo=2", "-s=fast", "-n2" }, { foo = "2", speed = "fast", n = 2, p = false, v = false })
    end)


    it("errors on a value not in the enum", function()
      check_error(extended, { "--speed", "massive" }, "value 'massive' not in slow|medium|fast")
    end)


    it("errors on a value that is not a number", function()
      check_error(extended, { "-n", "x" }, "unable to convert to number: x")
    end)


    it("errors on a value out of range", function()
      check_error(extended, { "-n", "12" }, "n out of range")
    end)


    it("accepts enum values with magic characters", function()
      local with_advanced_enum = [[
  -s  (test1|test2()|%a)
  -c  (1-2|2-3|cool[])
]]
      check(with_advanced_enum, { "-s", "test2()", "-c", "1-2" }, { s = "test2()", c = "1-2" })
      check(with_advanced_enum, { "-s", "test2()", "-c", "2-3" }, { s = "test2()", c = "2-3" })
      check(with_advanced_enum, { "-s", "%a", "-c", "2-3" }, { s = "%a", c = "2-3" })
    end)


    it("converts dashes in flag names to underscores", function()
      local with_dashes = [[
  --first-dash  dash
  --second-dash dash also
]]
      check(with_dashes, { "--first-dash" }, { first_dash = true, second_dash = false })
    end)


    it("accepts flags without a description", function()
      -- a one character description is not part of the flag name
      local undescribed = [[
    -p
    -q,--quiet
    --verbose
    --all a
]]
      check(undescribed, {}, { p = false, quiet = false, verbose = false, all = false })
      check(undescribed, { "-p", "-q", "--verbose", "--all" }, { p = true, quiet = true, verbose = true, all = true })
    end)


    it("does not require optional parameters", function()
      local optional = [[
  -p (optional string)
]]
      check(optional, { "-p", "test" }, { p = "test" })
      check(optional, {}, {})
    end)


    it("accepts a true default for boolean flags", function()
      local false_flag = [[
    -g group results
    -f (default true) force result
]]
      check(false_flag, {}, { f = true, g = false })
      check(false_flag, { "-g", "-f" }, { f = false, g = true })
    end)


    it("stops parsing at '--'", function()
      local false_flag = [[
    -g group results
    -f (default true) force result
]]
      check(false_flag, { "-g", "--" }, { f = true, g = true })
      check(false_flag, { "-g", "--", "-a", "frodo" }, { f = true, g = true; "-a", "frodo" })
    end)


    it("opens a default output file", function()
      check("    -f (file-out default stdout)\n", {}, { f = "<file>", f_name = "stdout" })
    end)


    it("prefixes names of positional arguments starting with a digit", function()
      local numbered_pos_args = [[
    <arg1>     (string)
    <arg2>     (string)
    <3arg3>    (string)
]]
      check(numbered_pos_args, { "1", "2", "3" }, { arg1 = "1", arg2 = "2", _arg3 = "3" })
    end)


    it("accepts values directly after short flags", function()
      local short_args = [[
    -n (default 10)
    -I,--include (string)
]]
      check(short_args, { "-Ifrodo", "-n5" }, { include = "frodo", n = 5 })
      check(short_args, { "-I/usr/local/lua/5.1" }, { include = "/usr/local/lua/5.1", n = 10 })
    end)


    it("reports missing positional parameters in declaration order", function()
      local positionals = [[
            <first> (string)
            <second> (string)
        ]]
      missing(positionals, {}, "first")
      missing(positionals, { "one" }, "second")
      missing("<second> (string)\n<first> (string)\n", {}, "second")
      local three = "<zeta> (string)\n<alpha> (string)\n<middle> (string)\n"
      missing(three, {}, "zeta")
      missing(three, { "one" }, "alpha")
      missing(three, { "one", "two" }, "middle")
    end)


    it("reports missing parameters consistently on repeated calls", function()
      local positionals = [[
            <first> (string)
            <second> (string)
        ]]
      local three = "<zeta> (string)\n<alpha> (string)\n<middle> (string)\n"
      for _ = 1, 3 do
        missing(three, {}, "zeta")
        missing(positionals, { "one" }, "second")
      end
    end)


    it("reports missing named parameters in declaration order", function()
      local named = [[
            --optional (default fallback)
            -z,--zulu (string)
            <first> (string)
            -a,--alpha (string)
        ]]
      missing(named, {}, "zulu")
      missing(named, { "-z", "Z" }, "first")
      missing(named, { "-z", "Z", "P" }, "alpha")
      missing(named, { "--alpha", "A" }, "zulu")
    end)


    it("reports a missing parameter before a variadic one", function()
      local variadic = "<head> (string)\n<tail...> (optional string)\n--mode (default safe)\n"
      missing(variadic, {}, "head")
      local values = lapp(variadic, { "H", "T1", "T2" })
      assert.equal("H", values.head)
      assert.equal("safe", values.mode)
      assert.same({ "T1", "T2" }, values.tail)
    end)


    it("opens stdin as default file with explicit empty arguments", function()
      local values = lapp("--open (default stdin)\n", {})
      assert.equal(io.stdin, values.open)
      assert.equal("stdin", values.open_name)
    end)

  end)



  describe("callback", function()

    it("is called for each parameter", function()
      local calls = {}
      lapp.callback = function(param, arg)
        table.insert(calls, { param, arg })
      end
      check([[
Various flags and option types
    -p          A simple optional flag, defaults to false
    -q,--quiet  A simple flag with long name
    -o  (string)  A required option with argument
    <input> (default stdin)  Optional input file parameter...
]],
        { "-o", "help", "-q", this_file },
        { quiet = true, p = false, o = "help", input = "<file>", input_name = this_file })
      assert.same({
        { "o", "help" },
        { "quiet", "-q" },
        { "input", this_file },
      }, calls)
    end)


    it("is called with the long names of parameters", function()
      local named = [[
            --optional (default fallback)
            -z,--zulu (string)
            <first> (string)
            -a,--alpha (string)
        ]]
      local calls = {}
      lapp.callback = function(parameter, value)
        calls[#calls + 1] = { parameter, value }
      end
      local values = lapp(named, { "-a", "A", "--zulu", "Z", "P" })
      assert.equal("fallback", values.optional)
      assert.equal("Z", values.zulu)
      assert.equal("P", values.first)
      assert.equal("A", values.alpha)
      assert.is_nil(values.z)
      assert.is_nil(values.a)
      assert.same({
        { "alpha", "A" },
        { "zulu", "Z" },
        { "first", "P" },
      }, calls)
    end)

  end)



  describe("add_type()", function()

    local addtype

    before_each(function()
      local tablex = require("pl.tablex")
      local utils = require("pl.utils")
      addtype = [[
  -l (intlist) List of items
]]
      lapp.add_type("intlist",
        function(x)
          return tablex.imap(tonumber, utils.split(x, "%s*,%s*"))
        end,
        function(x)
          for _, v in ipairs(x) do
            lapp.assert(math.ceil(v) == v, "not an integer!")
          end
        end)
    end)



    it("converts values of a custom type", function()
      check(addtype, { "-l", "1,2,3" }, { l = { 1, 2, 3 } })
    end)


    it("checks the constraint of a custom type", function()
      check_error(addtype, { "-l", "1.5,2,3" }, "not an integer!")
    end)

  end)



  describe("slack", function()

    it("allows multi-character short flags", function()
      -- Note that in _any case_ flags may contain hyphens, but these are turned
      -- into underscores for convenience.
      lapp.slack = true
      local spec = [[
Does some calculations
   -vs,--video-set              (string)             Use the German road sign dataset
   -w,--width              (default 256)        Width of the video
   -h,--height             (default 144)        Height of the video
   -t,--time               (default 10)         Seconds of video to process
   -sk,--seek               (default 0)          Seek number of seconds
   -dbg                   Debug!
]]
      assert.same({
        video_set = 200,
        time = 10,
        height = 144,
        seek = 1,
        dbg = false,
        width = 256
      }, lapp(spec, { "-vs", 200, "-sk", 1 }))
    end)

  end)

end)
