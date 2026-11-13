## Description #############################################################################
#
# Functions to crop strings.
#
############################################################################################

export crop_width_to_fit_string_in_field, left_crop, fit_string_in_field, right_crop

"""
    crop_width_to_fit_string_in_field(
        str::AbstractString, field_width::Int; kwargs...
    ) -> Int

Get the number of printable characters to be cropped so that the string `str` can fit in the
field with size `field_width`.

# Keywords

- `add_continuation_char::Bool`: If `true`, the width of the continuation character is
    included when computing how much of the string must be cropped.
    (**Default** = `true`)
- `add_space_in_continuation_char::Bool`: If `true`, the width of a space next to the
    continuation character is also included in the result.
    (**Default** = `false`)
- `continuation_char::Char`: The continuation character to add if the string is cropped.
    (**Default** = `…`)
- `printable_string_width::Int`: Provide the printable string width to reduce the
    computational burden. If this parameter is lower than 0, the printable width is computed
    internally.
    (**Default** = -1)

# Extended Help

## Examples

```julia-repl
julia> crop_width_to_fit_string_in_field(
           "This is a very long string for a very small field",
           10
       )
40
```
"""
function crop_width_to_fit_string_in_field(
    str::AbstractString,
    field_width::Int;
    add_continuation_char::Bool = true,
    add_space_in_continuation_char::Bool = false,
    continuation_char::Char = '…',
    printable_string_width::Int = -1,
)
    str_width = if printable_string_width < 0
        printable_textwidth(str)
    else
        printable_string_width
    end

    Δ = str_width - field_width

    # If the field is larger than the string, we do not need to crop.
    (Δ ≤ 0) && return 0

    # If the user is asking for the continuation char, we must crop the string to account
    # for the continuation char.
    if add_continuation_char
        cont_str_width = textwidth(continuation_char)

        if add_space_in_continuation_char
            cont_str_width += 1
        end

        Δ += cont_str_width

        # If we are left with no space, then we must crop the entire string.
        (Δ > str_width) && return str_width
    end

    return Δ
end

