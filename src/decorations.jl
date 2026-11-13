## Description #############################################################################
#
# Functions related to decorations in strings.
#
############################################################################################

export drop_inactive_properties, get_decorations, get_and_remove_decorations
export parse_decoration, remove_decorations, replace_default_background, update_decoration

"""
    drop_inactive_properties(decoration::Decoration) -> Decoration

Mark the inactive properties of `decoration` as unchanged. This operation can avoid
unnecessary escape sequences after decorations are reset.
"""
function drop_inactive_properties(decoration::Decoration)
    # If a field is inactive or if it is a reset to a default value, drop it by returning to
    # default.
    return Decoration(
        decoration.foreground == "39" ? "" : decoration.foreground,
        decoration.background == "49" ? "" : decoration.background,
        _drop_inactive_state(decoration.bold),
        _drop_inactive_state(decoration.faint),
        _drop_inactive_state(decoration.italic),
        _drop_inactive_state(decoration.reversed),
        _drop_inactive_state(decoration.underline),
        _drop_inactive_state(decoration.strikethrough),
        false,
        decoration.hyperlink_url,
        decoration.hyperlink_url_changed,
    )
end

"""
    get_decorations(str::AbstractString) -> String

Return a string with the decorations in `str`.

# Extended Help

## Examples

```julia
julia> get_decorations(
           "This is a \\e[1mbold string\\e[45mwith a different background\\e[0m."
       )
"\\e[1m\\e[45m\\e[0m"
```
"""
function get_decorations(str::AbstractString)
    str = _native_string(str)
    buf = IOBuffer(; sizehint = sizeof(str))

    index = firstindex(str)

    # Loop over each ANSI escape sequence. Notice that we search for the range of each
    # sequence instead of iterating the matches, which allocates an object per match.
    while true
        sequence = findnext(_REGEX_ANSI_SEQUENCES, str, index)
        isnothing(sequence) && break

        write(buf, SubString(str, first(sequence), last(sequence)))
        index = nextind(str, last(sequence))
    end

    return String(take!(buf))
end

"""
    get_and_remove_decorations(str::AbstractString) -> String, String

Get and remove the decorations in `str`. The first returned string contains the decorations
whereas the second contains the plain text.
"""
function get_and_remove_decorations(str::AbstractString)
    str             = _native_string(str)
    buf_decorations = IOBuffer(; sizehint = sizeof(str))
    buf_plain_str   = IOBuffer(; sizehint = sizeof(str))

    index = firstindex(str)

    # Loop over each ANSI escape sequence.
    while true
        sequence = findnext(_REGEX_ANSI_SEQUENCES, str, index)
        isnothing(sequence) && break

        # Write everything from the previous sequence up to the last character before the
        # current one.
        write(buf_plain_str, SubString(str, index, prevind(str, first(sequence))))
        write(buf_decorations, SubString(str, first(sequence), last(sequence)))

        index = nextind(str, last(sequence))
    end

    # Write the rest of the string.
    write(buf_plain_str, SubString(str, index))

    return String(take!(buf_decorations)), String(take!(buf_plain_str))
end

"""
    parse_decoration(code::AbstractString) -> Decoration

Parse the decoration in `code` and return the resulting `Decoration` object.
"""
function parse_decoration(code::AbstractString)
    return update_decoration(_DEFAULT_DECORATION, code)
end

"""
    remove_decorations(str::AbstractString) -> String

Remove all the decorations added by ANSI escape sequences from the string `str`.
"""
function remove_decorations(str::AbstractString)
    # After some testing, it turns out that using the ANSI regex is way faster
    # than using the string state.
    return replace(_native_string(str), _REGEX_ANSI_SEQUENCES => "")
end

