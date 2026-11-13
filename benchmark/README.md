# Benchmarks

From the package root, instantiate the isolated benchmark environment with the local checkout and
run the full suite:

```sh
julia --project=benchmark -e 'using Pkg; Pkg.develop(path=pwd()); Pkg.instantiate()'
julia --project=benchmark benchmark/benchmarks.jl
```

For a bounded smoke execution using the same workloads but fewer samples, run:

```sh
julia --project=benchmark benchmark/benchmarks.jl --quick
```

The script reports the BenchmarkTools median elapsed time, the allocated bytes, and the number of
allocations of the public functions over a line of plain ASCII text, a line decorated with SGR
escape sequences, and a line with wide and combining Unicode characters, each with about 300
bytes, and over texts with many of those lines:

- the printable width;
- the functions that read, remove, parse, and replace the decorations;
- the crops, the fit in a field, and the split;
- the alignment; and
- the search and the highlight of its matches.

Benchmark times vary with Julia version, hardware, operating system, and system load. Compare
results from the same environment; the script makes no cross-platform performance assertion. Quick
mode is a smoke check, not a stable performance measurement.
