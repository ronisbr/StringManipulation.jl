## Description #############################################################################
#
# Benchmarks of the public functions over plain, decorated, and Unicode strings.
#
############################################################################################

using BenchmarkTools
using StringManipulation

const QUICK = "--quick" in ARGS
const BENCHMARK_SAMPLES = QUICK ? 20 : 500
const BENCHMARK_SECONDS = QUICK ? 0.05 : 1.0

"""
    report(
        name::AbstractString,
        trial::BenchmarkTools.Trial
    ) -> BenchmarkTools.TrialEstimate

Print the median time, the allocated bytes, and the number of allocations of `trial` under
the label `name`, and return the median estimate.
"""
function report(name::AbstractString, trial::BenchmarkTools.Trial)
    estimate = median(trial)
    println(
        rpad(name, 40),
        lpad(round(estimate.time / 1e3; digits = 3), 12),
        " μs, ",
        lpad(estimate.memory, 10),
        " bytes, ",
        lpad(estimate.allocs, 8),
        " allocations",
    )
    return estimate
end

"""
    trial(f::Function) -> BenchmarkTools.Trial

Benchmark the call `f()` with the settings of this script.
"""
function trial(f::Function)
    benchmark = @benchmarkable $f()
    return run(benchmark; samples = BENCHMARK_SAMPLES, seconds = BENCHMARK_SECONDS)
end

############################################################################################
#                                        Workloads                                         #
############################################################################################

# A line of printable ASCII characters, a line with SGR sequences, and a line with wide and
# combining characters. Each one has about 300 bytes.
const PLAIN = "The quick brown fox jumps over the lazy dog. "^4
const DECORATED =
    (
        "\e[1mThe quick\e[0m brown \e[38;5;201;48;5;243mfox jumps\e[0m over " *
        "\e[4mthe lazy\e[24m dog. "
    )^4
const UNICODE = "αβγ 你好 😃 é \e[31mred 你好\e[0m plain text here "^4

# Texts with many lines.
const TEXT = join((DECORATED for _ in 1:20), '\n')
const LINES = [DECORATED for _ in 1:50]

const DECORATION = parse_decoration("\e[1;38;5;201;48;5;243m")
const MATCHES = string_search(DECORATED, r"fox")

println(
    "BenchmarkTools settings: samples = ",
    BENCHMARK_SAMPLES,
    ", seconds = ",
    BENCHMARK_SECONDS,
)

println("\n== Width ==")
report("printable_textwidth / plain", trial(() -> printable_textwidth(PLAIN)))
report("printable_textwidth / decorated", trial(() -> printable_textwidth(DECORATED)))
report("printable_textwidth / Unicode", trial(() -> printable_textwidth(UNICODE)))
report("printable_textwidth_per_line", trial(() -> printable_textwidth_per_line(TEXT)))

println("\n== Decorations ==")
report("remove_decorations", trial(() -> remove_decorations(DECORATED)))
report("get_decorations", trial(() -> get_decorations(DECORATED)))
report("get_and_remove_decorations", trial(() -> get_and_remove_decorations(DECORATED)))
report("parse_decoration", trial(() -> parse_decoration("\e[1;38;5;201;48;5;243m")))
report("update_decoration / code", trial(() -> update_decoration(DECORATION, "\e[0;31m")))
report("String(::Decoration)", trial(() -> String(DECORATION)))
report("parse_ansi_string", trial(() -> parse_ansi_string(DECORATED)))
report(
    "replace_default_background", trial(() -> replace_default_background(DECORATED, "44"))
)

println("\n== Crop and Split ==")
report("left_crop", trial(() -> left_crop(DECORATED, 40)))
report("right_crop", trial(() -> right_crop(DECORATED, 40)))
report(
    "right_crop / no escape sequences",
    trial(() -> right_crop(DECORATED, 40; keep_escape_seq = false)),
)
report("fit_string_in_field / right", trial(() -> fit_string_in_field(DECORATED, 60)))
report(
    "fit_string_in_field / left",
    trial(() -> fit_string_in_field(DECORATED, 60; crop_side = :left)),
)
report("split_string / decorated", trial(() -> split_string(DECORATED, 80)))
report("split_string / Unicode", trial(() -> split_string(UNICODE, 41)))

println("\n== Alignment ==")
report("align_string", trial(() -> align_string(DECORATED, 250, :c)))
report(
    "align_string_per_line", trial(() -> align_string_per_line(TEXT, 250, :c; fill = true))
)

println("\n== Search and Highlight ==")
report("string_search", trial(() -> string_search(DECORATED, r"fox")))
report("string_search_per_line", trial(() -> string_search_per_line(LINES, r"fox")))
report("highlight_search / matches", trial(() -> highlight_search(DECORATED, MATCHES)))
report("highlight_search / lines", trial(() -> highlight_search(LINES, r"fox")))
