local data = require "pl.data"
local List = require "pl.List"
local array = require "pl.array2d"
local func = require "pl.func"
local seq = require "pl.seq"
local stringio = require "pl.stringio"
local utils = require "pl.utils"
local Date = require "pl.Date"

-- tab-separated data, explicit column names
local EVENTS_DATA = [[
EventID	Magnitude	LocationX	LocationY	LocationZ	LocationError	EventDate	DataFile
981124001	2.0	18988.4	10047.1	4149.7	33.8	24/11/1998 11:18:05	981124DF.AAB
981125001	0.8	19104.0	9970.4	5088.7	3.0	25/11/1998 05:44:54	981125DF.AAB
981127003	0.5	19012.5	9946.9	3831.2	46.0	27/11/1998 17:15:17	981127DF.AAD
981127005	0.6	18676.4	10606.2	3761.9	4.4	27/11/1998 17:46:36	981127DF.AAF
981127006	0.2	19109.9	9716.5	3612.0	11.8	27/11/1998 19:29:51	981127DF.AAG
]]

-- space-separated, but with last field containing spaces.
local PROCESSES_DATA = [[
USER PID %MEM %CPU COMMAND
sdonovan 2333  0.3 0.1 background --n=2
root 2332  0.4  0.2 fred --start=yes
root 2338  0.2  0.1 backyard-process
]]

-- CSV, Excel style. Double-quoted fields are allowed, and they may contain commas!
local BOOKINGS_DATA = [[
"Department Name","Employee ID",Project,"Hours Booked"
sales,1231,overhead,4
sales,1255,overhead,3
engineering,1501,development,5
engineering,1501,maintenance,3
engineering,1433,maintenance,10
]]

-- comma-separated, unquoted fieldnames with spaces
local BOOKINGS_UNQUOTED_DATA = [[
Department Name,Employee ID,Project,Hours Booked
sales, 1231,overhead,4
sales,1255,overhead,3
engineering,1501,development,5
engineering,1501,maintenance,3
engineering,1433,maintenance,10
]]

local LOG_DATA = [[
Time Message
1266840760 +# EE7C0600006F0D00C00F06010302054000000308010A00002B00407B00
1266840760 closure data 0.000000 1972 1972 0
1266840760 ++ 1266840760 EE 1
1266840760 +# EE7C0600006F0D00C00F06010302054000000408020A00002B00407B00
1266840764 closure data 0.000000 1972 1972 0
1266840764 ++ 1266840764 EE 1
1266840764 +# EE7C0600006F0D00C00F06010302054000000508030A00002B00407B00
1266840768 duplicate?
1266840768 +# EE7C0600006F0D00C00F06010302054000000508030A00002B00407B00
1266840768 closure data 0.000000 1972 1972 0
]]

-- a 10x10 multiplication table, without column headers
local function new_table_data()
  local dat = List()
  local row = List.range(1, 10)
  for i = 1, 10 do
    dat:append(row:map('*', i))
  end
  -- the delimiter is deduced from the fieldname string, so a string just
  -- containing the delimiter will set it, and the fieldnames will be empty.
  return data.new(dat, ',')
end



