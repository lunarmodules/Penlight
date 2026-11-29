local stringio = require "pl.stringio"
local utils = require "pl.utils"



describe("pl.stringio", function()

  describe("create()", function()

    it("returns a writer that accumulates written values", function()
      local fs = stringio.create()
      for _ = 1, 100 do
        fs:write('hello', '\n', 'dolly', '\n')
      end
      assert.equal(1200, #fs:value())
    end)

  end)



  describe("writef()", function()

    it("writes formatted values", function()
      local fs = stringio.create()
      fs:writef("%s %d", 'answer', 42)  -- note writef() extension method
      assert.equal("answer 42", fs:value())
    end)

  end)



  describe("read()", function()

    it("reads numbers", function()
      local inf = stringio.open('10 20 30')
      assert.same(utils.pack(10, 20, 30), utils.pack(inf:read('*n', '*n', '*n')))
    end)


    it("reads floating point numbers", function()
      local s = stringio.open '20 5.2e-2 52.3'
      local x, y, z = s:read('*n', '*n', '*n')
      local out = stringio.create()
      out:write(("%5.2f %5.2f %5.2f!"):format(x, y, z))
      assert.equal("20.00  0.05 52.30!", out:value())
    end)


    it("reads a number of characters, and the rest of the line", function()
      local inf = stringio.open '1234567890ABCDEF'
      assert.same(utils.pack('123', '45678', '90ABCDEF'), utils.pack(inf:read(3), inf:read(5), inf:read()))
    end)


    it("reads lines and returns nil at the end", function()
      local s = stringio.open 'one\ntwo'
      assert.equal('one', s:read())
      assert.equal('two', s:read())
      assert.is_nil(s:read())
    end)

  end)



  describe("lines()", function()

    it("iterates over all lines", function()
      local txt = [[
Some lines
here are they
not for other
english?

]]
      local inf = stringio.open(txt)
      local fs = stringio.create()
      for l in inf:lines() do
        fs:write(l, '\n')
      end
      assert.equal(txt, fs:value())
    end)


    it("returns nil at the end", function()
      local s = stringio.open 'one\ntwo'
      local iter = s:lines()
      assert.equal('one', iter())
      assert.equal('two', iter())
      assert.is_nil(iter())
    end)


    it("iterates over a number of characters", function()
      local s = stringio.open 'ABC'
      local iter = s:lines(1)
      assert.equal('A', iter())
      assert.equal('B', iter())
      assert.equal('C', iter())
      assert.is_nil(iter())
    end)


    it("keeps line endings with '*L'", function()
      local s = stringio.open 'one\ntwo\n\n'
      local iter = s:lines '*L'
      assert.equal('one\n', iter())
      assert.equal('two\n', iter())
      assert.equal('\n', iter())
      assert.is_nil(iter())
    end)

  end)

end)
