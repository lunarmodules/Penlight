-- package.searchpath is only injected by pl.compat on PUC Lua 5.1
local function it51(desc, ...)
  if _VERSION == "Lua 5.1" and not rawget(_G, "jit") then
    it(desc, ...)
  else
    pending("Skip test, only on PUC Lua 5.1: " .. desc, ...)
  end
end



describe("pl.compat", function()

  local compat



  before_each(function()
    compat = require "pl.compat"
  end)



  describe("load()", function()

    it("loads code from a generator function", function()
      local code_generator = coroutine.wrap(function()
        local result = {"ret", "urn \"Hello World!\""}
        for _,v in ipairs(result) do
          coroutine.yield(v)
        end
        coroutine.yield(nil)
      end)

      local f, err = compat.load(code_generator)
      assert.is_nil(err)
      assert.equal("Hello World!", f())
    end)

  end)



  describe("package.searchpath()", function()

    it51("finds a module on the path", function()
      assert.matches("lua[/\\]pl[/\\]compat", package.searchpath("pl.compat", package.path))
    end)


    it51("returns the files tried when not found", function()
      local path = "some/?/nice.path;another/?.path"
      local _, err = package.searchpath("my.file.name", path, ".", "/")
      assert.equal("\tno file 'some/my/file/name/nice.path'\n\tno file 'another/my/file/name.path'", err)
      _, err = package.searchpath("my/file/name", path, "/", ".")
      assert.equal("\tno file 'some/my.file.name/nice.path'\n\tno file 'another/my.file.name.path'", err)
    end)

  end)

end)