"""
    replace_default_background(
        str::AbstractString,
        new_background::AbstractString
    ) -> String

Replace the default background in `str` by the one in `new_background`. The latter must be
the SGR parameters that set the background, like `"44"` or `"48;5;201"`, without the
control sequence introducer (`\\e[`) and the final `m`.

Internally, this function replaces the ANSI sequences that reset the decoration (`\\e[0m`)
and set the default background (`\\e[49m`) with the new background while keeping all the
other supported decorations.
"""
function replace_default_background(str::AbstractString, new_background::AbstractString)
    str = _native_string(str)

    # Buffer to store the new string.
    buf_new_str = IOBuffer(; sizehint = sizeof(str))

    # The first thing we need to do is to set the new background.
    write(buf_new_str, _CSI, new_background, "m")

    # Position in the buffer right after the new background was written. If we must set the
    # background again while still at this position, the sequence would be redundant
    # because nothing was written in between.
    background_set_at = position(buf_new_str)

    # This variable stores the current decoration when we split the string in each ANSI
    # escape sequence.
    current_decoration = Decoration()

    index      = firstindex(str)
    last_index = ncodeunits(str)

    # Loop over each ANSI escape sequence. Notice that we search for the range of each
    # sequence instead of iterating the matches, which allocates an object per match.
    while true
        sequence = findnext(_REGEX_ANSI_SEQUENCES, str, index)
        isnothing(sequence) && break

        # Write everything from the previous sequence up to the last character before the
        # current one.
        write(buf_new_str, SubString(str, index, prevind(str, first(sequence))))

        # `index` now is just after the current sequence.
        index = nextind(str, last(sequence))

        d = _apply_escape_sequence(
            _DEFAULT_DECORATION, str, first(sequence), last(sequence)
        )
        current_decoration = update_decoration(current_decoration, d)

        # We should only modify the decoration in case of a reset or if the user wants the
        # default background.
        if d.reset
            # If we are at the end of the string, we should not write the reset sequence and
            # treat it after the loop, where we will restore background to the default one.
            # Otherwise, we will have duplicated escape sequences.
            if index <= last_index
                write(buf_new_str, _CSI, "0m", _CSI, new_background, "m")
                background_set_at = position(buf_new_str)

                # The same sequence can set other attributes after the reset, like in
                # `\e[0;31m`, which must be kept. Notice that the default background was
                # already replaced.
                current_decoration = _replace_background(
                    d, d.background == "49" ? "" : d.background, false
                )

                _write_decoration(buf_new_str, current_decoration)
            end

        elseif d.background == "49"
            # If we are at the end of the string, we should not write the background
            # sequence and treat it after the loop, where we will restore background to the
            # default one. Otherwise, we will have duplicated escape sequences.
            if index <= last_index
                # If nothing was written since the background was last set, writing it
                # again would only add a redundant escape sequence.
                background = if position(buf_new_str) == background_set_at
                    ""
                else
                    String(new_background)
                end

                _write_decoration(buf_new_str, _replace_background(d, background))
            end

        else
            write(buf_new_str, SubString(str, first(sequence), last(sequence)))
        end
    end

    # Write the rest of the string.
    write(buf_new_str, SubString(str, index))

    # If the last decoration is a reset, we should also reset everything here.
    if current_decoration.reset
        write(buf_new_str, _CSI, "0m")

        # If the last decoration is a background change, or if the background is not
        # modified, we should reset to the terminal default background.
    elseif isempty(current_decoration.background) || (current_decoration.background == "49")
        write(buf_new_str, _CSI, "49m")
    end

    return String(take!(buf_new_str))
end

"""
    _apply_escape_sequence(
        decoration::Decoration,
        str::AbstractString,
        first_index::Int,
        last_index::Int
    ) -> Decoration

Return `decoration` updated by the complete escape sequence of `str` that begins with the
escape character at the byte index `first_index` and ends at the byte index `last_index`.

Only the SGR sequences and the OSC 8 hyperlinks change the decoration. Any other sequence,
like a cursor movement (`\\e[1A`) or an erase (`\\e[0K`), leaves it unchanged.
"""
function _apply_escape_sequence(
    decoration::Decoration, str::AbstractString, first_index::Int, last_index::Int
)
    introducer = codeunit(str, first_index + 1)

    if introducer == UInt8('[')
        # Only the CSI sequences terminated by `m` are SGR. However, a parameter string that
        # begins with one of the characters `<=>?` is reserved for private use, like the
        # sequence that sets the key modifier options of XTerm (`\e[>4;2m`). Hence, such a
        # sequence is not SGR either.
        (codeunit(str, last_index) == UInt8('m')) || return decoration
        (UInt8('<') ≤ codeunit(str, first_index + 2) ≤ UInt8('?')) && return decoration

        # Notice that the parameters are parsed in place, without copying them.
        return _parse_ansi_decoration_code(
            decoration, SubString(str, first_index + 2, last_index - 1)
        )

    elseif introducer == UInt8(']')
        # The shortest OSC 8 hyperlink is the one that closes a link, `\e]8;;\a`. Anything
        # shorter is not a hyperlink, like the two characters `\e]` alone, which the regex
        # with the ANSI escape sequences matches.
        (last_index - first_index ≥ 5) || return decoration

        # The URL of an OSC 8 hyperlink is after `\e]8;;` and before the terminator, which
        # is either BEL (`\a`) or ST (`\e\\`).
        terminator = last_index - (codeunit(str, last_index) == 0x07 ? 0 : 1)
        url = SubString(str, first_index + 5, prevind(str, terminator))

        return _apply_hyperlink(decoration, String(url))
    end

    return decoration
