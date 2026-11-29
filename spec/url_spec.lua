describe("pl.url", function()

  local url



  before_each(function()
    url = require "pl.url"
  end)



  describe("quote()", function()

    it("escapes special characters", function()
      assert.equal('', url.quote(''))
      assert.equal('ABCDEFGHIJKLMNOPQRSTUVWXYZ', url.quote('ABCDEFGHIJKLMNOPQRSTUVWXYZ'))
      assert.equal('abcdefghijklmnopqrstuvwxyz', url.quote('abcdefghijklmnopqrstuvwxyz'))
      assert.equal('0123456789', url.quote('0123456789'))
      assert.equal('%20-_./', url.quote(' -_./'))
      assert.equal('%60%7E%21%40%23%24%25%5E%26%2A%28%29', url.quote('`~!@#$%^&*()'))
      assert.equal('%252', url.quote('%2'))
      assert.equal('2R%251%25%25', url.quote('2R%1%%'))
    end)


    it("escapes spaces as '+' and slashes when 'plus' is set", function()
      assert.equal('', url.quote('', true))
      assert.equal('ABCDEFGHIJKLMNOPQRSTUVWXYZ', url.quote('ABCDEFGHIJKLMNOPQRSTUVWXYZ', true))
      assert.equal('abcdefghijklmnopqrstuvwxyz', url.quote('abcdefghijklmnopqrstuvwxyz', true))
      assert.equal('0123456789', url.quote('0123456789', true))
      assert.equal('+-_.%2F', url.quote(' -_./', true))
      assert.equal('%60%7E%21%40%23%24%25%5E%26%2A%28%29', url.quote('`~!@#$%^&*()', true))
      assert.equal('%252', url.quote('%2', true))
      assert.equal('2R%251%25%25', url.quote('2R%1%%', true))
    end)


    it("returns non-string values unchanged", function()
      assert.equal(true, url.quote(true))
      assert.equal(42, url.quote(42))
    end)

  end)



  describe("unquote()", function()

    it("unescapes special characters", function()
      assert.equal('', url.unquote(''))
      assert.equal('ABCDEFGHIJKLMNOPQRSTUVWXYZ', url.unquote('ABCDEFGHIJKLMNOPQRSTUVWXYZ'))
      assert.equal('abcdefghijklmnopqrstuvwxyz', url.unquote('abcdefghijklmnopqrstuvwxyz'))
      assert.equal('0123456789', url.unquote('0123456789'))
      assert.equal(' -_./', url.unquote(' -_./'))
      assert.equal(' -_./', url.unquote('+-_.%2F'))
      assert.equal(' -_./', url.unquote('%20-_./'))
      assert.equal('`~!@#$%^&*()', url.unquote('%60%7E%21%40%23%24%25%5E%26%2A%28%29'))
      assert.equal('%2', url.unquote('%252'))
      assert.equal('2R%1%%', url.unquote('2%52%1%%'))
      assert.equal('2R%1%%', url.unquote('2R%251%25%25'))
    end)


    it("returns non-string values unchanged", function()
      assert.equal(true, url.unquote(true))
      assert.equal(42, url.unquote(42))
    end)

  end)

end)
