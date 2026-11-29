describe("pl.dir", function()

  local dir, file, path, lfs
  local normpath
  local cwd
  local temps     -- temporary paths to remove after each test

  -- returns a new temporary name, removed again after the test
  local function tmpname(suffix)
    local name = path.tmpname()
    temps[#temps + 1] = name
    if suffix then
      name = name .. suffix
      temps[#temps + 1] = name
    end
    return name
  end

  -- returns true if `name` is in the list `names`
  local function contains(names, name)
    for _, n in ipairs(names) do
      if n == name then
        return true
      end
    end
    return false
  end

  setup(function()
    dir = require("pl.dir")
    file = require("pl.file")
    path = require("pl.path")
    lfs = require("lfs")
    normpath = path.normpath
  end)


  before_each(function()
    cwd = lfs.currentdir()
    temps = {}
  end)


  after_each(function()
    lfs.chdir(cwd)
    for i = #temps, 1, -1 do
      local name = temps[i]
      if lfs.symlinkattributes(name, "mode") then
        if path.isdir(name) and not path.islink(name) then
          assert(dir.rmtree(name))
        else
          os.remove(name)
        end
      end
    end
  end)



  describe("fnmatch()", function()

    it("matches '*' against any sequence of characters", function()
      assert.is_true(dir.fnmatch("foobar", "foo*bar"))
      assert.is_false(dir.fnmatch("afoobar", "foo*bar"))
      assert.is_false(dir.fnmatch("foobars", "foo*bar"))
      assert.is_true(dir.fnmatch("foonbar", "foo*bar"))
      assert.is_true(dir.fnmatch("foo'n'bar", "foo*bar"))
    end)


    it("matches '?' against a single character", function()
      assert.is_true(dir.fnmatch("foonbar", "foo?bar"))
      assert.is_false(dir.fnmatch("foo'n'bar", "foo?bar"))
    end)


    it("ignores case only on Windows", function()
      assert.equal(path.is_windows, dir.fnmatch("foo", "FOO"))
      assert.equal(path.is_windows, dir.fnmatch("FOO", "foo"))
    end)

  end)



  describe("filter()", function()

    it("returns the names matching the pattern", function()
      local filtered = dir.filter({ "foobar", "afoobar", "foobars", "foonbar" }, "foo*bar")
      assert.same({ "foobar", "foonbar" }, filtered)
    end)

  end)



  describe("getfiles()", function()

    it("returns the files matching a mask", function()
      assert.same({ normpath "docs/ldoc_fixed.css" }, dir.getfiles(normpath "docs/", "*.css"))
    end)

  end)



  describe("getallfiles()", function()

    it("returns the files matching a mask recursively", function()
      assert.same({ normpath "docs/ldoc_fixed.css" }, dir.getallfiles(normpath "docs/", "*.css"))
    end)


    it("returns all files recursively", function()
      local files = dir.getallfiles(normpath "spec/fixtures/lua")
      table.sort(files)
      assert.same({
        normpath "spec/fixtures/lua/animal.lua",
        normpath "spec/fixtures/lua/bar.lua",
        normpath "spec/fixtures/lua/foo/args.lua",
        normpath "spec/fixtures/lua/mod52.lua",
        normpath "spec/fixtures/lua/mymod.lua",
      }, files)
    end)

  end)



  describe("movefile()", function()

    it("moves a file", function()
      local fileName = tmpname("Xx")
      assert(file.write(fileName, string.rep("poot ", 1000)))
      local newFileName = tmpname("Xx")

      local ok, msg = dir.movefile(fileName, newFileName)
      assert.is_true(ok, msg)
      assert.is_false(path.exists(fileName))
      assert.equal(newFileName, path.exists(newFileName))
      -- check the listing, to verify the casing
      assert.is_true(contains(dir.getfiles(path.dirname(newFileName)), newFileName),
        "file was not found in directory, check casing: " .. newFileName)
    end)


    it("fails if the source does not exist", function()
      local fileName = tmpname("Xx")
      assert(file.write(fileName, string.rep("poot ", 1000)))
      assert(dir.movefile(fileName, tmpname("Xx")))

      local ok = dir.movefile(fileName, tmpname())
      assert.is_false(ok)
    end)

  end)



  describe("copyfile()", function()

    it("copies a file", function()
      local fileName = tmpname()
      assert(file.write(fileName, string.rep("poot ", 1000)))
      local newFileName = tmpname("xX")

      local ok, msg = dir.copyfile(fileName, newFileName)
      assert.is_true(ok, msg)
      assert.equal(newFileName, path.exists(newFileName))
      -- check the listing, to verify the casing
      assert.is_true(contains(dir.getfiles(path.dirname(newFileName)), newFileName),
        "file was not found in directory, check casing: " .. newFileName)
    end)


    it("fails if the source does not exist", function()
      local ok = dir.copyfile("blub", "snortsh")
      assert.is_false(ok)
    end)

  end)



  describe("makepath()", function()

    it("creates all directories in a path", function()
      local dirName = tmpname("xX")
      local fullPath = dirName .. "/and/one/more"
      if path.is_windows then
        fullPath = fullPath:gsub("/", "\\")
      end

      local ok, msg = dir.makepath(fullPath)
      assert.is_true(ok, msg)
      assert.is_true(path.isdir(dirName))
      assert.is_true(path.isdir(fullPath))
      -- check the listing, to verify the casing
      assert.is_true(contains(dir.getdirectories(path.dirname(tmpname())), dirName),
        "dir was not found in directory, check casing: " .. dirName)
    end)

  end)



  describe("rmtree()", function()

    -- returns a new empty temporary directory
    local function tmpdir()
      local name = tmpname()
      os.remove(name)
      assert(dir.makepath(name))
      return name
    end



    it("does not follow a symlink", function()
      local dirName = tmpdir()
      local linkTarget = tmpdir()
      local linkSource = normpath(dirName .. "/link1")
      assert(lfs.link(linkTarget, linkSource, true))

      local ok, err = dir.rmtree(linkSource)
      assert.is_false(ok)
      assert.equal("will not follow symlink", err)
    end)


    it("removes a tree without following symlinks in it", function()
      local dirName = tmpdir()
      assert(file.write(normpath(dirName .. "/file_base.txt"), "hello world"))
      assert(dir.makepath(normpath(dirName .. "/sub1")))
      assert(file.write(normpath(dirName .. "/sub1/file_sub1.txt"), "hello world"))
      assert(dir.makepath(normpath(dirName .. "/sub2")))
      assert(file.write(normpath(dirName .. "/sub2/file_sub2.txt"), "hello world"))

      local linkTarget = tmpdir()
      local linkFile = normpath(linkTarget .. "/file.txt")
      assert(file.write(linkFile, "hello world"))
      assert(lfs.link(linkTarget, normpath(dirName .. "/link1"), true))

      local ok, err = dir.rmtree(dirName)
      assert.is_nil(err)
      assert.is_true(ok)
      assert.is_false(path.exists(dirName))  -- tree is gone, including symlink
      assert.truthy(path.exists(linkFile), "expected linked-to file to still exist")
    end)


    it("does not delete subdirectories inside a symlink target", function()
      local dirName = tmpdir()
      local linkTarget = tmpdir()
      local targetFile = normpath(linkTarget .. "/top_file.txt")
      assert(file.write(targetFile, "hello world"))
      local targetSubDir = normpath(linkTarget .. "/subdir")
      assert(dir.makepath(targetSubDir))
      local targetSubFile = normpath(targetSubDir .. "/sub_file.txt")
      assert(file.write(targetSubFile, "hello world"))
      assert(lfs.link(linkTarget, normpath(dirName .. "/link1"), true))

      local ok, err = dir.rmtree(dirName)
      assert.is_true(ok)
      assert.is_nil(err)
      assert.truthy(path.exists(targetFile), "expected linked-to top file to still exist")
      assert.truthy(path.exists(targetSubDir), "expected linked-to subdir to still exist")
      assert.truthy(path.exists(targetSubFile), "expected linked-to subdir file to still exist")
    end)

  end)



  describe("dirtree()", function()

    it("does not loop on a symlink to an ancestor, but follows other symlinks", function()
      local dirName = tmpname()
      os.remove(dirName)
      local other = tmpname()
      os.remove(other)
      assert(dir.makepath(normpath(dirName .. "/sub")))
      assert(dir.makepath(other))
      assert(file.write(normpath(dirName .. "/top.txt"), "hello world"))
      assert(file.write(normpath(other .. "/inside.txt"), "hello world"))
      assert(lfs.link(dirName, normpath(dirName .. "/sub/loop"), true))
      assert(lfs.link(other, normpath(dirName .. "/elsewhere"), true))

      local seen, count = {}, 0
      for entry in dir.dirtree(dirName) do
        count = count + 1
        assert(count <= 20, "dir.dirtree did not terminate; it followed a symlink cycle")
        seen[entry] = true
      end

      -- the cycle is cut: the ancestor link is reported but not descended into
      assert.is_true(seen[normpath(dirName .. "/sub/loop")], "the ancestor symlink should still be listed")
      assert.is_nil(seen[normpath(dirName .. "/sub/loop/sub")], "dirtree descended into the cycle")
      -- a symlink that is not an ancestor is still traversed
      assert.is_true(seen[normpath(dirName .. "/elsewhere/inside.txt")],
        "dirtree stopped descending into a symlink that points outside the tree")
    end)


    it("detects cycles correctly for a relative root", function()
      -- a link to a directory holding a link of the same name is not a cycle,
      -- and a link to an ancestor of the current directory is one
      local base = tmpname()
      os.remove(base)
      local target, leaf = normpath(base .. "/target"), normpath(base .. "/leaf")
      local tree = normpath(base .. "/work/tree")
      assert(dir.makepath(target))
      assert(dir.makepath(leaf))
      assert(dir.makepath(normpath(tree .. "/sub")))
      assert(file.write(normpath(leaf .. "/leaf.txt"), "hello world"))
      assert(file.write(normpath(base .. "/outside.txt"), "hello world"))
      assert(lfs.link(target, normpath(tree .. "/alias"), true))
      assert(lfs.link(leaf, normpath(target .. "/alias"), true))
      assert(lfs.link(base, normpath(tree .. "/sub/back"), true))

      assert(lfs.chdir(normpath(base .. "/work")))
      local files = {}
      for _, f in ipairs(dir.getallfiles("tree")) do
        files[f] = true
      end
      assert(lfs.chdir(cwd))

      assert.is_true(files[normpath("tree/alias/alias/leaf.txt")], "a link was taken for a cycle")
      assert.is_nil(files[normpath("tree/sub/back/outside.txt")], "dirtree descended into an ancestor")
    end)

  end)



  describe("with unreadable directories", function()

    -- path.dir is mocked to simulate unreadable directories, so this works
    -- regardless of the user (root ignores permission bits)
    local mdir      -- pl.dir instance using the mocked path.dir
    local denied, listings, iterator_error
    local root, blocked, branch, deep, sibling
    local topfile, nestedfile, siblingfile, otherfile

    -- returns all {entry, isdir} pairs returned by mdir.dirtree()
    local function entries(d)
      local result = {}
      for entry, mode in mdir.dirtree(d) do
        result[#result + 1] = { entry, mode }
      end
      return result
    end

    setup(function()
      local original_dir = path.dir
      local loaded_dir = package.loaded["pl.dir"]
      -- install before pl.dir captures path.dir in its local ldir alias
      path.dir = function(d)
        if denied[d] then
          error("cannot open " .. d .. ": Permission denied", 0)
        end
        if iterator_error[d] then
          return function() error(iterator_error[d], 0) end
        end
        if listings[d] then
          local i = 0
          return function()
            i = i + 1
            return listings[d][i]
          end
        end
        return original_dir(d)
      end
      package.loaded["pl.dir"] = nil
      mdir = require("pl.dir")
      path.dir = original_dir
      package.loaded["pl.dir"] = loaded_dir

      local temporary = path.tmpname()
      file.delete(temporary)
      root = temporary .. "-dirtree"
      blocked = path.join(root, "blocked")
      branch = path.join(root, "branch")
      deep = path.join(branch, "blocked")
      sibling = path.join(root, "sibling")
      topfile = path.join(root, "top.txt")
      nestedfile = path.join(branch, "nested.txt")
      siblingfile = path.join(sibling, "last.txt")
      otherfile = path.join(sibling, "other.lua")
      assert(dir.makepath(blocked))
      assert(dir.makepath(deep))
      assert(dir.makepath(sibling))
      assert(file.write(topfile, "top"))
      assert(file.write(nestedfile, "nested"))
      assert(file.write(siblingfile, "sibling"))
      assert(file.write(otherfile, "other"))
    end)


    teardown(function()
      assert(dir.rmtree(root))
    end)


    before_each(function()
      -- fixed order verifies that traversal resumes after failures at two depths
      listings = {
        [root] = { ".", "..", "blocked", "branch", "sibling", "top.txt" },
        [branch] = { ".", "..", "blocked", "nested.txt" },
        [sibling] = { ".", "..", "last.txt", "other.lua" },
      }
      denied = { [blocked] = true, [deep] = true }
      iterator_error = {}
    end)



    describe("dirtree()", function()

      it("skips unreadable directories and resumes traversal", function()
        assert.same({
          { blocked, true }, { branch, true }, { deep, true }, { nestedfile, false },
          { sibling, true }, { siblingfile, false }, { otherfile, false }, { topfile, false },
        }, entries(root))
      end)


      it("returns nothing for an unreadable root", function()
        denied[root] = true
        assert.same({}, entries(root))
        assert.same({}, entries(root .. path.sep))
      end)


      it("returns nothing for an empty directory", function()
        denied[blocked] = nil
        listings[blocked] = {}
        assert.same({}, entries(blocked))
      end)


      it("propagates iterator errors", function()
        -- only opening a directory is protected; iterator/programmer errors escape
        local sentinel = {}
        iterator_error[branch] = sentinel
        local ok, err = pcall(entries, root)
        assert.is_false(ok)
        assert.equal(sentinel, err)
      end)


      it("errors on invalid arguments", function()
        assert.is_false((pcall(mdir.dirtree, "")))
        assert.is_false((pcall(mdir.dirtree)))
        assert.is_false((pcall(mdir.dirtree, {})))
      end)

    end)



    describe("getallfiles()", function()

      it("skips unreadable directories", function()
        assert.same({ nestedfile, siblingfile, otherfile, topfile }, mdir.getallfiles(root))
        assert.same({ nestedfile, siblingfile, topfile }, mdir.getallfiles(root, "*.txt"))
        assert.same({ otherfile }, mdir.getallfiles(root, "*.lua"))
        assert.equal(require("pl.List"), getmetatable(mdir.getallfiles(root)))
      end)


      it("returns an empty List for an unreadable root", function()
        denied[root] = true
        local files = mdir.getallfiles(root)
        assert.same({}, files)
        assert.equal(require("pl.List"), getmetatable(files))
      end)


      it("returns an empty list for an empty directory", function()
        denied[blocked] = nil
        listings[blocked] = {}
        assert.same({}, mdir.getallfiles(blocked))
      end)


      it("propagates iterator errors", function()
        local sentinel = {}
        iterator_error[branch] = sentinel
        local ok, err = pcall(mdir.getallfiles, root)
        assert.is_false(ok)
        assert.equal(sentinel, err)
      end)


      it("errors on invalid arguments", function()
        assert.is_false((pcall(mdir.getallfiles, topfile)))
        assert.is_false((pcall(mdir.getallfiles, root .. "-missing")))
        assert.is_false((pcall(mdir.getallfiles, root, {})))
      end)

    end)

  end)

end)
