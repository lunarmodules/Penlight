-- matches `line` against `pat` (a string or compiled pattern); checks the
-- captures against `tbl`, or that there was no match if `tbl` is nil
local function check(pat, line, tbl)
  local sip = require "pl.sip"
  local parms = {}
  if type(pat) == 'string' then
    pat = sip.compile(pat)
  end
  if pat(line, parms) then
    assert.same(tbl, parms)
  else -- only should happen if we're passed a nil!
    assert.is_nil(tbl, "pattern did not match: " .. line)
  end
end



describe("pl.sip", function()

  local sip



  before_each(function()
    sip = require "pl.sip"
  end)



  describe("compile()", function()

    it("captures named strings and digits", function()
      local c = sip.compile('ref=$S{file}:$d{line}')
      check(c, 'ref=bonzo:23', {file='bonzo',line=23})
      check(c, 'here we go ref=c:\\bonzo\\dog.txt:53', {file='c:\\bonzo\\dog.txt',line=53})
      check(c, 'here is a line ref=xxxx:xx', nil)
    end)


    it("captures signed integers", function()
      local c = sip.compile('($i{x},$i{y},$i{z})')
      check(c, '(10,20,30)', {x=10,y=20,z=30})
      check(c, '  (+233,+99,-40) ', {x=233,y=99,z=-40})
    end)


    it("captures variable names and quoted strings", function()
      local m = sip.compile('$v{name} = $q{str}')
      check(m, 'a = "hello"', {name='a',str='hello'})
      check(m, "a = 'hello'", {name='a',str='hello'})
      check(m, '_fred="some text"', {name='_fred',str='some text'})
    end)


    it("captures unnamed values and the rest of the line", function()
      -- some cases broken in 0.6b release
      check('$v is $v', 'bonzo is dog for sure', {'bonzo','dog'})
      check('$v is $', 'bonzo is dog for sure', {'bonzo','dog for sure'})
    end)


    it("treats spaces between captures as incompressible", function()
      check('$v $d', 'age 23', {'age',23})
      check('$v $d', 'age  23', {'age',23})
      check('$v $d', 'age23') -- the space is 'incompressible'
      check('a b c $r', 'a bc d')
      check('a b c $r', 'a b c d', {'d'})
    end)


    it("treats spaces around non-alphanumerics as compressible", function()
      -- the spaces in this pattern, however, are compressible.
      check('$v = $d', 'age=23', {'age',23})
    end)


    it("matches patterns without captures", function()
      check('just a string', 'just a string', {})
      check('just a string', 'not that string')
    end)


    it("parses dates in several formats", function()
      local tablex = require "pl.tablex"
      local months = {"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"}

      local function adjust_year(res)
        if res.year < 100 then
          if res.year < 70 then
            res.year = res.year + 2000
          else
            res.year = res.year + 1900
          end
        end
      end

      local shortdate = sip.compile('$d{day}/$d{month}/$d{year}')
      local longdate = sip.compile('$d{day} $v{month} $d{year}')
      local isodate = sip.compile('$d{year}-$d{month}-$d{day}')

      local function dcheck(d1, d2)
        adjust_year(d1)
        assert.same(d2, d1)
      end

      local function dates(str, tbl)
        local res = {}
        if shortdate(str, res) then
          dcheck(res, tbl)
        elseif isodate(str, res) then
          dcheck(res, tbl)
        elseif longdate(str, res) then
          res.month = tablex.find(months, res.month)
          dcheck(res, tbl)
        else
          assert.is_nil(tbl, "no date format matched: " .. str)
        end
      end

      dates('10/12/2007', {year=2007,month=12,day=10})
      dates('2006-03-01', {year=2006,month=3,day=1})
      dates('25/07/05', {year=2005,month=7,day=25})
      dates('20 Mar 1959', {year=1959,month=3,day=20})
    end)

  end)



  describe("read()", function()

    it("calls the action of the matching pattern for each line", function()
      local sio = require "pl.stringio"
      local lines = [[
dodge much amazement
kitteh cheezburger
]]
      local results = {}
      sip.read(sio.open(lines), {
        {'dodge $', function(rest) results.dodge = rest end},
        {'kitteh $', function(rest) results.kitteh = rest end},
      })
      assert.same({ dodge = 'much amazement', kitteh = 'cheezburger' }, results)
    end)

  end)

end)
