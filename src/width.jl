## Description #############################################################################
#
# Functions to compute the printable width of the string.
#
############################################################################################

export printable_textwidth, printable_textwidth_per_line

"""
    printable_textwidth(str::AbstractString) -> Int

Return the text width of `str` considering only the printable characters, *i.e.* removing
all ANSI escape sequences related to decorations.

!!! note

    Characters like `\\n` and `\\t` are treated as normal characters.
"""
function printable_textwidth(str::AbstractString)
    # Fast path: a string composed only of printable ASCII characters cannot contain an
    # escape sequence, and each of its characters occupies exactly one column.
    _is_printable_ascii(str) && return ncodeunits(str)

    str   = _native_string(str)
    width = 0
    state = :text

    index      = firstindex(str)
    last_index = ncodeunits(str)

    # We must not materialize the undecorated string only to measure it. Hence, we walk the
    # string once and accumulate the width of the characters outside an escape sequence.
    while index ≤ last_index
        # Fast path: a printable ASCII character in the text has one column and one byte.
        # Hence, we do not need to decode it nor to compute the next state, which is the
        # same. Notice that those characters are the vast majority in most strings.
        if (state == :text) && (0x20 ≤ codeunit(str, index) ≤ 0x7E)
            width += 1
            index += 1
            continue
        end

        c, index = iterate(str, index)
        state = _next_string_state(c, state)
        (state == :text) && (width += textwidth(c))
    end

    return width
end

"""
    printable_textwidth_per_line(str::AbstractString) -> Vector{Int}

Return a vector with the printable textwidth of each line in `str`. The lines are split
considering the character `\\n`.
"""
function printable_textwidth_per_line(str::AbstractString)
    # `eachsplit` has no length, meaning a comprehension would grow the vector. Since the
    # number of lines is known from the number of newlines, we can allocate it once.
    widths = Vector{Int}(undef, count('\n', str) + 1)

    for (i, line) in enumerate(eachsplit(str, '\n'))
        widths[i] = printable_textwidth(line)
    end

    return widths
end

############################################################################################
#                                    Private Functions                                     #
############################################################################################

"""
    _is_printable_ascii(str::AbstractString) -> Bool

Return `true` if `str` contains only printable ASCII characters.

Notice that we check the code units instead of the characters because any byte of a
multi-byte UTF-8 sequence is greater than `0x7E`, meaning that such a string is correctly
rejected without being decoded.
"""
function _is_printable_ascii(str::AbstractString)
    return all(b -> 0x20 ≤ b ≤ 0x7E, codeunits(str))
end

"""
    _has_escape_character(str::AbstractString) -> Bool

Return `true` if `str` has an escape character (`\\e`), without which it cannot have an
ANSI escape sequence.

Notice that we check the code units instead of the characters because the code unit of the
escape character is never part of a multi-byte UTF-8 sequence.
"""
_has_escape_character(str::AbstractString) = 0x1b ∈ codeunits(str)

"""
    _is_attached_character(previous::AbstractChar, c::AbstractChar) -> Bool

Return `true` if `c` is a character without width that belongs to the same grapheme as
`previous`, the character before it, like a combining mark after its base character. Those
two characters occupy the same column, so they must not be separated.
"""
function _is_attached_character(previous::AbstractChar, c::AbstractChar)
    # NOTE: `Base.Unicode.isgraphemebreak` is not exported, but it is the function used by
    # `graphemes` and it is available in all the Julia versions that we support. Notice
    # that it reports a break around the control characters, like the escape and the line
    # feed, which also have no width.
    return (textwidth(c) == 0) && !Base.Unicode.isgraphemebreak(previous, c)
end

"""
    _printable_width(str::AbstractString, printable_string_width::Int) -> Int

Return the printable width of `str`, which is `printable_string_width` if it is not
negative. This is how the functions with the keyword `printable_string_width` let the caller
provide a width that was already computed.
"""
function _printable_width(str::AbstractString, printable_string_width::Int)
    return printable_string_width < 0 ? printable_textwidth(str) : printable_string_width
end

"""
    _native_string(str::AbstractString) -> Union{String, SubString{String}}

Return `str` itself if it is a `String` or a view of one, and convert it to a `String`
otherwise.

The functions that walk the characters of a string are written for those two types, whose
characters are `Char`s that can be written to a buffer as they are. This is not the case of
other strings, like an `AnnotatedString`, whose characters also carry the annotations.
"""
_native_string(str::Union{String, SubString{String}}) = str
_native_string(str::AbstractString) = String(str)
