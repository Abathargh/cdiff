import os, osproc, streams, strformat, tables
import differ


const
  scache = ".nimcache0"
  ecache = ".nimcache"

  viewers = {
    "idea": "idea diff",
    "idea64": "idea64 diff",
    "clion": "clion diff",
    "pycharm": "pycharm diff",
  }.to_table


proc wrap_proc(cmd: string, args: open_array[string]): (string, string, int) =
  let process = startProcess(cmd, args = args, options = {poUsePath})
  let stdout = process.outputStream.readAll()
  let stderr = process.errorStream.readAll()
  let code = process.waitForExit()
  process.close()

  (stdout, stderr, code)


proc diff(difftool: string = "") =
  if difftool != "":
    let full_cmd = fmt"{difftool} ./{scache} ./{ecache}"
    discard execCmd(full_cmd)
  else:
    differ.print_diff(scache, ecache)


proc start_session(fname: string) =
  let (_, err, code) = wrap_proc("nim",
                                ["c", fmt"--nimcache={ecache}", fname])
  if code != 0:
    echo err
    quit code

  moveDir ecache, scache


proc end_session(fname, difftool: string) =
  try:
    let (_, err, code) = wrap_proc("nim",
                                  ["c", fmt"--nimcache={ecache}", fname])
    if code != 0:
      echo err
      quit code

    diff(difftool)
  finally:
    removeDir(scache)


proc cdiff(difftool = "", save = false, args: seq[string]) =
  ## A tool to show the diff in the generated c code for a nim project
  ## between two points in time. Use by calling `cdiff start file.nim`, where
  ## `file.nim` is the file containing the entrypoint to your program.
  ##
  ## Once that is done, you can write your code for which you want to observe
  ## changes in the generated c code; once you are done, execute
  ## `cdiff stop file.nim` to check the diff.
  if args.len != 2:
    echo "expected two arguments"
    quit 1

  var difftool = difftool
  if difftool != "":
    if difftool notin viewers:
      echo "unsupported difftool"
      quit 1
    difftool = viewers[difftool]

  case args[0]
  of "start": start_session(args[1])
  of "stop": end_session(args[1], difftool)
  else: echo "wrong verb, must be either `start` or `stop`"; quit 1


when is_main_module:
  const desc = {
    "args": "<verb> <filename>",
    "help": "shows this help message",
    "difftool": "specifies the difftool to use",
  }.to_table

  import cligen; clCfg.wrapDoc = 80; dispatch cdiff, help = desc

