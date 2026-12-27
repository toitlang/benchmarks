# Benchmarks

Benchmarks for the Toit compiler and runtime, and a few that compare Toit to
other languages.

## Running them

`tools/run.toit` compiles the benchmarks, runs them, and checks what they print.
If the SDK can compile to native code, it compares that to bytecodes:

```
toit pkg install --project-root=tools
toit run tools/run.toit                    # Runs all of them.
toit run tools/run.toit -- richards splay  # Runs two of them.
```

To see what a change to the compiler or the runtime does, save the times before
the change and compare to them after it:

```
toit run tools/run.toit -- --sdk ~/toit/build/host/sdk --save before.json
toit run tools/run.toit -- --sdk ~/toit/build/host/sdk --compare before.json
```

The benchmarks are ordinary programs, so `toit run src/richards.toit` works too.

## Using them in other projects

This is a Toit package. Install it with `toit pkg install benchmarks`, and call
the `main` of a benchmark:

```
import benchmarks.richards

main: richards.main
```

## Folders

| Folder | What it has |
|---|---|
| `src` | The benchmarks, and `benchmark.toit`, which measures time and memory. |
| `gold` | What the benchmarks print. Every benchmark has a file here. |
| `tools` | `run.toit`, which runs the benchmarks. |
| `toit`, `python` | Richards, DeltaBlue and Pystone, set up to compare Toit to Python and MicroPython. Run `toit pkg install` in `toit` first. |

## Licenses

Most of the benchmarks are written for this project and have the MIT license in
[LICENSE](LICENSE). These are ports and have the licenses of the originals:

| Files | Origin | License |
|---|---|---|
| `src/deltablue.toit`, `python/deltablue.py` | V8's DeltaBlue, which comes from GNU Smalltalk | [GPL 2.0](licenses/GPL-2.0.txt) or later |
| `src/richards.toit` | V8's Richards | BSD, in the file |
| `src/splay.toit` | [Octane](https://github.com/chromium/octane)'s Splay | BSD, in the file and in [licenses](licenses/BSD-3-Clause-octane.txt) |
| `src/navierstokes.toit` | Octane's NavierStokes, with a solver by Oliver Hunt | MIT, in the file |
| `src/pystone.toit`, `python/pystone.py` | Pystone from CPython | See the files |
| `python/richards.py` | Mario Wolczko's Richards | See the file |

A program that imports `benchmarks.deltablue` contains GPL code. The other
benchmarks don't use it.
