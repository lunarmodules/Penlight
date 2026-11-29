local xml = require "pl.xml"
local path = require "pl.path"
local utils = require "pl.utils"

-- we particularly want to test the built-in XML parser here, not lxp.lom
local function parse(str)
  return xml.parse(str, false, true)
end

-- Prosody stanza.lua style XML building
local function new_children_doc()
  return xml.new 'children' :
    addtag 'child' :
      addtag 'name' :
        text 'alice' :
        up() :
      addtag 'age' :
        text '5' :
        up() :
      addtag('toy', {type='fluffy'}) :
        up() :
      up() :
    addtag 'child':
      addtag 'name' :
        text 'bob' :
        up() :
      addtag 'age' :
        text '6' :
        up() :
      addtag('toy', {type='squeaky'})
end

-- Google Weather service results
local JOBURG_XML = [[
<?xml version="1.0"?>
<xml_api_reply version='1'>
  <weather module_id='0' tab_id='0' mobile_zipped='1' section='0' row='0' mobile_row='0'>
    <forecast_information>
      <city data='Johannesburg, Gauteng'/>
      <postal_code data='Johannesburg,ZA'/>
      <latitude_e6 data=''/>
      <longitude_e6 data=''/>
      <forecast_date data='2010-10-02'/>
      <current_date_time data='2010-10-02 18:30:00 +0000'/>
      <unit_system data='US'/>
    </forecast_information>
    <current_conditions>
      <condition data='Clear'/>
      <temp_f data='75'/>
      <temp_c data='24'/>
      <humidity data='Humidity: 19%'/>
      <icon data='/ig/images/weather/sunny.gif'/>
      <wind_condition data='Wind: NW at 7 mph'/>
    </current_conditions>
    <forecast_conditions>
      <day_of_week data='Sat'/>
      <low data='60'/>
      <high data='89'/>
      <icon data='/ig/images/weather/sunny.gif'/>
      <condition data='Clear'/>
    </forecast_conditions>
    <forecast_conditions>
      <day_of_week data='Sun'/>
      <low data='53'/>
      <high data='86'/>
      <icon data='/ig/images/weather/sunny.gif'/>
      <condition data='Clear'/>
    </forecast_conditions>
    <forecast_conditions>
      <day_of_week data='Mon'/>
      <low data='57'/>
      <high data='87'/>
      <icon data='/ig/images/weather/sunny.gif'/>
      <condition data='Clear'/>
    </forecast_conditions>
    <forecast_conditions>
      <day_of_week data='Tue'/>
      <low data='60'/>
      <high data='84'/>
      <icon data='/ig/images/weather/sunny.gif'/>
      <condition data='Clear'/>
    </forecast_conditions>
  </weather>
</xml_api_reply>

]]

local CONFIG_XML = [[
<config>
    <alpha>1.3</alpha>
    <beta>10</beta>
    <name>bozo</name>
</config>
]]

local CONFIG_TYPED_XML = [[
<config>
    <alpha type='number'>1.3</alpha>
    <beta type='number'>10</beta>
    <name type='string'>bozo</name>
</config>
]]

local IMAGEMAGICK_XML = [[

<configuremap>
  <configure name="NAME" value="ImageMagick"/>
  <configure name="LIB_VERSION" value="0x651"/>
  <configure name="LIB_VERSION_NUMBER" value="6,5,1,3"/>
  <configure name="RELEASE_DATE" value="2009-05-01"/>
  <configure name="VERSION" value="6.5.1"/>
  <configure name="CC" value="vs7"/>
  <configure name="HOST" value="windows-unknown-linux-gnu"/>
  <configure name="DELEGATES" value="bzlib freetype jpeg jp2 lcms png tiff x11 xml wmf zlib"/>
  <configure name="COPYRIGHT" value="Copyright (C) 1999-2009 ImageMagick Studio LLC"/>
  <configure name="WEBSITE" value="http://www.imagemagick.org"/>

</configuremap>
]]

-- short excerpt from
-- /usr/share/mobile-broadband-provider-info/serviceproviders.xml
local SERVICEPROVIDERS_XML = [[
<serviceproviders format="2.0">
<country code="za">
	<provider>
		<name>Cell-c</name>
		<gsm>
			<network-id mcc="655" mnc="07"/>
			<apn value="internet">
				<username>Cellcis</username>
				<dns>196.7.0.138</dns>
				<dns>196.7.142.132</dns>
			</apn>
		</gsm>
	</provider>
	<provider>
		<name>MTN</name>
		<gsm>
			<network-id mcc="655" mnc="10"/>
			<apn value="internet">
				<dns>196.11.240.241</dns>
				<dns>209.212.97.1</dns>
			</apn>
		</gsm>
	</provider>
	<provider>
		<name>Vodacom</name>
		<gsm>
			<network-id mcc="655" mnc="01"/>
			<apn value="internet">
				<dns>196.207.40.165</dns>
				<dns>196.43.46.190</dns>
			</apn>
			<apn value="unrestricted">
				<name>Unrestricted</name>
				<dns>196.207.32.69</dns>
				<dns>196.43.45.190</dns>
			</apn>
		</gsm>
	</provider>
	<provider>
		<name>Virgin Mobile</name>
		<gsm>
			<apn value="vdata">
				<dns>196.7.0.138</dns>
				<dns>196.7.142.132</dns>
			</apn>
		</gsm>
	</provider>
</country>

</serviceproviders>
]]

