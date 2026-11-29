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

end)
