describe("pl.template", function()

  local template, List, utils

  setup(function()
    template = require("pl.template")
    List = require("pl.List")
    utils = require("pl.utils")
  end)



  describe("substitute()", function()

    it("substitutes using the global environment", function()
      assert.equal([[
<p>Hello 1</p>
<p>Hello 2</p>
]], template.substitute([[
# for i = 1,2 do
<p>Hello $(tostring(i))</p>
# end
]], _G))
    end)


    it("substitutes using a given environment", function()
      assert.equal([[
<ul>
   <li>john</li>
   <li>alice</li>
   <li>jane</li>
</ul>
]], template.substitute([[
<ul>
# for name in ls:iter() do
   <li>$(name)</li>
#end
</ul>
]], { ls = List{'john','alice','jane'} }))
    end)


    it("supports custom escape and brackets, and a parent environment", function()
      -- can change the default escape from '#' so we can do C/C++ output.
      -- note that the environment can have a parent field.
      assert.equal([[
    cout << obj.alpha << endl;
    cout << obj.beta << endl;
    cout << obj.gamma << endl;
]], template.substitute([[
> for i,v in ipairs{'alpha','beta','gamma'} do
    cout << obj.${v} << endl;
> end
]], { _parent=_G, _brackets='{}', _escape='>' }))
    end)


    it("supports '%' as escape", function()
      -- regression test for issue #451 (can't use % for escapes)
      assert.equal([[
    foo
    bar
    baz
]], template.substitute([[
% for i = 1,3 do
    $(text[i])
% end
]], { _parent=_G, _escape='%', text={'foo','bar','baz'} }))
    end)


    it("supports '%' as inline escape", function()
      -- regression test for issue #451 (can't use % for escapes)
      assert.equal([[
    foo
    bar
    baz
]], template.substitute([[
? for i = 1,3 do
    %(text[i])
? end
]], { _parent=_G, _escape='?', _inline_escape='%', text={'foo','bar','baz'} }))
    end)


    it("handles a lot of substitutions", function()
      assert.equal(("y\n"):rep(300), template.substitute(("$(x)\n"):rep(300), { x = "y" }))
    end)


    it("handles no leading nor trailing linebreak", function()
      local tmpl = [[<ul>
# for i,val in ipairs(T) do
<li>$(i) = $(val:upper())</li>
# end
</ul>]]
      local my_env = {
        ipairs = ipairs,
        T = {'one','two','three'},
        _debug = true,
      }
      assert.equal([[<ul>
<li>1 = ONE</li>
<li>2 = TWO</li>
<li>3 = THREE</li>
</ul>]], (template.substitute(tmpl, my_env)))
    end)


    it("handles both leading and trailing linebreak", function()
      local tmpl = [[
<ul>
# for i,val in ipairs(T) do
<li>$(i) = $(val:upper())</li>
# end
</ul>
]]
      local my_env = {
        ipairs = ipairs,
        T = {'one','two','three'},
        _debug = true,
      }
      assert.equal([[
<ul>
<li>1 = ONE</li>
<li>2 = TWO</li>
<li>3 = THREE</li>
</ul>
]], (template.substitute(tmpl, my_env)))
    end)


    it("substitutes without an environment", function()
      assert.equal([[
    print(2)
    print(3)
    print(4)
]], template.substitute([[
# for i = 1,3 do
    print($(i+1))
# end
]]))
    end)


    it("supports custom escape and brackets without a parent environment", function()
      assert.equal([[
    print(2)
    print(3)
    print(4)
]], template.substitute([[
> for i = 1,3 do
    print(${i+1})
> end
]], { _brackets='{}', _escape='>' }))
    end)


    it("supports a multi-character escape with an inline escape", function()
      assert.equal([[
    print(2)
    print(3)
    print(4)
]], template.substitute([[
#@ for i = 1,3 do
    print(@{i+1})
#@ end
]], { _brackets='{}', _escape='#@', _inline_escape='@' }))
    end)



    describe("with an ordered map", function()

      local original_pairs

      before_each(function()
        original_pairs = _G.pairs
        if utils.lua51 then
          -- easy enough to define a general pairs in Lua 5.1
          _G.pairs = function(t)
            local mt = getmetatable(t)
            local f = mt and mt.__pairs
            if f then
              return f(t)
            else
              return original_pairs(t)
            end
          end
        end
      end)


      after_each(function()
        _G.pairs = original_pairs
      end)



      it("iterates in the original order using __pairs", function()
        -- iteration using pairs is usually unordered. But using OrderedMap
        -- we can get the exact original ordering.
        local OrderedMap = require("pl.OrderedMap")
        local Tee = OrderedMap{{Dog = 'Bonzo'}, {Cat = 'Felix'}, {Lion = 'Leo'}}
        -- note that the template will also look up global functions using _parent
        assert.equal([[
    "Dog", -- Bonzo
    "Cat", -- Felix
    "Lion", -- Leo
]], template.substitute([[
# for k,v in pairs(T) do
    "$(k)", -- $(v)
# end
]], { T=Tee, _parent=_G }))
      end)

    end)

  end)



  describe("compile()", function()

    local my_env

    before_each(function()
      my_env = {
        ipairs = ipairs,
        T = {'one','two','three'}
      }
    end)



    it("returns a template that can be rendered repeatedly", function()
      local tmpl = [[
<ul>
# for i,val in ipairs(T) do
<li>$(i) = $(val:upper())</li>
# end
</ul>
]]
      local t = template.compile(tmpl, { debug = true })
      local res = t:render(my_env)
      assert.equal([[
<ul>
<li>1 = ONE</li>
<li>2 = TWO</li>
<li>3 = THREE</li>
</ul>
]], res)

      -- now reuse with different env
      my_env = {
        ipairs = ipairs,
        T = {'four','five','six'}
      }
      res = t:render(my_env)
      assert.equal([[
<ul>
<li>1 = FOUR</li>
<li>2 = FIVE</li>
<li>3 = SIX</li>
</ul>
]], res)
    end)


    it("strips newlines with the newline option", function()
      local tmpl = [[
some list: $(T[1]:upper())
# for i = 2, #T do
,$(T[i]:upper())
# end
]]
      local t = template.compile(tmpl, { debug = true, newline = true })
      local res = t:render(my_env)
      assert.equal([[some list: ONE,TWO,THREE]], res)
    end)


    it("returns an error on a syntax error", function()
      local tmpl = [[
header: $(this doesn't work)
]]
      local t, err, code = template.compile(tmpl, { debug = true, newline = true })
      assert.is_nil(t, "expected t to be nil here because of the syntax error")
      assert.equal("string", type(err))
      assert.equal("string", type(code))
    end)


    it("compiles a single static string", function()
      local tmpl = [[
<ul>
<p>a paragraph</p>
<p>a paragraph</p>
</ul>
]]
      local t = template.compile(tmpl, { debug = true })
      local res, _, code = t:render(my_env)
      assert.equal([[<ul>
<p>a paragraph</p>
<p>a paragraph</p>
</ul>
]], res)
      assert.equal([[return "<ul>\
<p>a paragraph</p>\
<p>a paragraph</p>\
</ul>\
";]], code)
    end)


    it("preserves line numbers", function()
      -- both when stripping and not stripping newlines
      local tmpl = [[
# local function foo(x)
  a$(x)b$(x + 1)c
# return x + 2
# end
Hello
there


# foo(1)
foo$(foo)bar
# --
]]
      local expected_num = select(2, string.gsub(tmpl, "\n", "\n"))

      -- Trailing newline, no newline stripping
      local t = template.compile(tmpl, { debug = true })
      local res, _, code = t:render(my_env)
      assert.truthy(res, "rendering should not fail here")
      assert.equal(expected_num, select(2, string.gsub(code, "\n", "\n")))

      -- Trailing newline, with newline stripping
      t = template.compile(tmpl, { debug = true, newline = true })
      res, _, code = t:render(my_env)
      assert.truthy(res, "rendering should not fail here")
      assert.equal(expected_num, select(2, string.gsub(code, "\n", "\n")))

      tmpl = string.sub(code, 1, -2) -- Remove the trailing newline
      -- expected_num remains unchanged because the template will append a trailing newline

      -- No trailing newline, no newline stripping
      t = template.compile(tmpl, { debug = true })
      res, _, code = t:render(my_env)
      assert.truthy(res, "rendering should not fail here")
      assert.equal(expected_num, select(2, string.gsub(code, "\n", "\n")))

      -- No trailing newline, with newline stripping
      t = template.compile(tmpl, { debug = true, newline = true })
      res, _, code = t:render(my_env)
      assert.truthy(res, "rendering should not fail here")
      assert.equal(expected_num, select(2, string.gsub(code, "\n", "\n")))
    end)

  end)



  describe("render()", function()

    it("returns an error on a runtime error", function()
      local tmpl = [[
header: $("hello" * 10)
]]
      local t = template.compile(tmpl, { debug = true, newline = true })
      local res, err, code = t:render()
      assert.is_nil(res, "expected nil here because of the runtime error")
      assert.equal("string", type(err))
      assert.equal("function", type(utils.load(code)))
    end)


    it("does not fail on a table value", function()
      -- table.concat fails if we insert a non-string (table) value
      local tmpl = [[
header: $(myParam)
]]
      local t = template.compile(tmpl, { debug = true, newline = true })
      local myParam = {}
      local res, err = t:render({ myParam = myParam }) -- insert a table
      assert.equal("header: " .. tostring(myParam), res)
      assert.is_nil(err)
    end)

  end)

end)