local PARAMS_XML = [[
<!DOCTYPE xml>
<params>
<param>
  <name>XXX</name>
  <value></value>
</param>
<param>
  <name>YYY</name>
  <value>1</value>
</param>
</params>
]]



describe("xml", function()

  describe("new()", function()

    it("creates a new xml-document", function()
      local doc = xml.new("main")
      assert.equal("<main/>", doc:tostring())
    end)


    it("fails without a tag", function()
      assert.has.error(function()
        xml.new()
      end, "expected 'tag' to be a string value, got: nil")
    end)


    it("fails with bad attributes", function()
      assert.has.error(function()
        xml.new("tag", "not a table...")
      end, "expected 'attr' to be a table value, got: string")
    end)


    it("adds attributes if given", function()
      local doc = xml.new("main", { hello = "world" })
      assert.equal("<main hello='world'/>", doc:tostring())
    end)

  end)



  describe("parse()", function()

    local filename


    after_each(function()
      if filename then
        os.remove(filename)
        filename = nil
      end
    end)



    it("parses a file by name", function()
      filename = path.tmpname()
      utils.writefile(filename, '<hello><world/></hello>')
      local doc = xml.parse(filename, true, true)
      assert.equal('table', type(doc))
      assert.equal([[
<?xml version='1.0'?>
<hello>
  <world/>
</hello>]], xml.tostring(doc, '', '  ', nil, true))
    end)


    it("drops comments", function()
      local doc = parse [[
<hello>
<!-- any <i>momentous</i> stuff here -->
dolly
</hello>
]]
      assert.equal([[
<hello>
dolly
</hello>]], xml.tostring(doc))
    end)


    it("parses attribute names with underscores", function()
      local doc = parse [[
<hello>
    <tag my_attribute='my_value'>dolly</tag>
</hello>
]]
      assert.equal([[
<hello><tag my_attribute='my_value'>dolly</tag></hello>]], xml.tostring(doc))
    end)

  end)



  describe("elem()", function()

    it("creates a node", function()
      local doc = xml.elem("main")
      assert.equal("<main/>", doc:tostring())
    end)


    it("creates a node, with single text element", function()
      local doc = xml.elem("main", "oh my")
      assert.equal("<main>oh my</main>", doc:tostring())
    end)


    it("creates a node, with single child tag/Node", function()
      local doc = xml.elem("main", xml.new("child"))
      assert.equal("<main><child/></main>", doc:tostring())
    end)


    it("creates a node, with multiple text elements", function()
      local doc = xml.elem("main", { "this ", "is ", "nice" })
      assert.equal("<main>this is nice</main>", doc:tostring())
    end)


    it("creates a node, with multiple child tags/Nodes", function()
      local doc = xml.elem("main", { xml.new "this", xml.new "is", xml.new "nice" })
      assert.equal("<main><this/><is/><nice/></main>", doc:tostring())
    end)


    it("creates a node, with attributes", function()
      local doc = xml.elem("main", { hello = "world" })
      assert.equal("<main hello='world'/>", doc:tostring())
    end)


    it("creates a node, with text/Node children and attributes", function()
      local doc = xml.elem("main", {
        "prefix",
        xml.elem("child", { "this ", "is ", "nice"}),
        "postfix",
        attrib = "value"
      })
      assert.equal("<main attrib='value'>prefix<child>this is nice</child>postfix</main>", doc:tostring())
    end)


    it("creates a node, with text/Node nested children and attributes", function()
      local doc = xml.elem("main", {
        "prefix",
        xml.elem("child", {
          "this",
          xml.elem "is",
          "nice",
        }),
        "postfix",
        attrib = "value"
      })
      assert.equal("<main attrib='value'>prefix<child>this<is/>nice</child>postfix</main>", doc:tostring())
    end)

  end)



  describe("tags()", function()

    it("creates constructors", function()
      local parent, child = xml.tags({ "mom" , "kid" })
      local doc = parent {child 'Bob', child 'Annie'}
      assert.equal("<mom><kid>Bob</kid><kid>Annie</kid></mom>", doc:tostring())
    end)


    it("creates constructors from CSV values", function()
      local parent, child = xml.tags("mom,kid" )
      local doc = parent {child 'Bob', child 'Annie'}
      assert.equal("<mom><kid>Bob</kid><kid>Annie</kid></mom>", doc:tostring())
    end)


    it("creates constructors from CSV values, ignores surrounding whitespace", function()
      local parent, child = xml.tags(" mom , kid " )
      local doc = parent {child 'Bob', child 'Annie'}
      assert.equal("<mom><kid>Bob</kid><kid>Annie</kid></mom>", doc:tostring())
    end)


    it("builds documents equal to stanza-style built ones", function()
      local children, child, toy, name, age = xml.tags 'children, child, toy, name, age'
      local d1 = children {
        child {name 'alice', age '5', toy {type='fluffy'}},
        child {name 'bob', age '6', toy {type='squeaky'}}
      }
      assert.is_true(xml.compare(new_children_doc(), d1))
    end)

  end)



  describe("addtag()", function()

    it("adds a Node", function()
      local doc = xml.new("main")
      doc:addtag("penlight", { hello = "world" })
      assert.equal("<main><penlight hello='world'/></main>", doc:tostring())

      -- moves position
      doc:addtag("expat")
      assert.equal("<main><penlight hello='world'><expat/></penlight></main>", doc:tostring())
    end)

  end)



  describe("text()", function()

    it("adds text", function()
      local doc = xml.new("main")
      doc:text("penlight")
      assert.equal("<main>penlight</main>", doc:tostring())

      -- moves position
      doc:text("expat")
      assert.equal("<main>penlightexpat</main>", doc:tostring())
    end)

  end)



  describe("up()", function()

    it("moves position up 1 level", function()
      local doc = xml.new("main")
      doc:addtag("one")
      doc:addtag("two-a")
      doc:up()
      doc:addtag("two-b")
      assert.equal("<main><one><two-a/><two-b/></one></main>", doc:tostring())

      -- doesn't move beyond top level
      for i = 1, 10 do
        doc:up()
      end
      doc:addtag("solong")
      assert.equal("<main><one><two-a/><two-b/></one><solong/></main>", doc:tostring())
    end)

  end)



  describe("reset()", function()

    it("resets position to top Node", function()
      local doc = xml.new("main")
      doc:addtag("one")
      doc:addtag("two")
      doc:addtag("three")
      doc:reset()
      doc:addtag("solong")
      assert.equal("<main><one><two><three/></two></one><solong/></main>", doc:tostring())
    end)

  end)



  describe("add_direct_child", function()

    it("adds a child node", function()
      local doc = xml.new("main")
      doc:add_direct_child(xml.new("child"))
      assert.equal("<main><child/></main>", doc:tostring())

      doc:add_direct_child(xml.new("child"))
      assert.equal("<main><child/><child/></main>", doc:tostring())
    end)


    it("adds a text node", function()
      local doc = xml.new("main")
      doc:add_direct_child("child")
      assert.equal("<main>child</main>", doc:tostring())

      doc:add_direct_child("child")
      assert.equal("<main>childchild</main>", doc:tostring())
    end)

  end)



  describe("add_child()", function()

    it("adds a child at the current position", function()
      local doc = xml.new("main")
      doc:addtag("one")
      doc:add_child(xml.new("item1"))
      doc:add_child(xml.new("item2"))
      doc:add_child(xml.new("item3"))
      assert.equal("<main><one><item1/><item2/><item3/></one></main>", doc:tostring())
    end)

  end)



  describe("set_attribs()", function()

    it("sets attributes on the Node", function()
      local doc = xml.new("main")
      doc:addtag("one") -- moves position


      doc:set_attribs( { one = "a" })
      assert.equal("<main one='a'><one/></main>", doc:tostring())

      -- overwrites and adds
      doc:set_attribs( { one = "1", two = "2" })
      assert.matches("one='1'", doc:tostring())
      assert.matches("two='2'", doc:tostring())

      -- 'two' doesn't get removed
      doc:set_attribs( { one = "a" })
      assert.matches("one='a'", doc:tostring())
      assert.matches("two='2'", doc:tostring())
    end)

  end)



  describe("set_attrib()", function()

    it("sets/deletes a single attribute on the Node", function()
      local doc = xml.new("main")
      doc:addtag("one") -- moves position


      doc:set_attrib("one", "a")
      assert.equal("<main one='a'><one/></main>", doc:tostring())

      -- deletes
      doc:set_attrib("one", nil)
      assert.equal("<main><one/></main>", doc:tostring())
    end)

  end)



  describe("get_attribs()", function()

    it("gets attributes on the Node", function()
      local doc = xml.new("main")
      doc:addtag("one") -- moves position

      doc:set_attribs( { one = "1", two = "2" })
      assert.same({ one = "1", two = "2" }, doc:get_attribs())
    end)

  end)



  describe("subst()", function()

    it("converts Lua data to a document using a template", function()
      local children, child, toy, name, age = xml.tags 'children, child, toy, name, age'
      local d1 = children {
        child {name 'alice', age '5', toy {type='fluffy'}},
        child {name 'bob', age '6', toy {type='squeaky'}}
      }
      local templ = child {name '$name', age '$age', toy{type='$toy'}}
      local d2 = children(templ:subst{
        {name='alice', age='5', toy='fluffy'},
        {name='bob', age='6', toy='squeaky'}
      })
      assert.is_true(xml.compare(d1, d2))
    end)

  end)



  describe("child_with_name()", function()

    it("returns the first child", function()
      local doc = xml.new("main")
      doc:add_child(xml.elem "one")
      doc:text("hello")
      doc:add_child(xml.elem "two")
      doc:text("goodbye")
      doc:add_child(xml.elem "three")

      local child = doc:child_with_name("two")
      assert.not_nil(child)
      assert.equal(doc[3], child)
    end)

  end)



  describe("tostring()", function()

    it("renders a chained-built document", function()
      local d = xml.new 'top' : addtag 'child' : text 'alice' : up() : addtag 'child' : text 'bob'
      assert.equal("<top><child>alice</child><child>bob</child></top>", xml.tostring(d))
    end)


    it("renders with indentation", function()
      assert.equal([[

<children>
  <child>
    <name>alice</name>
    <age>5</age>
    <toy type='fluffy'/>
  </child>
  <child>
    <name>bob</name>
    <age>6</age>
    <toy type='squeaky'/>
  </child>
</children>]], xml.tostring(new_children_doc(), '', '  '))
    end)


    it("renders a template with an initial indent", function()
      local SP, country, provider, gsm, apn, dns = xml.tags 'serviceprovider, country, provider, gsm, apn, dns'
      local name = xml.tags 'name'
      local t = SP{country{code="$country", provider{
        name '$name', gsm{apn {value="$apn", dns '196.43.46.190'}}
      }}}
      assert.equal([[

 <serviceprovider>
   <country code='$country'>
     <provider>
       <name>$name</name>
       <gsm>
         <apn value='$apn'>
           <dns>196.43.46.190</dns>
         </apn>
       </gsm>
     </provider>
   </country>
 </serviceprovider>]], xml.tostring(t, ' ', '  '))
    end)


    it("renders attributes in the order of the array part", function()
      local doc = xml.new('AttrList', {
        Attr3 = "Value3",
        Attr1 = "Value1",
        Attr2 = "Value2",
        [1] = 'Attr1', [2] = 'Attr2', [3] = 'Attr3'
      })
      assert.equal("<AttrList Attr1='Value1' Attr2='Value2' Attr3='Value3'/>", xml.tostring(doc))
    end)

  end)



  describe("get_elements_with_name()", function()

    it("returns matching nodes", function()
      local doc = assert(xml.parse[[
        <person>
          <name>John</name>
          <children>
            <person>
              <name>Bob</name>
              <children>
                <person>
                  <name>Bob junior</name>
                </person>
              </children>
            </person>
            <person>
              <name>Annie</name>
              <children>
                <person>
                  <name>Melissa</name>
                </person>
                <person>
                  <name>Noel</name>
                </person>
              </children>
            </person>
          </children>
        </person>
      ]])

      local list = doc:get_elements_with_name("name")
      for i, entry in ipairs(list) do
        list[i] = entry:get_text()
      end
      assert.same({"John", "Bob", "Bob junior", "Annie", "Melissa", "Noel"}, list)

      -- if tag not found, returns empty table
      local list = doc:get_elements_with_name("unknown")
      assert.same({}, list)
    end)

  end)



  describe("children()", function()

    it("iterates over all children", function()
      local doc = xml.elem("main", {
        "prefix",
        xml.elem("child"),
        "postfix",
        attrib = "value"
      })

      local lst = {}
      for node in doc:children() do
        lst[#lst+1] = tostring(node)
      end
      assert.same({ "prefix", "<child/>", "postfix"}, lst)
    end)


    it("doesn't fail on empty node", function()
      local doc = xml.elem("main")
      local lst = {}
      for node in doc:children() do
        lst[#lst+1] = tostring(node)
      end
      assert.same({}, lst)
    end)

  end)



  describe("first_childtag()", function()

    it("returns first non-text tag", function()
      local doc = xml.elem("main", {
        "prefix",
        xml.elem("child"),
        "postfix",
        attrib = "value"
      })

      local node = doc:first_childtag()
      assert.same("<child/>", tostring(node))
    end)


    it("returns nil if there is none", function()
      local doc = xml.elem("main", {
        "prefix",
        "postfix",
        attrib = "value"
      })

      local node = doc:first_childtag()
      assert.is_nil(node)
    end)

  end)



  describe("matching_tags()", function()

    local _ = [[
      <root xmlns:h="http://www.w3.org/TR/html4/"
            xmlns:f="https://www.w3schools.com/furniture">

      <h:table>
        <h:tr>
          <h:td>Apples</h:td>
          <h:td>Bananas</h:td>
        </h:tr>
      </h:table>

      <f:table>
        <f:name>African Coffee Table</f:name>
        <f:width>80</f:width>
        <f:length>120</f:length>
      </f:table>

      </root>
    ]]

    pending("xmlns is weird...", function()
      -- the xmlns stuff doesn't make sense
    end)

  end)



  describe("childtags()", function()

    it("returns the first child", function()
      local doc = xml.new("main")
      doc:add_child(xml.elem "one")
      doc:text("hello")
      doc:add_child(xml.elem "two")
      doc:text("goodbye")
      doc:add_child(xml.elem "three")

      local lst = {}
      for node in doc:childtags() do
        lst[#lst+1] = tostring(node)
      end
      assert.same({"<one/>", "<two/>", "<three/>"},lst)
    end)

  end)



  describe("maptags()", function()

    it("updates nodes", function()
      local doc = xml.new("main")
      doc:add_child(xml.elem "one")
      doc:text("hello")
      doc:add_child(xml.elem "two")
      doc:text("goodbye")
      doc:add_child(xml.elem "three")

      doc:maptags(function(node)
        if node.tag then
          -- return a new object so we know it got replaced
          return xml.new(node.tag:upper())
        end
        return node
      end)
      assert.same("<main><ONE/>hello<TWO/>goodbye<THREE/></main>", doc:tostring())
    end)


    it("removes nodes", function()
      local doc = xml.new("main")
      doc:add_child(xml.elem "one")
      doc:text("hello")
      doc:add_child(xml.elem "two")
      doc:text("goodbye")
      doc:add_child(xml.elem "three")

      doc:maptags(function(node)
        if node.tag then
          return nil -- remove it
        end
        return node
      end)
      assert.same("<main>hellogoodbye</main>", doc:tostring())
    end)

  end)



  describe("xml_escape()", function()

    it("escapes reserved characters", function()
      local esc = xml.xml_escape([["'<>&]])
      assert.same("&quot;&apos;&lt;&gt;&amp;", esc)
    end)


    it("escapes non-printable characters as \\xHH", function()
      -- Test null byte
      local esc = xml.xml_escape("hello\000world")
      assert.same("hello\\x00world", esc)

      -- Test control characters
      local esc2 = xml.xml_escape("\001\002\003")
      assert.same("\\x01\\x02\\x03", esc2)

      -- Test DEL character
      local esc3 = xml.xml_escape("test\127end")
      assert.same("test\\x7Fend", esc3)
    end)


    it("preserves tab, newline, carriage return", function()
      local esc = xml.xml_escape("hello\tworld\n")
      assert.same("hello\tworld\n", esc)

      local esc2 = xml.xml_escape("line1\r\nline2")
      assert.same("line1\r\nline2", esc2)
    end)


    it("escapes high ASCII characters (127-255)", function()
      -- Only DEL (127) should be escaped, high bytes (128-255) are preserved for UTF-8
      -- Note: Using decimal escape sequences (\ddd) for Lua 5.1 compatibility
      -- Lua 5.1 doesn't support \xHH hex escapes
      local esc = xml.xml_escape("test\127")
      assert.same("test\\x7F", esc)

      -- High bytes preserved
      local esc2 = xml.xml_escape("test\128\255")
      assert.same("test\128\255", esc2)
    end)


    it("handles mixed content with both special and non-printable chars", function()
      -- \0 = null byte, \1 = SOH (using decimal escapes for Lua 5.1)
      local esc = xml.xml_escape("hello\0<tag>&\1world")
      assert.same("hello\\x00&lt;tag&gt;&amp;\\x01world", esc)
    end)


    it("handles UTF-8 text correctly", function()
      -- UTF-8 multi-byte characters should be preserved (not escaped)
      local esc = xml.xml_escape("你好世界")
      assert.same("你好世界", esc)

      local esc2 = xml.xml_escape("hello 世界 <tag>")
      assert.same("hello 世界 &lt;tag&gt;", esc2)
    end)


    it("handles empty string", function()
      local esc = xml.xml_escape("")
      assert.same("", esc)
    end)


    it("handles string with only printable characters", function()
      local esc = xml.xml_escape("Hello World 123!")
      assert.same("Hello World 123!", esc)
    end)


    it("escapes binary data in text nodes", function()
      local doc = xml.new("data")
      -- \0=NUL, \1=SOH, \2=STX, \127=DEL (decimal escapes for Lua 5.1)
      doc:text("\0\1\2\127")
      assert.same("<data>\\x00\\x01\\x02\\x7F</data>", doc:tostring())
    end)


    it("escapes binary data in attributes", function()
      -- \0 = null byte (decimal escape for Lua 5.1)
      local doc = xml.new("data", { content = "hello\0world" })
      assert.same("<data content='hello\\x00world'/>", doc:tostring())
    end)


    it("handles real binary data: all control characters", function()
      -- Generate a string with all control characters (0-31, excluding 9, 10, 13)
      local control_chars = {}
      for i = 0, 31 do
        if i ~= 9 and i ~= 10 and i ~= 13 then  -- exclude tab, LF, CR
          table.insert(control_chars, string.char(i))
        end
      end
      table.insert(control_chars, string.char(127))  -- DEL
      local binary_data = table.concat(control_chars)

      local escaped = xml.xml_escape(binary_data)
      -- Verify all control chars are escaped
      assert.is_true(escaped:match("\\x00") ~= nil)
      assert.is_true(escaped:match("\\x7F") ~= nil)
      -- Should not contain raw control chars
      -- Use string.find with plain text search instead of pattern match (Lua 5.1 compatible)
      assert.is_false(string.find(escaped, string.char(0), 1, true) ~= nil)
    end)


    it("handles real binary data: simulated file header", function()
      -- Simulate a PNG file header: \x89PNG\r\n\x1A\n
      local png_header = string.char(0x89) .. "PNG" .. string.char(0x0D, 0x0A, 0x1A, 0x0A)
      local doc = xml.new("file", { format = "png" })
      doc:text(png_header)

      local result = doc:tostring()
      -- \137 is high byte (0x89), preserved for UTF-8, won't be escaped
      -- Using decimal escapes: \137=0x89, \13=CR, \10=LF (Lua 5.1 compatible)
      assert.is_true(result:match("\137") ~= nil)
      assert.is_true(result:match("PNG") ~= nil)
      assert.is_true(result:match("\13\10") ~= nil)  -- CRLF preserved
      assert.is_true(result:match("\\x1A") ~= nil)  -- SUB (0x1A) escaped
    end)


    it("handles real binary data: mixed binary and text", function()
      -- Simulate binary data with embedded text (like in some protocols)
      local data = "START" .. string.char(0x00, 0x01, 0x02) .. "MIDDLE" .. string.char(0x03, 0x04) .. "END"
      local escaped = xml.xml_escape(data)

      assert.same("START\\x00\\x01\\x02MIDDLE\\x03\\x04END", escaped)
    end)


    it("handles real binary data: random binary sequence", function()
      -- Generate random-like binary data
      local binary = {}
      local test_bytes = {0x00, 0x01, 0x05, 0x0E, 0x1F, 0x7F, 0xFF, 0xFE, 0x80}
      for _, b in ipairs(test_bytes) do
        table.insert(binary, string.char(b))
      end
      local data = table.concat(binary)

      local escaped = xml.xml_escape(data)
      -- Control chars should be escaped
      assert.is_true(escaped:match("\\x00") ~= nil)
      assert.is_true(escaped:match("\\x7F") ~= nil)
      -- High bytes (128-255) should be preserved for UTF-8
      assert.is_true(escaped:match(string.char(0xFF)) ~= nil)
      assert.is_true(escaped:match(string.char(0x80)) ~= nil)
    end)


    it("handles real binary data: protocol packet", function()
      -- Simulate a simple binary protocol packet
      -- Format: [STX(0x02)] [LENGTH] [DATA] [ETX(0x03)] [CHECKSUM]
      local STX = string.char(0x02)
      local ETX = string.char(0x03)
      local data = "Hello"
      local length = string.char(#data)
      local checksum = string.char(0xFF)
      local packet = STX .. length .. data .. ETX .. checksum

      local escaped = xml.xml_escape(packet)
      assert.same("\\x02\\x05Hello\\x03" .. string.char(0xFF), escaped)
    end)

  end)



  describe("xml_unescape()", function()

    it("unescapes reserved characters", function()
      local unesc = xml.xml_unescape("&quot;&apos;&lt;&gt;&amp;")
      assert.same([["'<>&]], unesc)
    end)


    it("unescapes \\xHH control character sequences", function()
      -- Using decimal escapes in expected values for Lua 5.1: \0=NUL, \1=SOH, etc.
      local unesc = xml.xml_unescape("hello\\x00world")
      assert.same("hello\0world", unesc)

      local unesc2 = xml.xml_unescape("\\x01\\x02\\x03")
      assert.same("\1\2\3", unesc2)
    end)


    it("unescapes mixed XML entities and \\xHH sequences", function()
      -- Expected string uses decimal escapes: \0=NUL, \1=SOH (Lua 5.1 compatible)
      local unesc = xml.xml_unescape("hello\\x00&lt;tag&gt;&amp;\\x01world")
      assert.same("hello\0<tag>&\1world", unesc)
    end)

  end)



  describe("xml escape/unescape roundtrip", function()

    it("roundtrips mixed content", function()
      -- Original string uses decimal escapes: \0=NUL, \1=SOH (Lua 5.1 compatible)
      local original = "hello\0<tag>&\1world"
      local escaped = xml.xml_escape(original)
      assert.same("hello\\x00&lt;tag&gt;&amp;\\x01world", escaped)
      local unescaped = xml.xml_unescape(escaped)
      assert.same(original, unescaped)
    end)


    it("roundtrips binary protocol packet", function()
      local STX = string.char(0x02)
      local ETX = string.char(0x03)
      local original = STX .. string.char(0x05) .. "Hello" .. ETX .. string.char(0xFF)

      local escaped = xml.xml_escape(original)
      local unescaped = xml.xml_unescape(escaped)
      assert.same(original, unescaped)
    end)


    it("roundtrips all control characters", function()
      -- Generate all control characters (excluding tab, LF, CR)
      local control_chars = {}
      for i = 0, 31 do
        if i ~= 9 and i ~= 10 and i ~= 13 then
          table.insert(control_chars, string.char(i))
        end
      end
      table.insert(control_chars, string.char(127))  -- DEL
      local original = table.concat(control_chars)

      local escaped = xml.xml_escape(original)
      local unescaped = xml.xml_unescape(escaped)
      assert.same(original, unescaped)
    end)


    it("roundtrips in XML document context", function()
      -- escape -> serialize -> parse -> unescape
      local original_text = "data\x00with\x01binary<>&"
      local doc = xml.new("test")
      doc:text(original_text)

      local xml_string = doc:tostring()
      local escaped_text = xml_string:match("<test>(.-)</test>")
      local recovered_text = xml.xml_unescape(escaped_text)
      assert.same(original_text, recovered_text)
    end)

  end)



  describe("get_text()", function()

    it("returns all text concatenated", function()
      local doc = xml.new("main")
      doc:text("one")
      doc:add_child(xml.elem "two")
      doc:text("three")

      assert.same("onethree", doc:get_text())
    end)


    it("returns empty string if no text", function()
      local doc = xml.new("main")
      doc:add_child(xml.elem "two")

      assert.same("", doc:get_text())
    end)

  end)



  describe("clone()", function()

    it("clones a document", function()
      local doc1 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
      })

      local doc2 = xml.clone(doc1)
      assert.are.same(doc1:tostring(), doc2:tostring())
      assert.not_equal(doc1, doc2)
      for i, elem1 in ipairs(doc1) do
        assert.are.same(tostring(elem1), tostring(doc2[i]))
        if type(elem1) == "table" then
          assert.not_equal(elem1, doc2[i])
        end
      end
    end)


    it("calls substitution callback and updates", function()
      local doc1 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
      })

      local repl = {
        ["*TAG"] = {
          main = "top",
          this = "that",
          is = "was",
          a = "a",
          b = "b",
          nice = "bad",
        },
        ["*TEXT"] = {
          ["this content"] = "that content",
        },
        hello = {
          world = "universe",
        },
      }
      local subst = function(object, kind, parent)
        if repl[kind] then
          if repl[kind][object] then
            return repl[kind][object]
          else
            error(("object '%s' of kind '%s' not found"):format(object,kind))
          end
        else
          error(("kind '%s' not found"):format(kind))
        end
      end

      local doc2 = xml.clone(doc1, subst)
      assert.equal("<top hello='universe'><that>that content</that><was><a/><b/></was><bad/></top>", doc2:tostring())
    end)


    it("clones text nodes", function()
      assert.equal("hello", xml.clone("hello"))
    end)


    it("errors on recursion", function()
      local doc = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        "some",
        xml.elem "is",
        "text",
        xml.elem "nice",
      })

      doc[#doc+1] = doc -- add recursion

      assert.has.error(function()
        xml.clone(doc)
      end, "recursion detected")
    end)

  end)



  describe("compare()", function()

    it("returns true on equal docs", function()
      local doc1 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
      })

      local doc2 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
      })

      local ok, err = xml.compare(doc1, doc2)
      assert.is_nil(err)
      assert.is_true(ok)
    end)


    it("compares types", function()
      local ok, err = xml.compare(nil, true)
      assert.equal("type mismatch", err)
      assert.is_false(ok)

      local ok, err = xml.compare("true", true)
      assert.equal("type mismatch", err)
      assert.is_false(ok)

      local ok, err = xml.compare(true, true)
      assert.equal("not a document", err)
      assert.is_false(ok)

      local ok, err = xml.compare("text", "text")
      assert.is_nil(err)
      assert.is_true(ok)

      local ok, err = xml.compare("text1", "text2")
      assert.equal("text text1 ~= text text2", err)
      assert.is_false(ok)
    end)


    it("compares element size (array part)", function()
      local doc1 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
      })

      local doc2 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
        "plain text",
      })

      local ok, err = xml.compare(doc1, doc2)
      assert.equal("size 3 ~= size 4 for tag main", err)
      assert.is_false(ok)
    end)


    it("compares children", function()
      local doc1 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
      })

      local doc2 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "c"
        }),
        xml.elem "nice",
      })

      local ok, err = xml.compare(doc1, doc2)
      assert.equal("tag  b ~= tag c", err)
      assert.is_false(ok)
    end)


    it("compares attributes", function()
      local doc1 = xml.new("main", {
        hello = "world",
        goodbye = "universe"
      })

      local ok, err = xml.compare(doc1, xml.new("main", {
        hello = "world",
        goodbye = "universe"
      }))
      assert.equal(nil, err)
      assert.is_true(ok)

      local ok, err = xml.compare(doc1, xml.new("main", {
        -- hello = "world",  -- one less attribute
        goodbye = "universe"
      }))
      assert.equal("mismatch attrib", err)
      assert.is_false(ok)

      local ok, err = xml.compare(doc1, xml.new("main", {
        hello = "world",
        goodbye = "universe",
        one = "more", -- one more attribute
      }))
      assert.equal("mismatch attrib", err)
      assert.is_false(ok)
    end)


    it("compares attributes order", function()
      local doc1 = xml.new("main", {
        [1] = "hello",
        [2] = "goodbye",
        hello = "world",
        goodbye = "universe"
      })

      local ok, err = xml.compare(doc1, xml.new("main", {
        -- no order, this compares ok
        hello = "world",
        goodbye = "universe"
      }))
      assert.equal(nil, err)
      assert.is_true(ok)

      local ok, err = xml.compare(doc1, xml.new("main", {
        [2] = "hello",  -- order reversed, this should fail
        [1] = "goodbye",
        hello = "world",
        goodbye = "universe"
      }))
      assert.equal("mismatch attrib order", err)
      assert.is_false(ok)
    end)


    it("handles recursion", function()
      local doc1 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
      })

      local doc2 = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        xml.elem("is", {
          xml.elem "a",
          xml.elem "b"
        }),
        xml.elem "nice",
      })

      doc1[#doc1 + 1] = doc1  -- add recursion
      doc2[#doc2 + 1] = xml.elem "main"  -- add tag by same name

      local ok, err = xml.compare(doc1, doc2)
      assert.equal("recursive document", err)
      assert.is_false(ok)
    end)

  end)



  describe("walk()", function()

    it("calls on all tags", function()
      local doc = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        "some",
        xml.elem "is",
        "text",
        xml.elem "nice",
      })

      assert.equal("<main hello='world'><this>this content</this>some<is/>text<nice/></main>", doc:tostring())

      local list = {}
      xml.walk(doc, nil, function(tag_name, node)
        list[#list+1] = assert(tag_name)
      end)
      assert.same({"main", "this", "is", "nice"}, list)

      -- now depth_first
      local list = {}
      xml.walk(doc, true, function(tag_name, node)
        list[#list+1] = assert(tag_name)
      end)
      assert.same({"this", "is", "nice", "main"}, list)
    end)


    it("errors on recursion", function()
      local doc = xml.elem("main", {
        hello = "world",
        xml.elem("this", "this content"),
        "some",
        xml.elem "is",
        "text",
        xml.elem "nice",
      })

      doc[#doc+1] = doc -- add recursion

      assert.has.error(function()
        xml.walk(doc, nil, function() end)
      end, "recursion detected")
    end)

  end)



  describe("parsehtml()", function()

    it("accepts unquoted attributes, uppercase and self-closing tags", function()
      local doc = xml.parsehtml [[
<BODY a=1>
Hello dolly<br>
HTML is <b>slack</b><br>
</BODY>
]]
      assert.equal([[
<body a='1'>
Hello dolly<br/>
HTML is <b>slack</b><br/></body>]], xml.tostring(doc))
    end)


    it("skips doctype and comments", function()
      local doc = xml.parsehtml [[
<!DOCTYPE html>
<html lang=en>
<head><!--head man-->
</head>
<body>
</body>
</html>
]]
      assert.equal("<html lang='en'><head/><body/></html>", xml.tostring(doc))
    end)


    it("parses scripts containing '<'", function()
      -- note that HTML mode currently barfs if there isn't whitespace around things
      -- like '<' and '>' in scripts.
      local doc = xml.parsehtml [[
<html>
<head>
<script>function less(a,b) { return a < b; }</script>
</head>
<body>
<h2>hello dammit</h2>
</body>
</html>
]]
      local script = doc:get_elements_with_name 'script'
      assert.equal('function less(a,b) { return a < b; }', script[1]:get_text())
    end)

  end)



  describe("basic_parse()", function()

    pending("to be deprecated...", function()
      -- TODO: implement
    end)

  end)



  describe("match()", function()

    it("captures named values", function()
      local d = parse(JOBURG_XML)
      local res = d:match [[
  <weather>
    <current_conditions>
      <condition data='$condition'/>
      <temp_c data='$temp'/>
    </current_conditions>
  </weather>
]]
      assert.same({
        condition = "Clear",
        temp = "24",
      }, res)
    end)


    it("captures repeated elements as a list", function()
      local d = parse(JOBURG_XML)
      local res = d:match [[
  <weather>
    {{<forecast_conditions>
      <day_of_week data='$day'/>
      <low data='$low'/>
      <high data='$high'/>
      <condition data='$condition'/>
    </forecast_conditions>}}
  </weather>
]]
      assert.same({
        { low = "60", high = "89", day = "Sat", condition = "Clear" },
        { low = "53", high = "86", day = "Sun", condition = "Clear" },
        { low = "57", high = "87", day = "Mon", condition = "Clear" },
        { low = "60", high = "84", day = "Tue", condition = "Clear" },
      }, res)
    end)


    it("captures wildcard tag names by name", function()
      -- can match against wildcard tag names (end with -)
      local d = assert(parse(CONFIG_XML))
      local res = d:match [[
<config>
    {{<key->$value</key->}}
</config>
]]
      assert.same({
        {key="alpha", value = "1.3"},
        {key="beta", value = "10"},
        {key="name",value = "bozo"},
      }, res)
    end)


    it("captures wildcard tag names by numerical index", function()
      local d = assert(parse(CONFIG_XML))
      local res = d:match [[
<config>
    {{<1->$2</1->}}
</config>
]]
      assert.same({
        {"alpha","1.3"},
        {"beta","10"},
        {"name","bozo"},
      }, res)
    end)


    it("uses '_' as the key of the captured table", function()
      local d = assert(parse(CONFIG_XML))
      local res = d:match [[
<config>
    {{<_->$1</_->}}
</config>
]]
      assert.same({
        alpha = {"1.3"},
        beta = {"10"},
        name = {"bozo"},
      }, res)
    end)


    it("collapses a capture at index 0 to its value", function()
      local d = assert(parse(CONFIG_XML))
      local res = d:match [[
<config>
    {{<_->$0</_->}}
</config>
]]
      assert.same({
        alpha = "1.3",
        name = "bozo",
        beta = "10"
      }, res)
    end)


    it("captures attributes of wildcard tags", function()
      local d = assert(parse(CONFIG_TYPED_XML))
      local res = d:match [[
<config>
    {{<_- type='$1'>$2</_->}}
</config>
]]
      assert.same({
        alpha = {"number","1.3"},
        beta = {"number","10"},
        name = {"string","bozo"},
      }, res)
    end)


    it("captures attributes as key and value", function()
      local d = assert(parse(IMAGEMAGICK_XML))
      local res = d:match [[
<configuremap>
   {{<configure name="$_" value="$0"/>}}
</configuremap>
]]
      assert.same({
        HOST = "windows-unknown-linux-gnu",
        COPYRIGHT = "Copyright (C) 1999-2009 ImageMagick Studio LLC",
        NAME = "ImageMagick",
        LIB_VERSION = "0x651",
        VERSION = "6.5.1",
        RELEASE_DATE = "2009-05-01",
        WEBSITE = "http://www.imagemagick.org",
        LIB_VERSION_NUMBER = "6,5,1,3",
        CC = "vs7",
        DELEGATES = "bzlib freetype jpeg jp2 lcms png tiff x11 xml wmf zlib"
      }, res)
    end)


    it("captures nested repetitions", function()
      local d = parse(SERVICEPROVIDERS_XML)
      local res = d:match [[
    <serviceproviders>
    {{<country code="$_">
        {{<provider>
            <name>$0</name>
        </provider>}}
    </country>}}
    </serviceproviders>
]]
      assert.same({
        za = {
          "Cell-c",
          "MTN",
          "Vodacom",
          "Virgin Mobile"
        }
      }, res)
    end)


    it("captures values from the first matching nested path", function()
      local d = parse(SERVICEPROVIDERS_XML)
      local res = d:match [[
<serviceproviders>
 <country code="$country">
   <provider>
     <name>$name</name>
     <gsm>
      <apn value="$apn">
         <dns>196.43.46.190</dns>
      </apn>
     </gsm>
   </provider>
 </country>
</serviceproviders>
]]
      assert.same({
        name = "Vodacom",
        country = "za",
        apn = "internet"
      }, res)
    end)


    it("captures empty element text as an empty string", function()
      local d = parse(PARAMS_XML)
      local res = d:match [[
<params>
{{<param>
    <name>$_</name>
    <value>$0</value>
</param>}}
</params>
]]
      assert.same({XXX = '', YYY = '1'}, res)
    end)

  end)

end)

