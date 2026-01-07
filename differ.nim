import experimental/diff
import os, sets, strformat, strutils


type ColorEscape = enum
  colorRed = "\e[31m"
  colorGreen = "\e[32m"
  colorCyan = "\e[36m"
  colorBold = "\e[1m"


template echo_color(msg: string, color: ColorEscape) =
  const color_reset = "\e[0m"
  echo $color, msg, color_reset


proc wrapped_read_file(filename: string): string =
  try:
    readFile(filename)
  except:
    ""


proc get_file_list(dir: string): HashSet[string] =
  for kind, file in walkDir(dir):
    if kind != pcFile: continue
    if file.endsWith(".o") or file.endsWith(".json"): continue
    result.incl fmt"{file.extractFilename}"


proc print_file_diff(file_a, file_b: string) =
  let a = wrapped_read_file(file_a)
  let b = wrapped_read_file(file_b)
  let aLines = a.splitLines()
  let bLines = b.splitLines()
  let changes = diffText(a, b)

  if changes.len == 0:
    return

  echo_color fmt"--- {file_a}", colorBold
  echo_color fmt"+++ {file_b}", colorBold

  for item in changes:
    # Print chunk header
    let startA = item.startA + 1 # 1-indexed for display
    let startB = item.startB + 1
    let countA = item.deletedA
    let countB = item.insertedB

    echo_color fmt"@@ -{startA},{countA} +{startB},{countB} @@", colorCyan

    # Print deleted lines in red
    for i in 0 ..< item.deletedA:
      echo_color fmt"-{aLines[item.startA + i]}", colorRed

    # Print inserted lines in green
    for i in 0 ..< item.insertedB:
      echo_color fmt"+{bLines[item.startB + i]}", colorGreen


proc print_diff*(dir_a, dir_b: string) =
  let list_a = dir_a.get_file_list
  let list_b = dir_b.get_file_list

  for elem in list_a:
    if elem in list_b:
      print_file_diff(fmt"{dir_a}/{elem}", fmt"{dir_b}/{elem}")
    else:
      print_file_diff(fmt"{dir_a}/{elem}", "")

  for elem in list_b - list_a:
    print_file_diff("", fmt"{dir_b}/{elem}")


when isMainModule:
  print_diff(".nimcache", ".nimcache2")

