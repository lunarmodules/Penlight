local Date = require("pl.Date")

describe("pl.Date", function ()

  describe("function", function ()

    describe("Format()", function ()

      it("should output parsable inputs", function ()
        local function assert_date_format(expected, format)
          local df = Date.Format(format)
          local d = df:parse(expected)
          assert.is.equal(expected, df:tostring(d))
        end
        assert_date_format('02/04/10', 'dd/mm/yy')
        assert_date_format('04/02/2010', 'mm/dd/yyyy')
        assert_date_format('2011-02-20', 'yyyy-mm-dd')
        assert_date_format('20070320', 'yyyymmdd')
        assert_date_format('23:10', 'HH:MM')
      end)


      it("should parse 'slack' fields", function ()
        local df = Date.Format("m/d/yy")
        -- TODO: Re-enable when issue #359 fixed
        -- assert.is.equal('01/05/99', df:tostring(df:parse('1/5/99')))
        assert.is.equal('01/05/01', df:tostring(df:parse('1/5/01')))
        assert.is.equal('01/05/32', df:tostring(df:parse('1/5/32')))
      end)


      it("parses a date in a fixed format", function ()
        local iso = Date.Format 'yyyy-mm-dd'
        local d = iso:parse '2010-04-10'
        assert.same({ 10, 4, 2010 }, { d:day(), d:month(), d:year() })
      end)


      it("round-trips a date through another format", function ()
        local d = Date.Format('yyyy-mm-dd'):parse '2010-04-10'
        local amer = Date.Format 'mm/dd/yyyy'
        assert.equal(d, amer:parse(amer:tostring(d)))
      end)

    end)



    describe("Date()", function ()

      it("creates the current time in UTC with 'utc'", function ()
        -- these refer to the same time
        local now, utc = Date(), Date 'utc'
        assert.equal('zero', tostring(now - utc))
      end)

    end)



    describe("Interval()", function ()

      it("creates a time interval", function ()
        local d1 = Date.Interval(1202)
        local d2 = Date.Interval(1500)
        assert.equal("4 min 58 sec ", tostring(d2:diff(d1)))
      end)

    end)

  end)



  describe("method", function ()

    describe("add()", function ()

      it("adds to a date", function ()
        local d = Date() -- today
        d:add { day = 1 }  -- tomorrow
        assert.is_true(d > Date())
      end)

    end)



    describe("toUTC()", function ()

      local df

      before_each(function ()
        df = Date.Format()
      end)



      it("converts an ISO 8601 date with offset to UTC", function ()
        assert.equal(Date(2010,05,10,12,35,23), df:parse('2010-05-10 12:35:23Z'):toUTC())
        assert.equal(Date(2008,10,03,12,30), df:parse('2008-10-03T14:30+02'):toUTC())
        assert.equal(Date(2008,10,03,16,0), df:parse('2008-10-03T14:00-02:00'):toUTC())
      end)

    end)



    describe("Format:parse()", function ()

      local df

      before_each(function ()
        df = Date.Format()
      end)



      it("parses flexible date formats", function ()
        assert.equal(Date {hour=15,min=30}, df:parse '15:30')
        assert.equal(Date {hour=20,min=5}, df:parse '8.05pm')
        assert.equal(Date {year=2002,month=10,day=28}, df:parse '28/10/02')
        assert.equal(Date {year=2012,month=2,day=5}, df:parse ' 5 Feb 2012 ')
        assert.equal(Date {month=7,day=20}, df:parse '20 Jul ')
        assert.equal(Date {year=2002,month=4,day=5,hour=15,min=30,sec=43}, df:parse '05/04/02 15:30:43')
        assert.equal(Date {month=3}, df:parse 'march')
        assert.equal(Date {year=2010,month=5,day=23,hour=1,min=30}, df:parse '2010-05-23T0130')
        assert.equal(Date {year=2008,month=10,day=3,hour=14,min=30,sec=45}, df:parse '2008-10-03T14:30:45')
      end)


      it("allows a comma after the month", function ()
        assert.equal(Date {year=2013,month=07,day=18,hour=12,min=0,sec=0}, df:parse '18 July, 2013 12:00:00')
      end)


      it("parses an ISO 8601 date with 'Z' as UTC", function ()
        local d = df:parse '2016-05-01T14:30:00Z'
        assert.equal(2016, d:year())
        assert.equal(5, d:month())
        assert.equal(1, d:day())
        assert.equal(14, d:hour())
        assert.equal(30, d:min())
        assert.equal(0, d:sec())
      end)


      it("returns an error for out of range values", function ()
        assert.matches('40 is not between 1 and 31', select(2, df:parse('2005-10-40 01:30')))
        assert.matches('14 is not between 0 and 12', select(2, df:parse('14.20pm')))
      end)

    end)

  end)



  describe("meta method", function ()

    describe("__tostring()", function ()

      it("should be suitable for serialization", function ()
        local df = Date.Format()
        local du = df:parse("2008-07-05")
        assert.is.equal(du, du:toUTC())
      end)

    end)



    describe("__add() / __sub()", function ()

      it("adds a table of units, and returns the interval between dates", function ()
        local d = Date.Format():parse '2007-08-10'
        -- '+' works like add, but can also work with intervals
        local nxt = d + {month=1}
        -- '-' is an alias for the diff method
        assert.equal('1 month ', tostring(nxt - d))
      end)

    end)

  end)

end)