end

"""
    _apply_hyperlink(decoration::Decoration, hyperlink_url::String) -> Decoration

Return `decoration` with its hyperlink replaced by `hyperlink_url`, marking the hyperlink
as changed. All the other properties are kept.
"""
function _apply_hyperlink(decoration::Decoration, hyperlink_url::String)
    return Decoration(
        decoration.foreground,
        decoration.background,
        decoration.bold,
        decoration.faint,
        decoration.italic,
        decoration.reversed,
        decoration.underline,
        decoration.strikethrough,
        decoration.reset,
        hyperlink_url,
        true,
    )
end

"""
    _replace_background(
        decoration::Decoration,
        background::String,
        reset::Bool = decoration.reset
    ) -> Decoration

Return `decoration` with its background replaced by `background` and its reset by `reset`.
All the other properties are kept.

This function exists because the constructor that copies a decoration receives keywords,
and each combination of keywords used in this package would be compiled and cached,
increasing its loading time.
"""
function _replace_background(
    decoration::Decoration, background::String, reset::Bool = decoration.reset
)
    return Decoration(
        decoration.foreground,
        background,
        decoration.bold,
        decoration.faint,
        decoration.italic,
        decoration.reversed,
        decoration.underline,
        decoration.strikethrough,
        reset,
        decoration.hyperlink_url,
        decoration.hyperlink_url_changed,
    )
end

"""
    _drop_inactive_state(state::DecorationState) -> DecorationState

Return `unchanged` if `state` is `inactive`, and `state` itself otherwise.
"""
_drop_inactive_state(state::DecorationState) = state == inactive ? unchanged : state

"""
    update_decoration(decoration::Decoration, code::AbstractString) -> Decoration
    update_decoration(decoration::Decoration, new::Decoration) -> Decoration

Update the current `decoration` given the decorations in the string `code` or in `new`.

Each complete escape sequence in `code` is applied in order, whereas the text and the
sequences that were never terminated are ignored.

The attributes that `new` changes replace the ones in `decoration`. If `new` resets the
attributes, all the attributes in `decoration` are discarded first. In both cases, the
hyperlink is replaced only if `new` changes it.
"""
function update_decoration(decoration::Decoration, code::AbstractString)
    state = :text

    # Index of the escape character that begins the sequence we are reading.
    sequence_start = 0

    # We can walk the code units instead of the characters because every character that
    # matters to the state machine is ASCII, and a code unit of a multi-byte character is
    # never mistaken for one of them. This is much faster than decoding the characters.
    for i in 1:ncodeunits(code)
        state = _next_string_state(Char(codeunit(code, i)), state)

        if state == :escape_state_begin
            sequence_start = i

        elseif state == :escape_state_end
            decoration = _apply_escape_sequence(decoration, code, sequence_start, i)
        end
    end

    return decoration
end

function update_decoration(decoration::Decoration, new::Decoration)
    # If `new` resets the attributes, every attribute in `decoration` is discarded before
    # the ones in `new` are applied. Notice that a reset does not change the hyperlink.
    base = new.reset ? _DEFAULT_DECORATION : decoration

    # A hyperlink that is pending in `decoration` must still be written if `new` does not
    # change it.
    hyperlink_url = new.hyperlink_url_changed ? new.hyperlink_url : decoration.hyperlink_url

    return Decoration(
        isempty(new.foreground) ? base.foreground : new.foreground,
        isempty(new.background) ? base.background : new.background,
        new.bold == unchanged ? base.bold : new.bold,
        new.faint == unchanged ? base.faint : new.faint,
        new.italic == unchanged ? base.italic : new.italic,
        new.reversed == unchanged ? base.reversed : new.reversed,
        new.underline == unchanged ? base.underline : new.underline,
        new.strikethrough == unchanged ? base.strikethrough : new.strikethrough,
        decoration.reset || new.reset,
        hyperlink_url,
        decoration.hyperlink_url_changed || new.hyperlink_url_changed,
    )
