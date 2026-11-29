local func = require("pl.func")

describe("pl.func", function ()

  describe("compose", function ()

    it("compose(f)(x) == f(x)", function ()
      local f = function(x) return x + 1 end
      assert.equals(func.compose(f)(1), f(1))
    end)


    it("compose(f, g)(x) == f(g(x))", function ()
      local f = function(x) return x + 1 end
      local g = function(x) return x + 2 end
      assert.equals(func.compose(f, g)(1), f(g(1)))
    end)


    it("compose(f, g, h)(x) == f(g(h(x)))", function ()
      local f = function(x) return x + 1 end
      local g = function(x) return x + 2 end
      local h = function(x) return x + 3 end
      assert.equals(func.compose(f, g, h)(1), f(g(h(1))))
    end)


    it("compose(f)(x, y) == f(x, y)", function ()
      local f = function(x, y) return x + 1, y + 1 end
      local ax, ay = func.compose(f)(1, 2)
      local bx, by = f(1, 2)
      assert.equals(ax, bx)
      assert.equals(ay, by)
    end)


    it("compose(f, g)(x, y) == f(g(x, y))", function ()
      local f = function(x, y) return x + 1, y + 1 end
      local g = function(x, y) return x + 2, y + 2 end
      local ax, ay = func.compose(f, g)(1, 2)
      local bx, by = f(g(1, 2))
      assert.equals(ax, bx)
      assert.equals(ay, by)
    end)


    it("compose(f, g, h)(x, y) == f(g(h(x, y)))", function ()
      local f = function(x, y) return x + 1, y + 1 end
      local g = function(x, y) return x + 2, y + 2 end
      local h = function(x, y) return x + 3, y + 3 end
      local ax, ay = func.compose(f, g, h)(1, 2)
      local bx, by = f(g(h(1, 2)))
      assert.equals(ax, bx)
      assert.equals(ay, by)
    end)

  end)



  describe("placeholder expressions", function ()

    local _1, _2, _3, Not, Or, Gt, Len, List, tablex

    -- checks the representation of an expression and its collected constant values
    local function teste(e, rs, ve)
      local v = {}
      func.collect_values(e, v)
      if #v > 0 then
        assert.same(ve, v)
      end
      assert.equal(rs, func.repr(e))
    end

    setup(function ()
      _1, _2, _3 = func._1, func._2, func._3
      Not, Or, Gt, Len = func.Not, func.Or, func.Gt, func.Len
      List = require("pl.List")
      tablex = require("pl.tablex")
    end)



    describe("repr()", function ()

      it("represents expressions with their constant values", function ()
        teste(_1 + _2("hello"), "_1 + _2(_C1)", { "hello" })
        teste(_1:method(), "_1[_C1](_1)", { "method" })
        teste(Not(_1), "not _1")
        teste(_1() + _2() + _3(), "_1() + _2() + _3()", 30)
        assert.equal("_1 + _2", func.repr(_1 + _2))
      end)


      it("represents operator precedence", function ()
        teste(_1() - -_2() % _3(), "_1() - - _2() % _3()")
        teste((_1() - -_2()) % _3(), "(_1() - - _2()) % _3()")

        teste(_1() - _2() + _3(), "_1() - _2() + _3()")
        teste(_1() - (_2() + _3()), "_1() - (_2() + _3())")
        teste((_1() - _2()) + _3(), "_1() - _2() + _3()")
      end)


      it("represents right associative operators", function ()
        teste(_1() .. _2() .. _3(), "_1() .. _2() .. _3()")
        teste(_1() .. (_2() .. _3()), "_1() .. _2() .. _3()")
        teste((_1() .. _2()) .. _3(), "(_1() .. _2()) .. _3()")

        teste(_1() ^ _2() ^ _3(), "_1() ^ _2() ^ _3()")
        teste(_1() ^ (_2() ^ _3()), "_1() ^ _2() ^ _3()")
        teste((_1() ^ _2()) ^ _3(), "(_1() ^ _2()) ^ _3()")
      end)


      it("represents unary minus", function ()
        teste(-_1() * _2(), "- _1() * _2()")
        teste(-(_1() * _2()), "- (_1() * _2())")
        teste((-_1()) * _2(), "- _1() * _2()")
        teste(-_1() ^ _2(), "- _1() ^ _2()")
        teste(-(_1() ^ _2()), "- _1() ^ _2()")
        teste((-_1()) ^ _2(), "(- _1()) ^ _2()")
      end)

    end)



    describe("instantiate()", function ()

      it("creates functions from expressions", function ()
        assert.equal(30, func.instantiate(_1 + _2)(10, 20))
        assert.equal(30, func.instantiate(_1 + 20)(10))
        assert.equal(true, func.instantiate(Or(Not(_1), _2))(true, true))
      end)

    end)



    describe("I()", function ()

      it("creates functions from expressions", function ()
        assert.equal(30, func.I(_1 + _2)(10, 20))
      end)

    end)



    describe("bind()", function ()

      it("binds placeholders and values", function ()
        local t1 = { alice = 23, fred = 34 }
        local t2 = { bob = 25, fred = 34 }
        local intersection = func.bind(tablex.merge, _1, _2, false)
        assert.same({ fred = 34 }, intersection(t1, t2))
        local union = func.bind(tablex.merge, _1, _2, true)
        assert.same({ bob = 25, fred = 34, alice = 23 }, union(t1, t2))
      end)

    end)



    describe("as function arguments", function ()

      it("are accepted by List methods", function ()
        local ls = List({ 1, 2, 3, 4 })
        assert.same(List({ 9, 19, 29, 39 }), ls:map(10 * _1 - 1))
        -- note that relational operators can't be overloaded for _different_ types
        ls = List({ 10, 20, 30, 40 })
        assert.same(List({ 30, 40 }), ls:filter(Gt(_1, 20)))
        assert.same(List({ "on", "fo" }), List({ "one", "four" }):map(_1:sub(1, 2)))
      end)


      it("are accepted by tablex.map", function ()
        -- methods can be applied to all items in a table with map
        assert.same({ "on", "fo" }, tablex.map(_1:sub(1, 2), { "one", "four" }))
        -- Len can't be represented generally by #, since this can only be overridden by userdata
        assert.same({ 3, 4 }, tablex.map(Len(_1), { "one", "four" }))
      end)


      it("are accepted by tablex.map2", function ()
        -- 'and' and 'or' are not really operators in Lua, so we need a function notation for them
        assert.same({ ".lua", "b" }, tablex.map2(Or(_1, _2), { false, "b" }, { ".lua", false }))
        -- binary operators:  + - * / % ^ ..
        assert.same({ "a.lua", "b.c" }, tablex.map2(_1 .. _2, { "a", "b" }, { ".lua", ".c" }))
      end)

    end)

  end)

end)
