## Description #############################################################################
#
# Functions related to ANSI escape sequences.
#
############################################################################################

export parse_ansi_string

"""
    parse_ansi_string(str::AbstractString) -> Vector{Pair{String, Decoration}}

Parse the ANSI escape sequences in `str` and return a vector of pairs where each pair
contains a substring and its corresponding `Decoration`.
"""
function parse_ansi_string(str::AbstractString)
    str = _native_string(str)

    # Output vector with the string parts and their decoration.
    voutput = Pair{String, Decoration}[]

    # Store the current state of the string parsing.
    state = :text

    # Store the current decoration of the string, considering every complete escape
    # sequence found so far.
    decoration = Decoration()

    # Index of the first character of the token we are reading, or 0 if it has no
    # character yet, and index of the escape character of the sequence we are reading.
    token_start    = 0
    sequence_start = 0

    index = firstindex(str)

    while index ≤ ncodeunits(str)
        i = index
        c, index = iterate(str, i)

        state = _next_string_state(c, state)

        if state == :text
            (token_start == 0) && (token_start = i)
            continue
        end

        # We are starting a run of escape sequences. Hence, we must close the current
        # token, which is decorated by the sequences before it. Notice that nothing must be
        # pushed if the string begins with an escape sequence.
        if token_start != 0
            token = String(SubString(str, token_start, prevind(str, i)))
            push!(voutput, token => decoration)
            token_start = 0
        end

        if state == :escape_state_begin
            sequence_start = i

        elseif state == :escape_state_end
            decoration = _apply_escape_sequence(decoration, str, sequence_start, i)
        end
    end

    # The last token is always pushed, even if it is empty, because it carries the
    # decoration at the end of the string.
    token = token_start == 0 ? "" : String(SubString(str, token_start))
    push!(voutput, token => decoration)

    return voutput
end

############################################################################################
#                                    Private Functions                                     #
############################################################################################

"""
    _next_sgr_parameter(
        code::AbstractString,
        i::Int,
        require_value::Bool = false
    ) -> Int, Int, Bool

Read the SGR parameter of `code` that begins at the byte index `i`.

# Arguments

- `code::AbstractString`: Parameters of an SGR sequence.
- `i::Int`: Byte index where the parameter begins.
- `require_value::Bool`: If `true`, an omitted parameter is reported as not found instead of
    taking its default value. This is required by the arguments of the extended color
    modes, which are not defined by ECMA-48 and have no default.
    (**Default** = `false`)

# Returns

- `Int`: Value of the parameter, or 0 if it was omitted.
- `Int`: Byte index where the next parameter begins. It is past the end of `code` if this
    was the last parameter.
- `Bool`: `true` if a parameter was read. It is `false` if `i` is past the end of `code` or
    if the parameter is not a valid number, in which case the caller must skip it.
"""
function _next_sgr_parameter(code::AbstractString, i::Int, require_value::Bool = false)
    last_index = ncodeunits(code)

    (i > last_index + 1) && return 0, i, false

    value      = 0
    num_digits = 0
    valid      = true

    j = i
    while j ≤ last_index
        b = codeunit(code, j)
        (b == UInt8(';')) && break

        if UInt8('0') ≤ b ≤ UInt8('9')
            value = 10 * value + (b - UInt8('0'))
            num_digits += 1
        else
            valid = false
        end

        j += 1
    end

    # If the delimiter was not found, this was the last parameter and the next one begins
    # past the end of the string, ending the loop in the caller.
    next_index = j > last_index ? last_index + 2 : j + 1

    # ECMA-48 states that an omitted parameter takes its default value, which is 0 for SGR.
    # Hence, `\e[m` is equivalent to `\e[0m`, and so is any empty parameter. A parameter
    # with more digits than we can hold is reported as invalid.
    valid &= num_digits ≤ 9
    require_value && (valid &= num_digits > 0)

    return value, next_index, valid
end

"""
    _copy_sgr_parameters(
        code::AbstractString,
        first_index::Int,
        last_index::Int,
        canonical_length::Int
    ) -> Union{Nothing, String}

Return a copy of the SGR parameters of `code` from the byte index `first_index` to
`last_index` if they are written exactly like we write them, which has `canonical_length`
bytes, or `nothing` otherwise.

The parameters of an extended color, like `38;5;201`, are almost always written like that.
Copying them is much faster than converting each value to a string again.
"""
function _copy_sgr_parameters(
    code::AbstractString, first_index::Int, last_index::Int, canonical_length::Int
)
    # The parameters have only digits and separators. Hence, if they have the same length
    # as our representation, they are equal to it. They are longer if a value has leading
    # zeros.
    (last_index - first_index + 1 == canonical_length) || return nothing
    return String(SubString(code, first_index, last_index))