"""
    fit_string_in_field(str::AbstractString, field_width::Int; kwargs...) -> String

Crop the string `str` to fit within a field of width `field_width`.

# Keywords

- `add_continuation_char::Bool`: If `true`, a continuation character is added to the fitted
    string when cropping is needed. Its width is reserved when computing the crop.
    (**Default** = `true`)
- `add_space_in_continuation_char::Bool`: If `true`, a space is added before the
    continuation character if `crop_side` is `:right`, or after the continuation character
    if `crop_side` is `:left`. It has no effect if the continuation character is not added.
    (**Default** = `false`)
- `continuation_char::Char`: The continuation character to add if the string is cropped.
    (**Default** = `…`)
- `crop_side::Symbol`: Select from which side the characters must be removed to fit the
    string into the field. It can be `:right` or `:left`.
    (**Default** = `:right`)
- `field_margin::Int`: Number of columns left blank at the cropped side of the field if the
    string must be cropped. A string that fits in the field is returned unchanged.
    (**Default** = 0)
- `keep_escape_seq::Bool`: If `true`, the ANSI escape sequences found in the cropped part
    will be kept.
    (**Default** = `true`)
- `printable_string_width::Int`: Provide the printable string width to reduce the
    computational burden. If this parameter is lower than 0, the printable width is computed
    internally.
    (**Default** = -1)

# Extended Help

## Examples

```julia-repl
julia> fit_string_in_field("This is a very long string for a very small field", 10)
"This is a…"

julia> fit_string_in_field(
           "This is a very long string for a very small field",
           10;
           crop_side = :left
       )
"…all field"
```
"""
function fit_string_in_field(
    str::AbstractString,
    field_width::Int;
    add_continuation_char::Bool = true,
    add_space_in_continuation_char::Bool = false,
    continuation_char::Char = '…',
    crop_side::Symbol = :right,
    field_margin::Int = 0,
    keep_escape_seq::Bool = true,
    printable_string_width::Int = -1,
)
    if (crop_side != :right) && (crop_side != :left)
        throw(
            ArgumentError(
                "`crop_side` must be `:right` or `:left`, but it is `:$crop_side`."
            ),
        )
    end

    str_width = if printable_string_width < 0
        printable_textwidth(str)
    else
        printable_string_width
    end

    # A field cannot have a negative width, and the margin cannot enlarge the field.
    field_width  = max(field_width, 0)
    field_margin = max(field_margin, 0)

    # If the string fits in the field, nothing must be done. Notice that the margin is
    # considered only if the string must be cropped.
    (str_width ≤ field_width) && return String(str)

    # Width available for the cropped string.
    available_width = field_width - field_margin

    # If the continuation character does not fit in the available width, we must crop the
    # string without it. Otherwise, the returned string would be wider than the field.
    # Notice that this also covers the case of a field with no width, in which nothing but
    # the ANSI escape sequences can be written.
    if add_continuation_char
        continuation_width =
            textwidth(continuation_char) + (add_space_in_continuation_char ? 1 : 0)

        (available_width < continuation_width) && (add_continuation_char = false)
    end

    # The space is written next to the continuation character. Hence, there is no space if
    # there is no continuation character.
    add_continuation_char || (add_space_in_continuation_char = false)

    crop = crop_width_to_fit_string_in_field(
        str,
        available_width;
        add_continuation_char,
        add_space_in_continuation_char,
        continuation_char,
        printable_string_width = str_width,
    )

    cont_str = add_continuation_char ? string(continuation_char) : ""
    spc_str  = add_space_in_continuation_char ? " " : ""

    # == Crop From the Right ===============================================================

    if crop_side == :right
        cropped_str, ansi = right_crop(
            str, crop; keep_escape_seq, printable_string_width = str_width
        )

        add_space_in_continuation_char && return "$cropped_str $cont_str$ansi"

        return "$cropped_str$cont_str$ansi"

        # == Crop From the Left ========================================================

    else
        ansi, cropped_str = left_crop(str, crop; keep_escape_seq)

        add_space_in_continuation_char && return "$ansi$cont_str $cropped_str"

        return "$ansi$cont_str$cropped_str"
    end
end

"""
    left_crop(str::AbstractString, crop_width::Int; kwargs...) -> String, String

Return two strings obtained by cropping the left characters of `str` so that its printable
width is reduced by `crop_width` display units.

# Keywords

- `keep_escape_seq::Bool`: If `false`, the ANSI escape sequences in the cropped part will
    not be computed. In this case, the first argument returned is always empty.
    (**Default** = `true`)

# Returns

- `String`: ANSI escape sequences (non-printable string) in the cropped part.
- `String`: Cropped string.

# Extended Help

## Examples

```julia-repl
julia> left_crop("\\e[1mPlease, crop this string.", 8)
("\\e[1m", "crop this string.")
```
"""
function left_crop(str::AbstractString, crop_width::Int; keep_escape_seq::Bool = true)
    str      = _native_string(str)
    buf_ansi = IOBuffer()
    buf_str  = IOBuffer(; sizehint = clamp(sizeof(str) - crop_width, 0, sizeof(str)))
    state    = :text

    # Last character that was cropped, and whether the characters attached to it, like its
    # combining marks, must still be dropped.
    previous      = '\0'
    drop_attached = false

    index      = firstindex(str)
    last_index = ncodeunits(str)

    while index ≤ last_index
        i = index
        c, index = iterate(str, i)

        if crop_width ≤ 0
            # The characters without width that are attached to the last cropped one must
            # be cropped with it. Otherwise, they would be attached to whatever precedes
            # the cropped string.
            if drop_attached && _is_attached_character(previous, c)
                previous = c
                continue
            end

            # Nothing else must be cropped. Hence, the rest of the string is written at
            # once instead of character by character.
            write(buf_str, SubString(str, i))
            break
        end

        state = _next_string_state(c, state)

        # If we are not in a text section, just write the character to the ANSI buffer.
        if state != :text
            keep_escape_seq && write(buf_ansi, c)
            continue
        end

        crop_width -= textwidth(c)
        previous    = c

        # If `crop_width` is negative, it means that we have a character that occupies
        # more than one column. In this case, we fill the string with spaces.
        if crop_width < 0
            _write_padding(buf_str, -crop_width)
            crop_width = 0
        end

        drop_attached = crop_width == 0
    end

    return String(take!(buf_ansi)), String(take!(buf_str))
