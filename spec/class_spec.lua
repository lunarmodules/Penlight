-- compares two lists of numbers, each element within the given tolerance
local function assert_near_list(expected, actual, tolerance)
  assert.equal(#expected, #actual)
  for i = 1, #expected do
    assert.near(expected[i], actual[i], tolerance)
  end
end



describe("pl.class", function()

  local class
  local A, B, C



  before_each(function()
    class = require "pl.class"

    A = class()
    function A:_init()
      self.a = 1
    end

    B = class(A)
    function B:_init()
      self:super()
      self.b = 2
    end
    function B:foo()
      self.eee = 1
    end
    function B:foo2()
      self.g = 8
    end

    C = class(B)
    function C:_init()
      self:super()
      self.c = 3
    end
    function C:foo()
      -- recommended way to call inherited version of method...
      B.foo(self)
    end
  end)



  describe("class()", function()

    it("calls the base class constructor automatically", function()
      local A1 = class(A)
      assert.same({a=1}, A1())
    end)


    it("calls the base class constructor explicitly with super()", function()
      assert.same({a=1,b=2}, B())
    end)


    it("chains super() calls and inherited methods", function()
      local c = C()
      c:foo()
      assert.same({a=1,b=2,c=3,eee=1}, c)
    end)


    it("inherits constructors and methods through indirect ancestors", function()
      local D = class(C)
      local E = class(D)
      function E:_init()
        self:super()
        self.e = 4
      end
      function E:foo()
        -- recommended way to call inherited version of method...
        self.eeee = 5
        C.foo(self)
      end

      local F = class(E)
      function F:_init()
        self:super()
        self.f = 6
      end

      local f = F()
      f:foo()
      f:foo2() -- inherited all the way from B
      assert.same({a=1,b=2,c=3,eee=1,e=4,eeee=5,f=6,g=8}, f)
    end)


    it("calls the nearest ancestor constructor with super()", function()
      local P = class()
      function P:_init()
        self.init_chain = "P"
      end
      local Q = class(P)
      local R = class(Q)
      function R:_init()
        self:super()
        self.init_chain = self.init_chain .. "R"
      end
      local S = class(R)
      local T = class(S)
      function T:_init()
        self:super()
        self.init_chain = self.init_chain .. "T"
      end
      local U = class(T)
      local V = class(U)
      function V:_init()
        self:super()
        self.init_chain = self.init_chain .. "V"
      end

      local i = V()
      assert.equal("PRTV", i.init_chain)
    end)


    it("errors when super() is called without a base constructor", function()
      local G = class() -- class with no init

      local H = class(G) -- class with an init that wrongly calls super()
      function H:_init()
        self:super() -- Notice: G has no _init
      end

      local I = class(H) -- inherits the init with a bad super
      local J = class(I) -- grandparent-inits the init with a bad super

      local K = class(J) -- has an init, which calls the init with a bad super
      function K:_init()
        self:super()
      end

      assert.has_no.errors(function() return G() end)
      assert.has.errors(function() return H() end)
      assert.has.errors(function() return J() end)
      assert.has.errors(function() return K() end)
    end)


    it("supports metamethods", function()
      function C:__tostring()
        return ("%d:%d:%d"):format(self.a, self.b, self.c)
      end
      function C.__eq(c1, c2)
        return c1.a == c2.a and c1.b == c2.b and c1.c == c2.c
      end

      assert.same({a=1,b=2,c=3}, C())
      assert.equal("1:2:3", tostring(C()))
      assert.is_true(C() == C())
    end)


    it("accepts a table with methods and a _base", function()
      local P = class{
        _init = function(self, name)
          self.name = name
        end,
        greet = function(self)
          return "hello " .. self.name
        end,
        __tostring = function(self)
          return self.name
        end
      }

      local Q = class{
        _base = P,

        greet = function(self)
          return "hola " .. self.name
        end
      }

      local p = P('john')
      assert.equal("hello john", p:greet())
      assert.equal("john", tostring(p))
      local q = Q('juan')
      assert.equal("hola juan", q:greet())
      assert.equal("juan", tostring(q))
    end)

  end)



  describe("is_a()", function()

    it("checks the class hierarchy of an instance", function()
      local c = C()
      assert.is_true(c:is_a(C))
      assert.is_true(c:is_a(B))
      assert.is_true(c:is_a(A))
    end)


    it("returns the class when called without arguments", function()
      local c = C()
      assert.equal(C, c:is_a())
    end)

  end)



  describe("class_of()", function()

    it("checks whether an instance derives from the class", function()
      local c = C()
      assert.is_true(C:class_of(c))
      assert.is_true(B:class_of(c))
      assert.is_true(A:class_of(c))
    end)

  end)



  describe("properties", function()

    local MyProps
    local setted_a, got_b



    before_each(function()
      setted_a, got_b = nil, nil

      MyProps = class(class.properties)
      function MyProps:_init()
        self._a = 1
        self._b = 2
      end
      function MyProps:set_a(v)
        setted_a = true
        self._a = v
      end
      function MyProps:get_b()
        got_b = true
        return self._b
      end
      function MyProps:set(a, b)
        self._a = a
        self._b = b
      end
    end)



    it("uses getters and setters", function()
      local mp = MyProps()
      mp.a = 10
      assert.equal(10, mp.a)
      assert.equal(2, mp.b)
      assert.is_true(setted_a and got_b)
    end)


    it("inherits properties in derived classes", function()
      local env = require("pl.compat").getfenv(1)
      finally(function()
        rawset(env, "MoreProps", nil)
      end)

      local MoreProps = class.MoreProps(MyProps)
      assert.equal(MoreProps, rawget(env, "MoreProps"))
      local setted_c
      function MoreProps:_init()
        self:super()
        self._c = 3
      end
      function MoreProps:set_c(c)
        setted_c = true
        self._c = c
      end

      local mm = MoreProps()
      mm:set(10, 20)
      mm.c = 30

      assert.is_true(setted_c)
      assert.same({10, 20, 30}, {mm.a, mm.b, mm.c})
    end)

  end)



  describe("classes defined in a module", function()

    local old_path
    local animal
    local fido, felix, leo



    setup(function()
      old_path = package.path
      package.path = "./spec/fixtures/lua/?.lua;" .. package.path
      animal = require "animal"
    end)


    teardown(function()
      package.path = old_path
      package.loaded.animal = nil
      rawset(_G, "animal", nil) -- set by 'module' on Lua 5.1
    end)


    before_each(function()
      fido = animal.Dog('Fido')
      felix = animal.Cat('Felix', 'Tabby')
      leo = animal.Lion('Leo', 'African')
    end)



    it("dispatches overridden methods", function()
      assert.equal('bark', fido:speak())
      assert.equal('meow', felix:speak())
      assert.equal('roar', leo:speak())
    end)


    it("uses an inherited __tostring metamethod", function()
      assert.equal('Leo: roar', tostring(leo))
    end)


    it("handles unknown methods with catch()", function()
      assert.error_matches(function() leo:circus_act() end, "no such method circus_act")
    end)


    it("checks the class hierarchy with is_a()", function()
      assert.is_true(leo:is_a(animal.Animal))
      assert.is_false(leo:is_a(animal.Dog))
      assert.is_true(leo:is_a(animal.Cat))
    end)


    it("checks the class hierarchy with class_of()", function()
      assert.is_false(animal.Dog:class_of(leo))
      assert.is_true(animal.Cat:class_of(leo))
      assert.is_true(animal.Lion:class_of(leo))
    end)

  end)



  describe("operator overloading on a derived List", function()

    local env
    local operator, types, List
    local Vector, Strings
    local v, u



    setup(function()
      env = require("pl.compat").getfenv(1)
      operator = require "pl.operator"
      types = require "pl.types"
      List = require "pl.List"
      local klass = require "pl.class"

      Vector = klass.Vector(List)

      function Vector.range(x1, x2, delta)
        return Vector(List.range(x1, x2, delta))
      end

      local function vbinop(op, v1, v2, scalar)
        if not Vector:class_of(v1) then
          v2, v1 = v1, v2
        end
        if type(v2) ~= 'table' then
          return v1:map(op, v2)
        else
          if scalar then error("operation not permitted on two vectors", 3) end
          if #v1 ~= #v2 then error("vectors have different lengths", 3) end
          return v1:map2(op, v2)
        end
      end

      function Vector.__add(v1, v2)
        return vbinop(operator.add, v1, v2)
      end

      function Vector.__sub(v1, v2)
        return vbinop(operator.sub, v1, v2)
      end

      function Vector.__mul(v1, v2)
        return vbinop(operator.mul, v1, v2, true)
      end

      function Vector.__div(v1, v2)
        return vbinop(operator.div, v1, v2, true)
      end

      function Vector.__unm(x)
        return x:map(operator.unm)
      end

      Vector:catch(List.default_map_with(math))

      Strings = klass.Strings(List)
      Strings:catch(List.default_map_with(string))
    end)


    teardown(function()
      rawset(env, "Vector", nil)
      rawset(env, "Strings", nil)
    end)


    before_each(function()
      v = Vector()
      v:append(10)
      v:append(20)
      u = Vector{1,2}
    end)



    it("creates instances of the derived class", function()
      local x = Vector()
      assert.is_true(x:is_a(Vector))
      assert.is_true(Vector:class_of(x))
    end)


    it("applies arithmetic metamethods", function()
      assert.same(v + 1, 1 + v)
      assert.same({11,22}, v + u)
      assert.same({9,18}, v - u)
      assert.same({9,19}, v - 1)
      assert.same({20,40}, 2 * v)
      assert.same({21,42}, 2*v + u)
      assert.same({-10,-20}, -v)
    end)


    it("returns the derived class from inherited methods", function()
      -- covariance: the inherited Vector.map returns a Vector
      assert.same({21,42}, List{1,2} + v:map '2*_')

      -- Vector.slice returns the Right Thing due to covariance
      assert_near_list({1,1.1,1.2}, Vector.range(0,1,0.1):slice(1,3) + 1, 1e-8)

      -- concatenating two Vectors returns another vector (covariance again)
      -- note the operator precedence here...
      local R = Vector.range
      assert_near_list(
        {1,1.1,1.2,1.3,1.4,1.5,1.6,1.7,1.8,1.9,2,2.2,2.4,2.6,2.8,3},
        (R(0,1,0.1) .. R(1.2,2,0.2)) + 1,
        1e-8)
    end)


    it("transforms in place", function()
      u:transform '_+1'
      assert.same({2,3}, u)
    end)


    it("maps with a function", function()
      assert_near_list(
        {0,0.0998,0.1986,0.2955,0.3894,0.4794,0.5646,0.6442,0.7173,0.7833,0.8414},
        Vector.range(0,1,0.1):map(math.sin),
        0.001)
    end)


    it("delegates unknown methods with catch()", function()
      -- unknown Vector methods are assumed to be math.* functions
      assert.same(Vector.range(1,4), Vector{-1,2,3,-4}:abs())

      local ls = Strings{'one','two','three'}
      assert.same({'ONE','TWO','THREE'}, ls:upper())
      assert.same({'on','tw','th'}, ls:sub(1,2))
    end)


    it("returns the derived class from map()", function()
      -- all map operations on specialized lists
      -- results in another list of that type! This isn't necessarily
      -- what you want.
      local ls = Strings{'one','two','three'}
      local sizes = ls:map '#'
      assert.same({3,3,5}, sizes)
      assert.equal('Strings', types.type(sizes))
      assert.is_true(sizes:is_a(Strings))
    end)


    it("casts to another class with cast()", function()
      local ls = Strings{'one','two','three'}
      local sizes = Vector:cast(ls:map '#')
      assert.equal('Vector', types.type(sizes))
      assert.same({4,4,6}, sizes + 1)
    end)

  end)

end)
