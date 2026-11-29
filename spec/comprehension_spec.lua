describe("pl.comprehension", function()

  local comprehension
  local comp



  setup(function()
    comprehension = require "pl.comprehension"
    comp = comprehension.new()
  end)



  describe("new()", function()

    describe("list building", function()

      it("builds a list", function()
        assert.same({}, comp 'x for x' {})
        assert.same({2,3}, comp 'x for x' {2,3})
        assert.same({2^2,3^2}, comp 'x^2 for x' {2,3})
      end)


      it("filters with if clauses", function()
        assert.same({4,6}, comp 'x for x if x % 2 == 0' {4,5,6,7})
        assert.same({{3,5}}, comp '{x,y} for x for y if x>2 if y>4' ({2,3},{4,5}))
      end)

    end)



    describe("table building", function()

      it("builds a table", function()
        local t = comp 'table(x,x+1 for x)' {3,4}
        assert.equal(3+1, t[3])
        assert.equal(4+1, t[4])
      end)


      it("builds a table from nested loops", function()
        local t = comp 'table(x,x+y for x for y)' ({3,4}, {2})
        assert.equal(3+2, t[3])
        assert.equal(4+2, t[4])
      end)


      it("builds a table using pairs()", function()
        local t = comp 'table(v,k for k,v in pairs(_1))' {[3]=5, [5]=7}
        assert.equal(3, t[5])
        assert.equal(5, t[7])
      end)

    end)



    describe("sum()", function()

      it("sums values", function()
        assert.equal(0, comp 'sum(x for x)' {})
        assert.equal(2+3, comp 'sum(x for x)' {2,3})
        assert.equal(2^2+3^2, comp 'sum(x^2 for x)' {2,3})
        assert.equal(2*4+2*5+3*4+3*5, comp 'sum(x*y for x for y)' ({2,3}, {4,5}))
      end)


      it("sums filtered values", function()
        assert.equal(4^2+6^2, comp 'sum(x^2 for x if x % 2 == 0)' {4,5,6,7})
        assert.equal(3*5, comp 'sum(x*y for x for y if x>2 if y>4)' ({2,3}, {4,5}))
      end)

    end)



    describe("min() and max()", function()

      it("returns the minimum", function()
        assert.equal(2, comp 'min(x for x)' {3,5,2,4})
      end)


      it("returns the maximum", function()
        assert.equal(5, comp 'max(x for x)' {3,5,2,4})
      end)

    end)



    describe("placeholder parameters", function()

      it("substitutes placeholders", function()
        assert.equal(4^2+3 + 5^2+3, comp 'sum(x^_1 + _3 for x if x >= _4)' (2, nil, 3, 4, {3,4,5}))
      end)

    end)



    describe("numeric for", function()

      it("iterates over a range", function()
        assert.equal(2^2+3^2, comp 'sum(x^2 for x=2,3)' ())
      end)


      it("iterates over a range with a step", function()
        assert.equal(2^2+4^2+6^2, comp 'sum(x^2 for x=2,6,1+1)' ())
      end)


      it("combines with list iteration", function()
        assert.equal(1*3*5 + 2*3*5 + 1*3*6 + 2*3*6, comp 'sum(x*y*z for x=1,2 for y=3,3 for z)' {5,6})
        assert.equal(1*3*5 + 2*3*5 + 1*3*6 + 2*3*6, comp 'sum(x*y*z for z for x=1,2 for y=3,3)' {5,6})
      end)

    end)



    describe("generic for", function()

      it("iterates using an iterator expression", function()
        assert.equal(1*2+2*3, comp 'sum(i*v for i,v in ipairs(_1))' {2,3})
      end)


      it("iterates using iterator placeholders", function()
        assert.equal(1*2+2*3, comp 'sum(i*v for i,v in _1,_2,_3)' (ipairs{2,3}))
      end)

    end)



    describe("difficult syntax", function()

      it("handles strings", function()
        assert.same({' x for x '}, comp '" x for x " for x' {2})
      end)


      it("handles comments", function()
        assert.same({2}, comp 'x --[=[for x\n\n]=] for x' {2})
        assert.equal(4^2 + 5^2, comp 'sum(("_5" and x)^_1 --[[_6]] for x)' (2, {4,5}))
      end)


      it("handles nested functions", function()
        assert.same({4}, comp '(function() for i = 1,1 do return x*2 end end)() for x' {2})
      end)

    end)



    describe("error checking", function()

      it("errors on variables with a __ prefix", function()
        assert.error_matches(function()
          comp 'x for __result'
        end, 'not contain __ prefix')
      end)

    end)



    describe("environment", function()

      it("uses the environment of the new() call", function()
        local env = {d = 5}
        local comp2 = comp.new(env)
        assert.equal(5, comp2 'sum(d for x)' {1})
      end)

    end)

  end)

end)
