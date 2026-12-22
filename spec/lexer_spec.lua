-- scans `str` with lexer function `lang` (default 'scan') and checks the
-- resulting tokens. For 'scan' the arguments are (str, filter, options, expected),
-- and the string is also scanned as a file. For other languages they are
-- (str, filter, options, expected, lang).
local function test_scan(str, filter, options, expected_tokens, lang)
  local lexer = require "pl.lexer"
  local copy2 = require("pl.seq").copy2
  local open = require("pl.stringio").open

  local matches
  if lang then
    matches, filter = filter, options
  else
    lang = 'scan'
  end

  assert.same(expected_tokens, copy2(lexer[lang](str, matches, filter, options)))
  if lang == 'scan' then
    assert.same(expected_tokens, copy2(lexer[lang](open(str), matches, filter, options)))
  end
end



describe("pl.lexer", function()

  local lexer



  before_each(function()
    lexer = require "pl.lexer"
  end)



  describe("scan()", function()

    it("filters and converts tokens", function()
      local s = '20 = hello'
      test_scan(s, {space=false}, {number=false}, {
        {'number', '20'}, {'space', ' '}, {'=', '='}, {'space', ' '}, {'iden', 'hello'}
      })
      test_scan(s, {space=true}, {number=true}, {
        {'number', 20}, {'=', '='}, {'iden', 'hello'}
      })
    end)


    it("scans numbers without a leading zero", function()
      local s = 'hello = +.234'
      test_scan(s, {space=true}, {number=true}, {
        {'iden', 'hello'}, {'=', '='}, {'number', .234}
      })
    end)


    it("scans strings, preserving escapes literally", function()
      local s = [[    'help'  "help" "dolly you're fine" "a \"quote\" here"]]
      test_scan(s, nil, nil, {
        {'string', 'help'}, {'string', 'help'},
        {'string', "dolly you're fine"}, {'string', 'a \\\"quote\\\" here'}  -- Escapes are preserved literally.
      })
      test_scan([[\abc\]], nil, nil, {
        {'\\', '\\'}, {'iden', 'abc'}, {'\\', '\\'}
      })
      test_scan([["" ""]], nil, nil, {
        {'string', ''}, {'string', ''}
      })
      test_scan([["abc" "def\\"]], nil, nil, {
        {'string', 'abc'}, {'string', 'def\\\\'}
      })
      test_scan([["abc\\" "def"]], nil, nil, {
        {'string', 'abc\\\\'}, {'string', 'def'}
      })
      test_scan([["abc\\\" "]], nil, nil, {
        {'string', 'abc\\\\\\" '}
      })
    end)


    it("returns strings unchanged when not processing them", function()
      local function test_roundtrip(str)
        test_scan(str, {}, {string=false}, {{'string', str}})
      end

      test_roundtrip [["hello\\"]]
      test_roundtrip [["hello\"dolly"]]
      test_roundtrip [['hello\'dolly']]
      test_roundtrip [['']]
      test_roundtrip [[""]]
    end)

  end)



  describe("lua()", function()

    it("scans Lua tokens", function()
      test_scan('test(20 and a > b)', nil, nil, {
        {'iden', 'test'}, {'(', '('}, {'number', 20}, {'keyword', 'and'},
        {'iden', 'a'}, {'>', '>'}, {'iden', 'b'}, {')', ')'}
      }, 'lua')
      test_scan('10+2.3', nil, nil, {
        {'number', 10}, {'+', '+'}, {'number', 2.3}
      }, 'lua')
    end)


    it("scans comments and long strings", function()
      local txt = [==[
-- comment
--[[
block
comment
]][[
hello dammit
]][[hello]]
]==]

      test_scan(txt, {}, nil, {
        {'comment', '-- comment\n'},
        {'comment', '--[[\nblock\ncomment\n]]'},
        {'string', 'hello dammit\n'},
        {'string', 'hello'},
        {'space', '\n'}
      }, 'lua')
    end)


    it("filters spaces and comments", function()
      local List = require "pl.List"
      local lines = [[
for k,v in pairs(t) do
    if type(k) == 'number' then
        print(v) -- array-like case
    else
        print(k,v)
    end -- if
end
]]

      local ls = List()
      for tp, val in lexer.lua(lines, {space=true,comments=true}) do
        assert.is_true(tp ~= 'space' and tp ~= 'comment')
        if tp == 'keyword' then ls:append(val) end
      end
      assert.same(List{'for','in','do','if','then','else','end','end'}, ls)
    end)

  end)



  describe("cpp()", function()

    it("scans comments", function()
      local txt = [[
// comment
/* a long
set of words */ // more
]]

      test_scan(txt, {}, nil, {
        {'comment', '// comment\n'},
        {'comment', '/* a long\nset of words */'},
        {'space', ' '},
        {'comment', '// more\n'}
      }, 'cpp')
    end)


    it("scans char and string literals", function()
      test_scan([['' "" " \\" '\'' "'"]], nil, nil, {
        {'char', ''}, -- Char literals with no or more than one characters are not a lexing error.
        {'string', ''},
        {'string', ' \\\\'},
        {'char', "\\'"},
        {'string', "'"}
      }, 'cpp')
    end)


    it("scans a preprocessor directive on the last line without a newline", function()
      for _, txt in ipairs { "#define ASDF", "#define X \\", "#define A \\\n  1", "#" } do
        test_scan(txt, {}, nil, { {'prepro', txt} }, 'cpp')
      end
    end)


    it("ends a preprocessor directive at its newline", function()
      for _, txt in ipairs { "#define ASDF\n", "#define A \\\n  1\n", "#\n" } do
        test_scan(txt .. "int", nil, nil, { {'prepro', txt}, {'keyword', 'int'} }, 'cpp')
        test_scan(txt .. "int\n", nil, nil, { {'prepro', txt}, {'keyword', 'int'} }, 'cpp')
      end
    end)

  end)



  describe("lineno()", function()

    it("returns the current line number", function()
      local iter = lexer.lua([[
foo
bar
]])

      assert.equal(0, lexer.lineno(iter))
      iter()
      assert.equal(1, lexer.lineno(iter))
      assert.equal(1, lexer.lineno(iter))
      iter()
      assert.equal(2, lexer.lineno(iter))
      iter()
      assert.equal(3, lexer.lineno(iter))
      iter()
      iter()
      assert.equal(3, lexer.lineno(iter))
    end)

  end)

end)
