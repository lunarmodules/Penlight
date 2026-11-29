local List = require "pl.List"
local OrderedMap = require "pl.OrderedMap"



describe("pl.OrderedMap", function()

  describe("OrderedMap()", function()

    it("constructs from a list of single-pair tables, preserving order", function()
      local o1 = OrderedMap {{z=2},{beta=1},{name='fred'}}
      assert.equal('{z=2,beta=1,name="fred"}', tostring(o1))
    end)


    it("copies another ordered map", function()
      local o3 = OrderedMap{{cat=20},{mouse=30}}
      local o4 = OrderedMap(o3)
      assert.same(o3, o4)
    end)


    it("errors on a bad argument", function()
      -- errors same as OrderedMap:update
      assert.equal(false, pcall(function()
        OrderedMap('string')
      end))
    end)

  end)



  describe("set()", function()

    local m



    before_each(function()
      m = OrderedMap()
      m:set('one',1)
      m:set('two',2)
      m:set('three',3)
    end)



    it("adds values in insertion order", function()
      assert.same(List{1,2,3}, m:values())
    end)


    it("accepts keys overriding methods", function()
      m:set('set', 4)
      assert.same(List{1,2,3,4}, m:values())
    end)


    it("removes a key when setting nil", function()
      local o3 = OrderedMap()
      o3:set('dog',10)
      o3:set('cat',20)
      o3:set('mouse',30)
      assert.same({'dog','cat','mouse'}, o3:keys())

      o3:set('dog',nil)
      assert.same({'cat','mouse'}, o3:keys())
    end)


    it("does not add a key when clearing a non-existing key", function()
      -- Vadim found a problem when clearing a key which did not exist already.
      -- The keys list would then contain the key, although the map would not
      local o3 = OrderedMap{{cat=20},{mouse=30}}
      o3:set('lizard',nil)
      assert.same({'cat','mouse'}, o3:keys())
      assert.same({20,30}, o3:values())
      assert.equal('{cat=20,mouse=30}', tostring(o3))
    end)

  end)



  describe("iter()", function()

    it("iterates in insertion order", function()
      local m = OrderedMap()
      m:set('one',1)
      m:set('two',2)
      m:set('three',3)

      -- usually exercized like this:
      --for k,v in m:iter() do print(k,v) end
      local fn = m:iter()
      local k, v = fn()
      assert.equal('one', k)
      assert.equal(1, v)
      k, v = fn()
      assert.equal('two', k)
      assert.equal(2, v)
      k, v = fn()
      assert.equal('three', k)
      assert.equal(3, v)
    end)

  end)



  describe("update()", function()

    it("updates values and appends new keys", function()
      local o1 = OrderedMap {{z=2},{beta=1},{name='fred'}}
      -- order of keys is not preserved here!
      local o2 = OrderedMap {z=4,beta=1.1,name='alice',extra='dolly'}

      o1:update(o2)
      assert.equal('{z=4,beta=1.1,name="alice",extra="dolly"}', tostring(o1))

      o1:set('beta',nil)
      assert.same(OrderedMap{{z=4},{name='alice'},{extra='dolly'}}, o1)
    end)

  end)



  describe("insert()", function()

    local o3



    before_each(function()
      o3 = OrderedMap{{cat=20},{mouse=30}}
      o3:insert(1,'bird',5) -- adds key/value before specified position
      o3:insert(1,'mouse') -- moves key keeping old value
    end)



    it("adds and moves keys", function()
      assert.same({'mouse','bird','cat'}, o3:keys())
      assert.equal('{mouse=30,bird=5,cat=20}', tostring(o3))
    end)


    it("moves a key and sets a new value", function()
      o3:insert(2,'cat',21)
      assert.equal('{mouse=30,cat=21,bird=5}', tostring(o3))
    end)


    it("does nothing for an unknown key without a value", function()
      o3:insert(2,'cat',21)
      o3:insert(3,'alligator')
      assert.equal('{mouse=30,cat=21,bird=5}', tostring(o3))
    end)

  end)



  describe("__newindex()", function()

    it("supports short-cut notation", function()
      local o5 = OrderedMap()
      o5.alpha = 1
      o5.beta = 2
      o5.gamma = 3
      assert.same(OrderedMap{{alpha=1},{beta=2},{gamma=3}}, o5)

      o5.alpha = 10
      o5.beta = 20
      o5.gamma = 30
      o5.delta = 40
      o5.checked = false
      assert.same(OrderedMap{{alpha=10},{beta=20},{gamma=30},{delta=40},{checked=false}}, o5)
    end)

  end)

end)
