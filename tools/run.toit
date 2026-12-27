// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the LICENSE file.

/**
Runs the benchmarks as bytecodes, and as native code if the SDK supports it.

See README.md.
*/

import cli
import encoding.json
import fs
import host.directory
import host.file
import host.pipe
import system

/** The arguments for 'toit compile'. */
MODES ::= {
  "bytecodes": ["-O2"],
  "native": ["--native"],
}

TIMEOUT ::= Duration --s=300
/** Each benchmark runs a few times, and the best time counts. */
RUNS ::= 3

NAME-WIDTH ::= 14
TIME-WIDTH ::= 18
SPEED-UP-WIDTH ::= 10

main arguments:
  command := cli.Command "run"
      --help="""
          Runs the benchmarks and checks what they print.

          The times are for the whole program. If the SDK can compile to native code,
            it is compared to bytecodes.
          """
      --options=[
        cli.Option "sdk" --help="The folder of the SDK. The default is the 'toit' in the PATH.",
        cli.Flag "check" --help="Run each benchmark once, to check what it prints.",
        cli.Option "save" --type="file" --help="Save the times.",
        cli.Option "compare" --type="file" --help="Show how the times differ from saved ones.",
      ]
      --rest=[cli.Option "benchmark" --multi --help="The benchmarks to run. The default is all of them."]
      --run=:: run-benchmarks it
  command.run arguments

run-benchmarks invocation/cli.Invocation -> none:
  ui := invocation.cli.ui
  sdk/string? := invocation["sdk"]
  toit := sdk ? fs.join sdk "bin" "toit" : "toit"
  root := fs.dirname (fs.dirname (fs.to-absolute system.program-path))
  suite := Suite --toit=toit --root=root

  names/List := invocation["benchmark"]
  all := suite.names
  names.do: if not all.contains it: ui.abort "There is no benchmark '$it'."
  if names.is-empty: names = all

  saved := {:}
  if invocation["compare"]: saved = json.decode (file.read-contents invocation["compare"])

  modes := suite.modes
  header := "".pad --right NAME-WIDTH
  modes.do: | mode/string | header += mode.pad --left TIME-WIDTH
  if modes.size > 1: header += "speed-up".pad --left SPEED-UP-WIDTH
  print header

  times := {:}
  errors := 0
  names.do: | name/string |
    times[name] = {:}
    line := name.pad --right NAME-WIDTH
    messages := []
    modes.do: | mode/string |
      cell := "failed"
      error := catch --unwind=(: it is not BenchmarkError):
        us := suite.run name --mode=mode --runs=(invocation["check"] ? 1 : RUNS)
        times[name][mode] = us
        cell = format-time us --saved=((saved.get name --if-absent=: {:}).get mode)
      if error: messages.add "  $name ($mode): $error"
      line += cell.pad --left TIME-WIDTH
    if times[name].size > 1:
      speed-up := times[name]["bytecodes"].to-float / times[name]["native"]
      line += "$(%.1f speed-up)x".pad --left SPEED-UP-WIDTH
    print line
    messages.do: print it
    errors += messages.size

  if invocation["save"]: file.write-contents --path=invocation["save"] (json.encode times)
  if errors > 0: exit 1

/** Formats a time, and how it differs from the $saved one if there is one. */
format-time us/int --saved/int? -> string:
  result := "$((us + 500) / 1000) ms"
  if not saved: return result
  percent := ((us - saved) * 100.0 / saved).round
  change := "$(percent >= 0 ? "+" : "")$percent%"
  return "$result $(change.pad --left 5)"

class BenchmarkError:
  message/string
  constructor .message:
  stringify -> string: return message

class Suite:
  toit/string
  root/string

  constructor --.toit --.root:

  /** The names of the benchmarks, which are the programs with a gold file. */
  names -> List:
    result := []
    stream := directory.DirectoryStream (fs.join root "gold")
    try:
      while entry := stream.next:
        if entry.ends-with ".gold": result.add (entry.trim --right ".gold")
    finally:
      stream.close
    return result.sort

  /** The modes that the SDK supports. */
  modes -> List:
    help := (execute toit ["compile", "--help"]).output.to-string
    return MODES.keys.filter: it != "native" or help.contains "--native"

  /** Runs a benchmark and returns the best time in microseconds. */
  run name/string --mode/string --runs/int -> int:
    gold := file.read-contents (fs.join root "gold" "$(name).gold")
    source := fs.join root "src" "$(name).toit"
    tmp := directory.mkdtemp "/tmp/toit-benchmark-"
    try:
      executable := fs.join tmp name
      compiled := execute toit (["compile"] + MODES[mode] + ["-o", executable, source])
      if compiled.exit-code != 0: throw (BenchmarkError "doesn't compile")
      best/int? := null
      runs.repeat:
        result := execute executable []
        if result.exit-code != 0: throw (BenchmarkError "exit code $result.exit-code")
        if result.output != gold: throw (BenchmarkError "wrong output")
        best = best ? (min best result.us) : result.us
      return best
    finally:
      directory.rmdir --recursive --force tmp

class Result:
  /** The exit code, or null if the program was killed by a signal. */
  exit-code/int?
  output/ByteArray
  us/int
  constructor .exit-code .output .us:

/** Runs a program and returns what it prints. Errors go to the terminal. */
execute command/string arguments/List -> Result:
  start := Time.monotonic-us
  process := pipe.fork command ([command] + arguments) --create-stdout
  try:
    error := catch --unwind=(: it != DEADLINE-EXCEEDED-ERROR):
      with-timeout TIMEOUT:
        output := process.stdout.in.read-all or #[]
        process.wait
        return Result process.exit-code output (Time.monotonic-us - start)
    process.kill --wait --hard-after-ms=0
    throw (BenchmarkError "timeout")
  finally:
    process.stdout.close
