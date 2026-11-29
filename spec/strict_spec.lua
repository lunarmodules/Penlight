-- Requiring 'pl.strict' makes the global table strict, and `make_all_strict(_G)`
-- would patch every global table, including the ones used by busted. So these
-- tests never require it directly. Instead the module is loaded into a sandbox
-- environment that acts as its global table, and test code is loaded as chunks
-- in that same sandbox (a loaded chunk is a "main" chunk, a function is not).



describe("pl.strict", function()

  local compat, utils
  local env      -- sandbox global table
  local strict   -- pl.strict as loaded in the sandbox
  local run      -- runs a chunk of code in the sandbox



  before_each(function()
    compat = require "pl.compat"
    utils = require "pl.utils"

    env = setmetatable({}, { __index = _G })
    env._G = env
    -- make sure modules loaded in the sandbox get the sandboxed 'pl.strict'
    env.require = function(name)
      if name == "pl.strict" then
        return strict
      end
      return require(name)
    end

    run = function(code, name, ...)
      local chunk = assert(compat.load(code, name or "=main", "t", env))
      return chunk(...)
    end

    local filename = assert(package.searchpath("pl.strict", package.path))
    strict = run(assert(utils.readfile(filename)), "@" .. filename)
  end)



  describe("global table", function()

    it("errors on reading an undeclared global", function()
      -- in strict mode, you must assign to a global first, even if just nil.
      local f = run [[
        return function()
          print(x)
          print 'ok?'
        end
      ]]
      assert.error_matches(f, "variable 'x' is not declared")
    end)


    it("errors on assigning an undeclared global outside the main chunk", function()
      -- can assign to globals in main (or from C extensions) but not anywhere else!
      local f = run [[
        return function()
          Boo = 3
        end
      ]]
      assert.error_matches(f, "assign to undeclared global 'Boo'")
    end)


    it("allows assigning declared globals from anywhere", function()
      run [[
        Boo = true
        Boo2 = nil
      ]]
      -- once declared, you can assign to globals from anywhere
      local f = run [[
        return function()
          Boo = 42
          Boo2 = 6*7
        end
      ]]
      assert.has_no.errors(f)
      assert.equal(42, rawget(env, "Boo"))
      assert.equal(42, rawget(env, "Boo2"))
    end)

  end)



  describe("module()", function()

    it("creates a strict module", function()
      -- a module may use strict.module() to generate a similarly strict
      -- environment (see spec/fixtures/lua/mymod.lua)
      run [[ Boo = true ]] -- mymod assigns to this declared global
      local filename = "./spec/fixtures/lua/mymod.lua"
      local M = run(assert(utils.readfile(filename)), "@" .. filename, "mymod")

      -- these are fine
      assert.has_no.errors(function() M.answer() end)
      assert.has_no.errors(function() M.question() end)

      -- spelling mistakes become errors...
      assert.error_matches(function()
        print(M.Answer())
      end, "variable 'Answer' is not declared in 'mymod'")
    end)


    it("makes a table strict, allowing predeclared fields", function()
      local testmodule = {
        hello = function() return "supremacy" end
      }
      -- make strict and allow extra field "world"
      strict.module("my_test", testmodule, { world = true })

      assert.equal("supremacy", testmodule.hello())
      assert.error_matches(function()
        print(testmodule.not_allowed_key)
      end, "variable 'not_allowed_key' is not declared in 'my_test'")

      assert.is_nil(testmodule.world)
      testmodule.world = "supremacy"
      assert.equal("supremacy", testmodule.world)
    end)


    it("respects an existing __newindex method", function()
      local mod1 = strict.module("mod1", setmetatable(
        {
          hello = "world",
        }, {
          __newindex = function(self, key, value)
            if key == "Lua" then
              rawset(self, key, value)
            end
          end,
        }
      ))
      assert.equal("world", mod1.hello)
      mod1.Lua = "hello world"
      assert.equal("hello world", mod1.Lua)
      assert.error_matches(function()
        print(mod1.not_allowed_key)
      end, "variable 'not_allowed_key' is not declared in 'mod1'")
    end)


    it("respects an existing __index method", function()
      local mod1 = strict.module("mod1", setmetatable(
        {
          hello = "world",
        }, {
          __index = function(self, key)
            if key == "Lua" then
              return "rocks"
            end
          end,
        }
      ))
      assert.equal("world", mod1.hello)
      assert.equal("rocks", mod1.Lua)
      assert.error_matches(function()
        print(mod1.not_allowed_key)
      end, "variable 'not_allowed_key' is not declared in 'mod1'")
    end)


    it("respects an existing __index table", function()
      local mod1 = strict.module("mod1", setmetatable(
        {
          hello = "world",
        }, {
          __index = {
            Lua = "rocks!"
          }
        }
      ))
      assert.equal("world", mod1.hello)
      assert.equal("rocks!", mod1.Lua)
      assert.error_matches(function()
        print(mod1.not_allowed_key)
      end, "variable 'not_allowed_key' is not declared in 'mod1'")
    end)

  end)



  describe("make_all_strict()", function()

    it("makes all tables in a table strict", function()
      -- use a copy of 'math', so the real one is not patched
      local math_copy = {}
      for k, v in pairs(math) do
        math_copy[k] = v
      end
      rawset(env, "math", math_copy)

      -- for the extra paranoid, you can choose to make all global tables strict...
      strict.make_all_strict(env)

      local f = run [[
        return function()
          print(math.sine(1.2))
        end
      ]]
      assert.error_matches(f, "variable 'sine' is not declared in 'math'")
    end)

  end)



  describe("closed_module()", function()

    it("returns a new strict table that receives writes to the original", function()
      local testmodule = {
        hello = function() return "supremacy" end
      }
      local M = strict.closed_module(testmodule, "my_test")

      -- read access to original is granted, but not to the new one
      assert.equal("supremacy", testmodule.hello())
      assert.error_matches(function()
        print(M.hello())
      end, "variable 'hello' is not declared in 'my_test'")

      -- write access to both is granted
      testmodule.world = "domination"
      M.world = "domination"

      -- read access to set field in original is granted, but not set
      assert.is_nil(testmodule.world)
      assert.equal("domination", M.world)
    end)

  end)

end)
