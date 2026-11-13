## Description #############################################################################
#
# Internal function to keep track of string state when iterating through the characters.
#
############################################################################################

"""
    _next_string_state(c::Char, state::Symbol = :text) -> Symbol

Return the next string state given the character `c` and the current string `state`.

The following states are possible:

- `:text`: The character is part of the printable text.
- `:escape_state_begin`: Beginning of an ANSI escape sequence (`\\x1b`).
- `:escape_state_opening`: Matches the `[`.
- `:escape_state_1`: Parameter characters of an ANSI escape sequence.
- `:escape_state_2`: Intermediate characters of an ANSI escape sequence.
- `:escape_state_3`: Final character of an ANSI escape sequence is expected. This state is
    accepted, but it is never returned.
- `:escape_hyperlink_opening`: Beginning of an ANSI hyperlink escape sequence (`]`).
- `:escape_hyperlink_1`: First state of an ANSI hyperlink escape sequence (`8`).
- `:escape_hyperlink_2`: Second state of an ANSI hyperlink escape sequence (`;`).
- `:escape_hyperlink_3`: Third state of an ANSI hyperlink escape sequence (`;`).
- `:escape_hyperlink_url`: URL in an ANSI hyperlink escape sequence.
- `:escape_hyperlink_end`: Closing of an ANSI hyperlink escape sequence (`\\x1b`).
- `:escape_state_end`: End of an ANSI escape sequence.
"""
function _next_string_state(c::Char, state::Symbol = :text)
    # The text is by far the most common state. Hence, it is verified first, together with
    # the end of an escape sequence, after which the string is back in the text.
    if (state == :text) || (state == :escape_state_end)
        # Here, we only need to check if a new escape sequence begins, which is done at the
        # end of this function.

    elseif state == :escape_state_begin
        (c == '[') && return :escape_state_opening
        (c == ']') && return :escape_hyperlink_opening

        # Every other escape sequence that we recognize has only two characters, like the
        # reverse index (`\x1bM`) and the string terminator (`\x1b\\`). Hence, it ends here.
        (('@' ≤ c ≤ 'Z') || ('\\' ≤ c ≤ '_')) && return :escape_state_end

    elseif (state == :escape_state_opening) || (state == :escape_state_1)
        # A control sequence has parameter characters, intermediate characters, and one
        # final character, in this order.
        ('0' ≤ c ≤ '?') && return :escape_state_1
        (' ' ≤ c ≤ '/') && return :escape_state_2
        ('@' ≤ c ≤ '~') && return :escape_state_end

    elseif state == :escape_state_2
        (' ' ≤ c ≤ '/') && return :escape_state_2
        ('@' ≤ c ≤ '~') && return :escape_state_end

    elseif state == :escape_state_3
        ('@' ≤ c ≤ '~') && return :escape_state_end

    elseif state == :escape_hyperlink_opening
        (c == '8') && return :escape_hyperlink_1

    elseif state == :escape_hyperlink_1
        (c == ';') && return :escape_hyperlink_2

    elseif state == :escape_hyperlink_2
        (c == ';') && return :escape_hyperlink_3

    elseif (state == :escape_hyperlink_3) || (state == :escape_hyperlink_url)
        # An OSC 8 hyperlink can be terminated by either ST (`\x1b\\`) or BEL (`\a`).
        (c == '\x1B') && return :escape_hyperlink_end
        (c == '\a') && return :escape_state_end

        # A URL cannot contain control characters. Hence, if we find one, the sequence was
        # never terminated and we must return to the text state instead of consuming the
        # remaining characters.
        (c < ' ') && return :text

        return :escape_hyperlink_url

    elseif state == :escape_hyperlink_end
        (c == '\\') && return :escape_state_end
    end

    # If we reach this point in the middle of an escape sequence, `c` cannot continue it and
    # the sequence is abandoned. In any case, an escape character always begins a new
    # sequence.
    return c == '\x1B' ? :escape_state_begin : :text
end