end

############################################################################################
#                                        Julia API                                         #
############################################################################################

# Convert `Decoration` to string.
#
# NOTE: The conversion is implemented in the `String` constructor instead of
# `Base.convert(::Type{String}, ::Decoration)` on purpose. `String` already has many
# constructor methods, so call sites like `String(x::Any)` are dynamically dispatched and
# adding one more method is harmless. On the other hand, call sites in Base and other
# packages that are inferred as `convert(::Type{String}, ::Any)` (`push!` to
# `Vector{String}`, `setindex!` to `Dict{String, ...}`, `setfield!` of `String` fields,
# ...) are union-split over the few existing methods. Hence, adding a new `convert` method
# invalidates all of them, leading to massive latency when loading other packages.
function String(d::Decoration)
    # Fast path for the most common case. It must come first so that nothing below is
    # computed for a decoration that is rendered as an empty string. Notice that comparing
    # with `===` is enough because all the empty strings are the same object.
    d === _DEFAULT_DECORATION && return ""

    buf = IOBuffer(; sizehint = 32)
    _write_decoration(buf, d)

    return String(take!(buf))
end

"""
    _write_decoration(buf::IOBuffer, d::Decoration) -> Nothing

Write to `buf` the escape sequences that render the decoration `d`, which are the ones
returned by `String(d)`. Writing them directly avoids allocating that string.
"""
function _write_decoration(buf::IOBuffer, d::Decoration)
    # Check if we must change the hyperlink. Notice that a reset **does not** clean it.
    d.hyperlink_url_changed && write(buf, "\x1B]8;;", d.hyperlink_url, "\x1B\\")

    # All the SGR parameters are written in a single sequence `\e[p1;p2;...m`, like
    # `\e[0;31;1m`. `n` counts the parameters written so far so that the CSI precedes the
    # first one and a `;` precedes the others.
    n = 0

    # The reset must be the first parameter instead of returning here because the same
    # sequence can set a decoration after resetting everything, like in `\e[0;31m`.
    n = _write_sgr_parameter!(buf, n, d.reset, "0")
    n = _write_sgr_parameter!(buf, n, !isempty(d.foreground), d.foreground)
    n = _write_sgr_parameter!(buf, n, !isempty(d.background), d.background)

    # The code 22 selects the normal intensity, turning off both the bold and the faint
    # attributes. Hence, it must be written once, and before the code that turns on the
    # other attribute.
    n = _write_sgr_parameter!(buf, n, (d.bold == inactive) || (d.faint == inactive), "22")
    n = _write_sgr_parameter!(buf, n, d.bold == active, "1")
    n = _write_sgr_parameter!(buf, n, d.faint == active, "2")
    n = _write_sgr_parameter!(
        buf, n, d.italic != unchanged, d.italic == active ? "3" : "23"
    )
    n = _write_sgr_parameter!(
        buf, n, d.underline != unchanged, d.underline == active ? "4" : "24"
    )
    n = _write_sgr_parameter!(
        buf, n, d.strikethrough != unchanged, d.strikethrough == active ? "9" : "29"
    )
    n = _write_sgr_parameter!(
        buf, n, d.reversed != unchanged, d.reversed == active ? "7" : "27"
    )

    (n > 0) && write(buf, 'm')

    return nothing
end

# Write the SGR parameter `parameter` to `buf` if `condition` is `true`. The parameter is
# preceded by the CSI if it is the first one (`n == 0`) or by `;` otherwise. It returns the
# updated number of parameters.
@inline function _write_sgr_parameter!(
    buf::IOBuffer, n::Int, condition::Bool, parameter::String
)
    condition || return n
    write(buf, n == 0 ? _CSI : ";")
    write(buf, parameter)
    return n + 1
end