describe("pl.data", function()

  describe("read()", function()

    it("reads tab-separated data with column names", function()
      local t1 = data.read(stringio.open(EVENTS_DATA))
      assert.same({2, 0.8, 0.5, 0.6, 0.2}, array.column(t1, 2))
    end)


    it("converts only numerical columns", function()
      -- only numerical columns (deduced from first data row) are converted by default
      local t1 = data.read(stringio.open(EVENTS_DATA))
      local EDI = t1.fieldnames:index 'EventDate'
      assert.equal('string', type(t1[1][EDI]))
    end)


    it("collects the remaining fields into the last field", function()
      -- useful with space-delimited data where the last field may contain spaces.
      local t2 = assert(data.read(stringio.open(PROCESSES_DATA), {last_field_collect=true}))
      assert.equal('root,2332,0.4,0.2,fred --start=yes', List(t2[2]):join ',')
    end)


    it("converts fieldnames into valid identifiers", function()
      local t2 = assert(data.read(stringio.open(PROCESSES_DATA), {last_field_collect=true}))
      assert.same(List{'USER', 'PID', '_MEM', '_CPU', 'COMMAND'}, t2.fieldnames)
    end)


    it("reads CSV with quoted fields and keeps the original fieldnames", function()
      local t3 = data.read(stringio.open(BOOKINGS_DATA), {csv=true})
      assert.same(List{'Department_Name', 'Employee_ID', 'Project', 'Hours_Booked'}, t3.fieldnames)
      assert.same(List{'Department Name', 'Employee ID', 'Project', 'Hours Booked'}, t3.original_fieldnames)
    end)


    it("applies custom column converters", function()
      local function date_convert(ds)
        return Date(tonumber(ds))
      end
      local d = data.read(stringio.open(LOG_DATA), {convert={[1]=date_convert}, last_field_collect=true})
      assert.equal(2, #d[1])
      assert.equal(2010, d[2][1]:year())
    end)


    it("converts empty CSV fields to 0", function()
      local d = data.read(stringio.open 'One,Two\n1,\n,20\n', {csv=true})
      assert.same({
        {1, 0}, {0, 20},
        original_fieldnames = {"One", "Two"}, fieldnames = {"One", "Two"}, delim = ","
      }, d)
    end)

  end)



  describe("column_by_name()", function()

    it("returns a column by name", function()
      local t1 = data.read(stringio.open(EVENTS_DATA))
      assert.same(List{2, 0.8, 0.5, 0.6, 0.2}, t1:column_by_name 'Magnitude')
    end)


    it("returns a column by index", function()
      local dat = new_table_data()
      assert.same(List{2, 4, 6, 8, 10, 12, 14, 16, 18, 20}, dat:column_by_name(2))
    end)

  end)



  describe("select()", function()

    it("returns an iterator over the selected fields", function()
      local t1 = data.read(stringio.open(EVENTS_DATA))
      -- seq.copy returns a List
      assert.same(List{18988.4, 19104, 18676.4}, seq(t1:select 'LocationX where Magnitude > 0.5'):copy())
    end)


    it("selects with '==' conditions", function()
      -- select queries are NOT SQL so remember to use == !
      local t2 = assert(data.read(stringio.open(PROCESSES_DATA), {last_field_collect=true}))
      local s = t2:select('_MEM where USER=="root"')
      assert.equal(0.4, s())
      assert.equal(0.2, s())
      assert.is_nil(s())
    end)


    it("accepts a table with fields and a where function", function()
      local t3 = data.read(stringio.open(BOOKINGS_DATA), {csv=true})
      local q = t3:select {
        fields = {'Employee_ID', 'Hours_Booked'},
        where = function(row) return row[1] == 'engineering' end
      }
      assert.same({{1501, 5}, {1501, 3}, {1433, 10}}, seq.copy2(q))
    end)


    it("selects from data with a deduced delimiter", function()
      local t = data.read(stringio.open(BOOKINGS_UNQUOTED_DATA))
      local q = t:select 'Employee_ID,Hours_Booked where Department_Name == "engineering"'
      assert.same(utils.pack(1501, 5), utils.pack(q()))
      assert.same(utils.pack(1501, 3), utils.pack(q()))
      assert.same(utils.pack(1433, 10), utils.pack(q()))
    end)


    it("evaluates expressions in the field list", function()
      local dat = new_table_data()
      local q = dat:select '$3,2*$4 where $1 == 8'
      assert.same(utils.pack(24, 64), utils.pack(q()))
    end)

  end)



  describe("select_row()", function()

    it("returns rows that can be modified and written", function()
      local t3 = data.read(stringio.open(BOOKINGS_DATA), {csv=true})
      local outf = stringio.create()
      local names = {[1501]='don', [1433]='dilbert'}

      t3:write_row(outf, {'Employee', 'Hours_Booked'})
      local q = t3:select_row {
        fields = {'Employee_ID', 'Hours_Booked'},
        where = func.Eq(func._1[1], 'engineering')
      }
      for row in q do
        row[1] = names[row[1]]
        t3:write_row(outf, row)
      end

      assert.equal([[
Employee,Hours_Booked
don,5
don,3
dilbert,10
]], outf:value())
    end)

  end)



  describe("copy_select()", function()

    it("returns a data object with numerical field indices", function()
      local dat = new_table_data()
      local res = dat:copy_select '$1,$3 where $1 > 5'
      assert.same(List{
        List{6, 18},
        List{7, 21},
        List{8, 24},
        List{9, 27},
        List{10, 30},
      }, List(res))
    end)

  end)



  describe("new()", function()

    it("creates a data object from a 2D array", function()
      local dat = new_table_data()
      local out = stringio.create()
      dat:write(out, ',')
      assert.equal([[
1,2,3,4,5,6,7,8,9,10
2,4,6,8,10,12,14,16,18,20
3,6,9,12,15,18,21,24,27,30
4,8,12,16,20,24,28,32,36,40
5,10,15,20,25,30,35,40,45,50
6,12,18,24,30,36,42,48,54,60
7,14,21,28,35,42,49,56,63,70
8,16,24,32,40,48,56,64,72,80
9,18,27,36,45,54,63,72,81,90
10,20,30,40,50,60,70,80,90,100
]], out:value())
    end)

  end)



  describe("flatten()", function()

    it("falls back to array2d methods", function()
      -- array2d.flatten(t) makes a 1D list out of a 2D array,
      -- and then List.minmax() gets the extrema.
      local dat = assert(data.read(stringio.open [[
1.0 0.1
0.2 1.3
]]))
      assert.same(utils.pack(0.1, 1.3), utils.pack(dat:flatten():minmax()))
    end)

  end)



  describe("write()", function()

    it("writes with explicit fieldnames and delimiter", function()
      local out = stringio.create()
      data.write({{1, 2, 3}, {10, 20, 30}}, out, {'A', 'B', 'C'}, ',')
      assert.equal([[
A,B,C
1,2,3
10,20,30
]], out:value())
    end)


    it("writes fieldnames from the data, tab-separated by default", function()
      local out = stringio.create()
      local d = {{1, 2, 3}, {10, 20, 30}}
      d.fieldnames = {'A', 'B', 'C'}
      data.write(d, out)
      assert.equal("A\tB\tC\n1\t2\t3\n10\t20\t30\n", out:value())
    end)

  end)


  describe("read() with short rows", function()

    it("returns an error when a numeric field is missing", function()
      local d, err = data.read(stringio.open("x,y\n1,2\n3\n"))
      assert.is_nil(d)
      assert.equal("missing field 2 at line 3", err)
    end)


    it("returns an error with thousands_dot too", function()
      local d, err = data.read(stringio.open("x,y\n1,2\n3\n"), {thousands_dot=true})
      assert.is_nil(d)
      assert.equal("missing field 2 at line 3", err)
    end)

  end)

end)