end

"""
    right_crop(str::AbstractString, crop_width::Int; kwargs...) -> String, String

Return two strings obtained by cropping characters from the right of `str` so that its
printable width is reduced by `crop_width` display units.

# Returns

- `String`: Cropped string.
- `String`: ANSI escape sequence (non-printable string) in the cropped part.

# Keywords

- `keep_escape_seq::Bool`: If `false`, the ANSI escape sequence in the cropped field will
    not be computed. In this case, the second argument returned is always empty.
    (**Default** = `true`)
- `printable_string_width::Int`: Provide the printable string width to reduce the
    computational burden. If this parameter is lower than 0, the printable width is computed
    internally. (**Default** = -1)

!!! warning

    If the keyword `keep_escape_seq` is set to `true`, all the string must be processed,
    which can lead to a substantial increase in computational time.

# Examples

```julia-repl
julia> right_crop("\\e[1mPlease, crop this \\e[0mstring.", 8)
("\\e[1mPlease, crop this", "\\e[0m")

julia> right_crop("\\e[1mPlease, crop this \\e[0mstring.", 8; keep_escape_seq = false)
("\\e[1mPlease, crop this", "")
```
"""
function right_crop(
    str::AbstractString,
    crop_width::Int;
    keep_escape_seq::Bool = true,
    printable_string_width::Int = -1,
)
    str      = _native_string(str)
    buf_ansi = IOBuffer()
    state    = :text

    str_width = if printable_string_width < 0
        printable_textwidth(str)
    else
        printable_string_width
    end

    # A negative crop width does not crop anything.
    remaining_chars = str_width - max(crop_width, 0)

    # The cropped string is the beginning of `str` up to its last kept character, whose
    # index is stored here, followed by the spaces that replace a wide character that could
    # not be entirely kept. Hence, it is not written character by character.
    last_kept = 0
    padding   = 0

    # Last character that was kept, and whether the characters attached to it, like its
    # combining marks, must still be kept.
    previous      = '\0'
    keep_attached = false

    index      = firstindex(str)
    last_index = ncodeunits(str)

    while index ≤ last_index
        i = index
        c, index = iterate(str, i)

        state = _next_string_state(c, state)

        if remaining_chars <= 0
            # The characters without width that are attached to the last kept one must be
            # kept with it.
            if keep_attached && (state == :text) && _is_attached_character(previous, c)
                last_kept = i
                previous  = c
                continue
            end

            keep_attached = false

            !keep_escape_seq && break
            state != :text && write(buf_ansi, c)
            continue
        end

        # The escape sequences before the crop point are kept.
        if state != :text
            last_kept = i
            continue
        end

        remaining_chars -= textwidth(c)

        # If `remaining_chars` is negative, it means that we have a character that
        # occupies more than one column. In this case, we fill the string with
        # spaces.
        if remaining_chars < 0
            padding         = -remaining_chars
            remaining_chars = 0
            keep_attached   = false
            continue
        end

        last_kept     = i
        previous      = c
        keep_attached = true
    end

    cropped_str = String(SubString(str, firstindex(str), last_kept))
    (padding > 0) && (cropped_str *= " "^padding)

    return cropped_str, String(take!(buf_ansi))
end
