## Description #############################################################################
#
# Functions to split strings.
#
############################################################################################

export split_string

"""
    split_string(str::AbstractString, size::Int) -> String, String

Split the string `str` after a number of characters that have a specific printable `size`.
This function returns two strings: before and after the split point.

The algorithm ensures that the printable width of the first returned string will always be
equal to `size`, unless `size` is negative or larger than the printable size of `str`. In
the first case, the first string is empty, whereas, in the second case, the first string is
equal to `str`.

!!! note

    If the character at the split point needs more than one column to be printed (like some
    UTF-8 characters), it is replaced by spaces on both sides so that the printable width of
    each returned string is preserved.

!!! note

    The characters without width that are attached to the last character before the split
    point, like its combining marks, are kept in the first string.
"""
function split_string(str::AbstractString, size::Int)
    str = _native_string(str)

    # Buffers with the string before and after the split point. Notice that we hint them
    # with a number of bytes, so we must use `sizeof` and not `length`, which counts the
    # characters and requires a full scan of the string. We also clamp the hints to the size
    # of the string because `size` is a printable width given by the caller and can be
    # arbitrarily large.
    string_size = sizeof(str)
    buf₀ = IOBuffer(; sizehint = clamp(size, 1, max(string_size, 1)))
    buf₁ = IOBuffer(; sizehint = clamp(string_size - size, 1, max(string_size, 1)))

    state = :text

    # If we are splitting just at the point where a non-printable character is, we need to
    # add all those characters to the string in `buf₀`. This variable is used to handle
    # this case.
    check_ansi_after_split = true

    # Last character written before the split point, and whether the characters attached to
    # it, like its combining marks, must also be written before the split point.
    previous      = '\0'
    keep_attached = false

    index      = firstindex(str)
    last_index = ncodeunits(str)

    while index ≤ last_index
        i = index
        c, index = iterate(str, i)

        # == String Before the Split Point =================================================
        if size > 0
            state = _next_string_state(c, state)

            if state == :text
                cw = textwidth(c)

                # Printable width still available in the string before the split point.
                available_width = size

                size -= cw

                # If `size` is negative, the character straddles the split point because it
                # occupies more than one column. Since a character cannot be broken, we
                # replace it by spaces on both sides so that the printable width of each
                # part is preserved.
                if size < 0
                    _write_padding(buf₀, available_width)
                    _write_padding(buf₁, cw - available_width)
                    size = 0
                    keep_attached = false

                    # The space that replaces the character after the split point was
                    # already written. Hence, the escape sequences after this character
                    # must follow that space instead of being moved before it.
                    check_ansi_after_split = false

                    continue
                end

                previous      = c
                keep_attached = true
            end

            write(buf₀, c)
            continue
        end

        # == String After the Split Point ==================================================

        if check_ansi_after_split
            state = _next_string_state(c, state)

            # All non-printable character just after splitting must go to `buf₀`.
            if state != :text
                write(buf₀, c)
                continue
            end

            # The characters without width that are attached to the last one before the
            # split point must stay with it.
            if keep_attached && _is_attached_character(previous, c)
                write(buf₀, c)
                previous = c
                continue
            end

        end

        # After the first text character, everything goes to `buf₁`. Hence, the rest of the
        # string is written at once instead of character by character.
        write(buf₁, SubString(str, i))
        break
    end

    return String(take!(buf₀)), String(take!(buf₁))
end
