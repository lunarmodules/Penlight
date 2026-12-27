
-- conditional it/pending blocks per platform
local function nix_it(desc, ...)
  if package.config:sub(1,1) == "\\" then
    pending("Skip test on Windows: " .. desc, ...)
  else
    it(desc, ...)
  end
end
local function win_it(desc, ...)
  if package.config:sub(1,1) == "\\" then
    it(desc, ...)
  else
    pending("Skip test on Unix: " .. desc, ...)
  end
end

-- convert backslashes to forward slashes
local function slash(p)
  return (p:gsub('\\', '/'))
end



describe("pl.path", function()

  local path
  local mock_envs
  local old_get_env

  before_each(function()
    mock_envs = {}
    old_get_env = os.getenv
    os.getenv = function(name)      -- luacheck: ignore
      return mock_envs[name]
    end
    package.loaded["pl.path"] = nil
    path = require "pl.path"
  end)


  after_each(function()
    package.loaded["pl.path"] = nil
    os.getenv = old_get_env         -- luacheck: ignore
  end)



  describe("expanduser()", function()

    it("should expand ~ to the user's home directory", function()
      mock_envs = {
        HOME = "/home/user",
      }
      assert.equal("/home/user/file", path.expanduser("~/file"))
    end)


    it("should expand ~ on its own", function()
      mock_envs = {
        HOME = "/home/user",
      }
      assert.equal("/home/user", path.expanduser("~"))
    end)


    it("should not expand ~ that starts a name, such as ~otheruser", function()
      mock_envs = {
        HOME = "/home/user",
      }
      assert.equal("~otheruser/file", path.expanduser("~otheruser/file"))
      assert.equal("~file", path.expanduser("~file"))
    end)


    nix_it("returns an error if expansion fails: HOME not set", function()
      mock_envs = {}
      assert.same(
        { nil, "failed to expand '~' (HOME not set)" },
        { path.expanduser("~/file")}
      )
    end)


    win_it("returns an error if expansion fails: all Windows vars", function()
      mock_envs = {}
      assert.same(
        { nil, "failed to expand '~' (HOME, USERPROFILE, and HOMEDRIVE and/or HOMEPATH not set)" },
        { path.expanduser("~/file")}
      )
    end)


    win_it("HOME is first in line", function()
      mock_envs = {
        HOME = "\\home\\user1",
        USERPROFILE = "\\home\\user2",
        HOMEDRIVE = "C:",
        HOMEPATH = "\\home\\user3",
      }
      assert.equal("\\home\\user1\\file", path.expanduser("~\\file"))
    end)


    win_it("USERPROFILE is second in line", function()
      mock_envs = {
        --HOME = "\\home\\user1",
        USERPROFILE = "\\home\\user2",
        HOMEDRIVE = "C:",
        HOMEPATH = "\\home\\user3",
      }
      assert.equal("\\home\\user2\\file", path.expanduser("~\\file"))
    end)


    win_it("HOMEDRIVE/PATH is third in line", function()
      mock_envs = {
        -- HOME = "\\home\\user1",
        -- USERPROFILE = "\\home\\user2",
        HOMEDRIVE = "C:",
        HOMEPATH = "\\home\\user3",
      }
      assert.equal("C:\\home\\user3\\file", path.expanduser("~\\file"))
    end)

  end)



  describe("currentdir()", function()

    local cwd

    before_each(function()
      cwd = path.currentdir()
    end)


    after_each(function()
      path.chdir(cwd)
    end)



    it("returns the directory set by chdir()", function()
      path.chdir("docs")
      assert.equal(cwd .. path.sep .. "docs", path.currentdir())
      path.chdir("..")
      assert.equal(cwd, path.currentdir())
    end)

  end)



  describe("isdir()", function()

    it("returns true for a directory", function()
      assert.is_true(path.isdir("docs"))
      assert.is_true(path.isdir("docs/"))
      assert.is_true(path.isdir(path.currentdir()))
    end)


    it("returns false for a file", function()
      assert.is_false(path.isdir("docs/index.html"))
    end)


    it("returns true for a drive root only on Windows", function()
      assert.equal(path.is_windows, path.isdir("c:\\"))
      assert.equal(path.is_windows, path.isdir("c:/"))
    end)

  end)



  describe("isfile()", function()

    it("returns false for a directory", function()
      assert.is_false(path.isfile("docs"))
    end)


    it("returns true for a file", function()
      assert.is_true(path.isfile("docs/index.html"))
    end)

  end)



  describe("exists()", function()

    it("returns the path if it exists", function()
      assert.equal("docs", path.exists("docs"))
      assert.equal("docs/index.html", path.exists("docs/index.html"))
    end)

  end)



  describe("splitpath()", function()

    it("splits a path into directory and file name", function()
      assert.same({ "some/dir", "myfile.txt" }, { path.splitpath("some/dir/myfile.txt") })
      assert.same({ "some/dir", "" }, { path.splitpath("some/dir/") })
      assert.same({ "", "some_dir" }, { path.splitpath("some_dir") })
    end)

  end)



  describe("splitext()", function()

    it("splits a path into root and extension", function()
      assert.same({ "/bonzo/dog_stuff/cat", ".txt" }, { path.splitext("/bonzo/dog_stuff/cat.txt") })
      assert.same({ "cat", ".txt" }, { path.splitext("cat.txt") })
      assert.same({ "cat", "" }, { path.splitext("cat") })
      assert.same({ "", ".txt" }, { path.splitext(".txt") })
      assert.same({ "", "" }, { path.splitext("") })
    end)


    it("splits the file name returned by splitpath()", function()
      local function testpath(pth, p1, p2, p3)
        local dir, rest = path.splitpath(pth)
        local name, ext = path.splitext(rest)
        assert.equal(p1, dir)
        assert.equal(p2, name)
        assert.equal(p3, ext)
      end

      testpath([[/bonzo/dog_stuff/cat.txt]], [[/bonzo/dog_stuff]], 'cat', '.txt')
      testpath([[/bonzo/dog/cat/fred.stuff]], '/bonzo/dog/cat', 'fred', '.stuff')
      testpath([[../../alice/jones]], '../../alice', 'jones', '')
      testpath([[alice]], '', 'alice', '')
      testpath([[/path-to/dog/]], [[/path-to/dog]], '', '')
    end)

  end)



  describe("abspath()", function()

    local cwd

    before_each(function()
      cwd = path.currentdir()
    end)



    it("makes a relative path absolute", function()
      local rel = path.abspath("docs")
      assert.is_true(path.isabs(rel))
      assert.equal("/docs", slash(rel):sub(-#"/docs"))
    end)


    it("returns an absolute path unchanged", function()
      assert.equal(slash(cwd), slash(path.abspath(cwd)))
    end)


    it("resolves '.' to the current directory", function()
      assert.equal(slash(cwd), slash(path.abspath(".")))
    end)


    it("resolves '..' to an absolute path", function()
      assert.is_true(path.isabs(path.abspath("..")))
    end)


    it("honours an explicit pwd", function()
      local with_pwd = path.abspath("test.txt", cwd)
      assert.is_true(path.isabs(with_pwd))
      assert.equal(slash(path.join(cwd, "test.txt")), slash(with_pwd))
    end)

  end)



  describe("isabs()", function()

    it("detects absolute paths", function()
      assert.is_true(path.isabs("/hello/path"))
      assert.is_false(path.isabs("hello/path"))
      assert.is_false(path.isabs("./hello/path"))
      assert.is_false(path.isabs("../hello/path"))
    end)


    win_it("detects absolute paths with a drive letter", function()
      assert.is_true(path.isabs("c:/"))
      assert.is_true(path.isabs("c:/hello/path"))
      assert.is_false(path.isabs("c:"))
      assert.is_false(path.isabs("c:hello/path"))
      assert.is_false(path.isabs("c:./hello/path"))
      assert.is_false(path.isabs("c:../hello/path"))
    end)

  end)



  describe("join()", function()

    it("joins path elements with the separator", function()
      local sep = path.sep
      assert.equal("somepath" .. sep .. ".", path.join("somepath", "."))
      assert.equal("." .. sep .. "readme.txt", path.join(".", "readme.txt"))
      assert.equal("/a_dir" .. sep .. "abs_path/", path.join("/a_dir", "abs_path/"))
      assert.equal("first" .. sep .. "second" .. sep .. "third", path.join("first", "second", "third"))
    end)


    it("restarts at an absolute path", function()
      assert.equal("/abs_path/", path.join("a_dir", "/abs_path/"))
      assert.equal("/abs_path2/", path.join("a_dir", "/abs_path/", "/abs_path2/"))
      assert.equal("/abs_path/not_abs_path2/", path.join("a_dir", "/abs_path/", "not_abs_path2/"))
      assert.equal("/abs_path3/not_abs_path4/", path.join("a_dir", "/abs_path/", "not_abs_path2/", "/abs_path3/", "not_abs_path4/"))
    end)


    it("handles empty elements", function()
      local sep = path.sep
      assert.equal("first" .. sep .. "second" .. sep, path.join("first", "second", ""))
      assert.equal("first" .. sep .. "third", path.join("first", "", "third"))
      assert.equal("second" .. sep .. "third", path.join("", "second", "third"))
      assert.equal("", path.join("", ""))
    end)

  end)



  describe("normcase()", function()

    nix_it("returns the path unchanged", function()
      assert.equal('/Hello/wORLD', path.normcase('/Hello/wORLD'))
    end)


    win_it("lowercases the path and uses backslashes", function()
      assert.equal('c:\\hello\\world', path.normcase('c:\\hello\\world'))
      assert.equal('c:\\hello\\world', path.normcase('C:\\Hello\\wORLD'))
      assert.equal('c:\\hello\\world', path.normcase('c:/hello/world'))
    end)

  end)



  describe("normpath()", function()

    local function testnorm(p1, p2)
      assert.equal(p2, (path.normpath(p1):gsub('\\', '/')))
    end



    it("collapses redundant separators and up-level references", function()
      local p = path.normpath('/a/b')
      assert.equal(p, path.normpath('/a/fred/../b'))
      assert.equal(p, path.normpath('/a//b'))
      assert.equal(path.normpath('1/3/5'), path.normpath('1/2/../3/4/../5'))
      assert.equal(path.normpath('1/3/HELLO'), path.normpath('1/hello/../3/hello/../HELLO'))
    end)


    it("normalizes relative paths", function()
      testnorm('a/b/..', 'a')
      testnorm('a/b/../..', '.')
      testnorm('a/b/../c/../../d', 'd')
      testnorm('a/.', 'a')
      testnorm('a/./', 'a')
      testnorm('a/b/.././..', '.')
      testnorm('../../a/b', '../../a/b')
      testnorm('../../a/b/../../', '../..')
      testnorm('../../a/b/../c', '../../a/c')
      testnorm('./../../a/b/../c', '../../a/c')
      testnorm('a/..b', 'a/..b')
      testnorm('./a', 'a')
      testnorm('a/.', 'a')
      testnorm('a/', 'a')
      testnorm('/a', '/a')
      testnorm('', ".")
    end)


    nix_it("keeps exactly two leading slashes", function()
      testnorm('//a', '//a')
      testnorm('///a', '/a')
    end)


    win_it("normalizes drive letter and UNC paths", function()
      testnorm('C://a', 'C:/a')
      testnorm('C:/../a', 'C:/../a')
      assert.equal(path.normpath('/a/b'), path.normpath([[\a\.\b]]))
      assert.equal([[\\dog]], path.normpath([[\\bonzo\..\dog]]))
      assert.equal([[\\?\c:\bonzo\dog]], path.normpath([[\\?\c:\bonzo\dog\.\]]))
    end)

  end)



  describe("relpath()", function()

    local function try(p, r)
      assert.equal(r, slash(path.relpath(p, '/a/B/c')))
    end



    it("returns a path relative to the start path", function()
      try('/a/B/c/one.lua', 'one.lua')
      try('/a/B/c/bonZO/two.lua', 'bonZO/two.lua')
      try('/a/B/three.lua', '../three.lua')
      try('/a/four.lua', '../../four.lua')
    end)


    it("returns a relative path unchanged", function()
      try('one.lua', 'one.lua')
      try('../two.lua', '../two.lua')
    end)

  end)



  describe("common_prefix()", function()

    it("returns the common directory of two paths", function()
      assert.equal("../anything", slash(path.common_prefix("../anything", "../anything/goes")))
      assert.equal("../anything", slash(path.common_prefix("../anything/goes", "../anything")))
      assert.equal("../anything", slash(path.common_prefix("../anything/goes", "../anything/goes")))
      assert.equal("../anything", slash(path.common_prefix("../anything/", "../anything/")))
      assert.equal("..", slash(path.common_prefix("../anything", "../anything")))
      assert.equal("/hello/world", slash(path.common_prefix("/hello/world", "/hello/world/filename.doc")))
      assert.equal("/hello", slash(path.common_prefix("/hello/filename.doc", "/hello/filename.doc")))
    end)


    win_it("normalizes separators and keeps the original casing", function()
      assert.equal("c:\\hey", path.common_prefix("c:\\hey\\there", "c:\\hey"))
      assert.equal("c:\\hEy", path.common_prefix("c:/HEy/there", "c:/hEy"))
    end)

  end)

end)

