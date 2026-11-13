## Description #############################################################################
#
# Definition of types and structures.
#
############################################################################################

export Decoration

# == Decorations ===========================================================================

"""
    @enum DecorationState

State of a decoration attribute: `inactive` if it is turned off, `active` if it is turned
on, and `unchanged` if it is not modified.
"""
@enum DecorationState begin
    inactive  = 0
    active    = 1
    unchanged = 2
end

"""
    struct Decoration

Structure to hold the current decoration of a string.

# Fields

- `foreground::String`: SGR parameters of the foreground color, like `"31"` or
    `"38;2;255;0;0"`, or an empty string if it is unchanged.
- `background::String`: SGR parameters of the background color, like `"44"` or `"48;5;201"`,
    or an empty string if it is unchanged.
- `bold::DecorationState`: State of the bold attribute.
- `faint::DecorationState`: State of the faint attribute.
- `italic::DecorationState`: State of the italic attribute.
- `reversed::DecorationState`: State of the reverse video attribute.
- `underline::DecorationState`: State of the underline attribute.
- `strikethrough::DecorationState`: State of the strikethrough attribute.
- `reset::Bool`: `true` if the decoration resets the previous attributes.
- `hyperlink_url::String`: URL of the hyperlink, or an empty string if there is none.
- `hyperlink_url_changed::Bool`: `true` if the decoration changes the hyperlink.
"""
@kwdef struct Decoration
    foreground::String             = ""
    background::String             = ""
    bold::DecorationState          = unchanged
    faint::DecorationState         = unchanged
    italic::DecorationState        = unchanged
    reversed::DecorationState      = unchanged
    underline::DecorationState     = unchanged
    strikethrough::DecorationState = unchanged
    reset::Bool                    = false
    hyperlink_url::String          = ""
    hyperlink_url_changed::Bool    = false
end

"""
    Decoration(d::Decoration; kwargs...) -> Decoration

Create a copy of the decoration `d` replacing the fields passed as keyword arguments.

# Examples

```julia
julia> d = Decoration(; foreground = "31", reset = true);

julia> String(Decoration(d; reset = false))
"\\e[31m"
```
"""
function Decoration(
    d::Decoration;
    foreground::String             = d.foreground,
    background::String             = d.background,
    bold::DecorationState          = d.bold,
    faint::DecorationState         = d.faint,
    italic::DecorationState        = d.italic,
    reversed::DecorationState      = d.reversed,
    underline::DecorationState     = d.underline,
    strikethrough::DecorationState = d.strikethrough,
    reset::Bool                    = d.reset,
    hyperlink_url::String          = d.hyperlink_url,
    hyperlink_url_changed::Bool    = d.hyperlink_url_changed,
)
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
        hyperlink_url,
        hyperlink_url_changed,
    )
end