end

"""
    _parse_ansi_decoration_code(decoration::Decoration, code::AbstractString) -> Decoration

Parse the ANSI decoration `code`, which contains only the parameters of an SGR sequence, and
return the updated decoration given the initial `decoration`.
"""
function _parse_ansi_decoration_code(decoration::Decoration, code::AbstractString)
    # Unpack fields.
    foreground    = decoration.foreground
    background    = decoration.background
    bold          = decoration.bold
    faint         = decoration.faint
    italic        = decoration.italic
    underline     = decoration.underline
    strikethrough = decoration.strikethrough
    reversed      = decoration.reversed

    # `reset` must not be copied to other decorations. Hence, we need to reset it here.
    reset = false

    # We walk the parameters instead of splitting the code because the latter allocates a
    # vector for every escape sequence, which is the hottest path of this package.
    pos        = firstindex(code)
    last_index = ncodeunits(code)

    while pos ≤ last_index + 1
        # Index where the parameter being read begins.
        parameter_start = pos

        code_i, pos, found = _next_sgr_parameter(code, pos)
        found || continue

        if code_i == 0
            # If we have a reset, neglect all the configurations we have parsed so far,
            # except the hyperlinks. Notice that we must not stop here because the same
            # sequence can contain other codes after the reset, like in `\e[0;31m`.
            foreground    = ""
            background    = ""
            bold          = unchanged
            faint         = unchanged
            italic        = unchanged
            underline     = unchanged
            strikethrough = unchanged
            reversed      = unchanged
            reset         = true

        elseif code_i == 1
            bold = active

        elseif code_i == 2
            faint = active

        elseif code_i == 3
            italic = active

        elseif code_i == 4
            underline = active

        elseif code_i == 7
            reversed = active

        elseif code_i == 9
            strikethrough = active

        elseif code_i == 22
            # ECMA-48 defines the code 22 as the normal intensity, which turns off both the
            # bold and the faint attributes.
            bold  = inactive
            faint = inactive

        elseif code_i == 23
            italic = inactive

        elseif code_i == 24
            underline = inactive

        elseif code_i == 27
            reversed = inactive

        elseif code_i == 29
            strikethrough = inactive

        elseif (30 ≤ code_i ≤ 37) || (code_i == 39) || (90 ≤ code_i ≤ 97)
            foreground = @inbounds _SGR_COLOR_PARAMETERS[code_i]

        elseif (40 ≤ code_i ≤ 47) || (code_i == 49) || (100 ≤ code_i ≤ 107)
            background = @inbounds _SGR_COLOR_PARAMETERS[code_i]

            # 256-color and true-color (24-bit) support. Both the foreground (38) and the
            # background (48) use the same syntax, which takes additional parameters.
        elseif (code_i == 38) || (code_i == 48)
            is_foreground = code_i == 38

            color_type, pos, found_type = _next_sgr_parameter(code, pos, true)

            if found_type && (color_type == 5)
                # 256-color mode. In this case, we must have another parameter with the
                # color.
                color_code, pos, found_color = _next_sgr_parameter(code, pos, true)

                if found_color
                    color = _copy_sgr_parameters(
                        code,
                        parameter_start,
                        pos - 2,
                        ndigits(code_i) + 3 + ndigits(color_code),
                    )

                    isnothing(color) && (color = string(code_i, ";5;", color_code))
                    is_foreground ? (foreground = color) : (background = color)
                end

            elseif found_type && (color_type == 2)
                # True-color (24-bit) mode. In this case, we must have another three
                # parameters with the RGB color.
                color_r, pos, found_r = _next_sgr_parameter(code, pos, true)
                color_g, pos, found_g = _next_sgr_parameter(code, pos, true)
                color_b, pos, found_b = _next_sgr_parameter(code, pos, true)

                if found_r && found_g && found_b
                    color = _copy_sgr_parameters(
                        code,
                        parameter_start,
                        pos - 2,
                        ndigits(code_i) + 5 + ndigits(color_r) + ndigits(color_g) +
                        ndigits(color_b),
                    )

                    if isnothing(color)
                        color = string(code_i, ";2;", color_r, ";", color_g, ";", color_b)
                    end

                    is_foreground ? (foreground = color) : (background = color)
                end
            end
        end
    end

    return Decoration(
        foreground,
        background,
        bold,
        faint,
        italic,
        reversed,
        underline,
        strikethrough,
        reset,
        decoration.hyperlink_url,
        decoration.hyperlink_url_changed,
    )
end
