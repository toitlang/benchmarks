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

Some of the benchmarks have the same name as a library, so give them a prefix of
their own, as in `import benchmarks.json as json-benchmark`.

## Folders

| Folder | What it has |
|---|---|
| `src` | The benchmarks, and `benchmark.toit`, which measures time and memory. |
| `gold` | What the benchmarks print. Every benchmark has a file here. |
| `tools` | `run.toit`, which runs the benchmarks. |
| `toit`, `python` | Richards, Constraints and Pystone, set up to compare Toit to Python and MicroPython. Run `toit pkg install` in `toit` first. |

## Licenses

Most of the benchmarks are written for this project and have the MIT license in
[LICENSE](LICENSE). These are ports and have the licenses of the originals, which
are in [NOTICE](NOTICE):

| Files | Origin | License |
|---|---|---|
| `src/richards.toit`, `python/richards.py` | V8's Richards | BSD, in the files |
| `src/splay.toit` | [Octane](https://github.com/chromium/octane)'s Splay | BSD, in the file |
| `src/navierstokes.toit` | Octane's NavierStokes, with a solver by Oliver Hunt | MIT, in the file |
| `src/pystone.toit`, `python/pystone.py` | Pystone from CPython | PSF 2.0 |

There is no DeltaBlue, because its license is the GPL. `src/constraints.toit` is a
constraint solver with the same kind of code, but it is written for this project
and uses another algorithm.
