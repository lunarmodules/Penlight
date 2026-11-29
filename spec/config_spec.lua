local config = require "pl.config"
local stringio = require "pl.stringio"

local function read_string(str, cfg)
  local f = stringio.open(str)
  local c = config.read(f, cfg)
  f:close()
  return c
end

local function smart(str)
  return config.read(stringio.open(str), {smart=true})
end

-- /proc/XXXX/status
local PROC_STATUS = [[
Name:	bash
State:	S (sleeping)
Tgid:	30071
Pid:	30071
PPid:	1587
TracerPid:	0
Uid:	1000	1000	1000	1000
Gid:	1000	1000	1000	1000
FDSize:	256
Groups:	4 20 24 46 105 119 122 1000
VmPeak:     6780 kB
VmSize:     6716 kB
]]



describe("pl.config", function()

  describe("read()", function()

    it("reads an ini file", function()
      assert.same({
        section_ = {
          bonzo_dog = { -- comma-sep values get split by default
            20,
            30
          },
          depth = 2,
          config_parm = "here we go again"
        },
        another = {
          felix = "\"cat\""
        }
      }, read_string [[
 ; comment 2 (an ini file)
[section!]
bonzo.dog=20,30
config_parm=here we go again
depth = 2
[another]
felix="cat"
]])
    end)


    it("reads a Unix-style config file", function()
      assert.same({
        home_dog = "/bonzo/dog/etc",  -- note the default is {variablilize = true}
        fred = 1,
        alice = 2
      }, read_string [[
# this is a more Unix-y config file
fred = 1
alice = 2
home.dog = /bonzo/dog/etc
]])
    end)


    it("supports backslash line continuation", function()
      assert.same({
        foo = {
          "frodo",
          "a",
          "c",
          "d",
          "frank",
          "alice",
          "boyo"
        }
      }, read_string [[
foo=frodo,a,c,d, \
  frank, alice, boyo
]])
    end)


    it("keeps key names with variabilize=false", function()
      assert.same({
        ["alpha.dog"] = 10
      }, read_string([[
alpha.dog=10
# comment here
]], {variabilize=false}))
    end)


    it("keeps numbers as strings with convert_numbers=false", function()
      assert.same({
        alpha_dog = "10"
      }, read_string([[
alpha.dog=10
; comment here
]], {convert_numbers=false}))
    end)


    it("converts booleans with convert_boolean=true", function()
      assert.same({
        alpha_dog = false,
        alpha_cat = true
      }, read_string([[
alpha.dog=false
alpha.cat=true
; comment here
]], {convert_boolean=true}))
    end)


    it("does not split lists when list_delim does not match", function()
      assert.same({
        extra = "10,'hello',42"
      }, read_string([[
extra=10,'hello',42
]], {list_delim='@'}))
    end)


    it("reads a Unix-style password file", function()
      assert.same({
        {
          "lp",
          "x",
          7,
          7,
          "lp",
          "/var/spool/lpd",
          "/bin/sh"
        },
        {
          "mail",
          "x",
          8,
          8,
          "mail",
          "/var/mail",
          "/bin/sh"
        },
        {
          "news",
          "x",
          9,
          9,
          "news",
          "/var/spool/news",
          "/bin/sh"
        }
      }, read_string([[
lp:x:7:7:lp:/var/spool/lpd:/bin/sh
mail:x:8:8:mail:/var/mail:/bin/sh
news:x:9:9:news:/var/spool/news:/bin/sh
]], {list_delim=':'}))
    end)


    it("reads shell script form, removing quotes with trim_quotes=true", function()
      -- variables become keys and the export commands the array part
      assert.same({
        "export FINDOPTIONS",
        FINDOPTIONS = "-ignore_readdir_race"
      }, read_string([[
# Global options for invocations of find(1)
FINDOPTIONS='-ignore_readdir_race'
export FINDOPTIONS
]], {trim_quotes=true}))
    end)


    it("reads fstab format with ignore_assign=true", function()
      -- no key/value assignments; list values are separated by a number of spaces
      assert.same({
        {
          "proc",
          "/proc",
          "proc",
          "defaults",
          0,
          0
        },
        {
          "/dev/sda1",
          "/",
          "ext3",
          "defaults,errors=remount-ro",
          0,
          1
        }
      }, read_string([[
# <file system> <mount point>   <type>  <options>       <dump>  <pass>
proc            /proc           proc    defaults        0       0
/dev/sda1       /               ext3    defaults,errors=remount-ro 0       1
]], {list_delim='%s+', ignore_assign=true}))
    end)


    it("uses a custom keysep and convert_numbers function", function()
      -- first two lines from /proc/meminfo
      assert.same({ MemTotal = 1024748, MemFree = 220292 }, read_string([[
MemTotal:        1024748 kB
MemFree:          220292 kB
]], {
        keysep = ':',
        convert_numbers = function(s)
          s = s:gsub(' kB$', '')
          return tonumber(s)
        end
      }))
    end)


    it("reads comma-separated values into an array", function()
      -- although this works, rather use pl.data.read for this kind of purpose.
      assert.same({
        {
          1000,
          444,
          222
        },
        {
          44,
          555,
          224
        }
      }, read_string [[
# this is just a set of comma-separated values
1000,444,222
44,555,224
]])
    end)


    it("detects /etc/fstab format in smart mode", function()
      assert.same({
        proc = {
          "/proc",
          "proc",
          "nodev,noexec,nosuid",
          0,
          0
        },
        ["/dev/sdb2"] = {
          "/",
          "ext2",
          "errors=remount-ro",
          0,
          1
        },
        ["/dev/fd0"] = {
          "/media/floppy0",
          "auto",
          "rw,user,noauto,exec,utf8",
          0,
          0
        }
      }, smart [[
# /etc/fstab: static file system information.
#
# Use 'blkid -o value -s UUID' to print the universally unique identifier
# for a device; this may be used with UUID= as a more robust way to name
# devices that works even if disks are added and removed. See fstab(5).
#
# <file system> <mount point>   <type>  <options>       <dump>  <pass>
proc            /proc           proc    nodev,noexec,nosuid 0       0
/dev/sdb2       /               ext2    errors=remount-ro 0       1
/dev/fd0        /media/floppy0  auto    rw,user,noauto,exec,utf8 0       0
]])
    end)


    it("detects /proc status format in smart mode", function()
      assert.same({
        Pid = 30071,
        VmSize = 6716,
        PPid = 1587,
        Tgid = 30071,
        State = "S (sleeping)",
        Uid = "1000\t1000\t1000\t1000",
        Name = "bash",
        Gid = "1000\t1000\t1000\t1000",
        Groups = "4 20 24 46 105 119 122 1000",
        FDSize = 256,
        VmPeak = 6780,
        TracerPid = 0
      }, smart(PROC_STATUS))
    end)


    it("detects ssh_config format in smart mode", function()
      assert.same({
        Host = "*",
        GSSAPIAuthentication = "yes",
        SendEnv = "LANG LC_*",
        HashKnownHosts = "yes",
        GSSAPIDelegateCredentials = "no"
      }, smart [[
Host *
#   ForwardAgent no
#   ForwardX11 no
#   Tunnel no
#   TunnelDevice any:any
#   PermitLocalCommand no
#   VisualHostKey no
    SendEnv LANG LC_*
    HashKnownHosts yes
    GSSAPIAuthentication yes
    GSSAPIDelegateCredentials no
]])
    end)


    it("detects updatedb.conf format in smart mode", function()
      assert.same({
        PRUNEPATHS = "/tmp /var/spool /media",
        PRUNE_BIND_MOUNTS = "yes",
        PRUNEFS = "NFS nfs nfs4 rpc_pipefs afs binfmt_misc proc smbfs autofs iso9660 ncpfs coda devpts ftpfs devfs mfs shfs sysfs cifs lustre_lite tmpfs usbfs udf fuse.glusterfs fuse.sshfs ecryptfs fusesmb devtmpfs"
      }, smart [[
PRUNE_BIND_MOUNTS="yes"
# PRUNENAMES=".git .bzr .hg .svn"
PRUNEPATHS="/tmp /var/spool /media"
PRUNEFS="NFS nfs nfs4 rpc_pipefs afs binfmt_misc proc smbfs autofs iso9660 ncpfs coda devpts ftpfs devfs mfs shfs sysfs cifs lustre_lite tmpfs usbfs udf fuse.glusterfs fuse.sshfs ecryptfs fusesmb devtmpfs"
]])
    end)

  end)

end)
