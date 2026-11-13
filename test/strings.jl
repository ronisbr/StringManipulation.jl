## Description #############################################################################
#
# Tests related to the types of the input strings.
#
############################################################################################

@testset "Strings That Are Not a String" begin
    plain = "\e[1mThe é 你 quick\e[0m brown \e]8;;u\e\\fox\e]8;;\e\\ e\u0301 dog"

    # The characters of an annotated string are not `Char`s.
    styled = StringManipulation.StyledStrings.@styled_str("{red:abc} dé 你 e\u0301 xyz")

    functions = (
        str -> printable_textwidth(str),
        str -> printable_textwidth_per_line(str),
        str -> remove_decorations(str),
        str -> get_decorations(str),
        str -> get_and_remove_decorations(str),
        str -> parse_decoration(str),
        str -> update_decoration(Decoration(), str),
        str -> parse_ansi_string(str),
        str -> left_crop(str, 4),
        str -> right_crop(str, 4),
        str -> right_crop(str, 4; keep_escape_seq = false),
        str -> fit_string_in_field(str, 8),
        str -> fit_string_in_field(str, 8; crop_side = :left),
        str -> fit_string_in_field(str, 100),
        str -> split_string(str, 5),
        str -> align_string(str, 60, :c),
        str -> align_string(str, 60, :r; fill = true),
        str -> align_string(str, 2, :r),
        str -> align_string_per_line(str, 60, :c),
        str -> string_search(str, r"é|x"),
        str -> string_search_per_line(str, r"é|x"),
        str -> highlight_search(str, r"é|x"),
        str -> highlight_search([str], r"é|x"),
        str -> replace_default_background(str, "44"),
    )

    for str in (Test.GenericString(plain), SubString(plain, 1), styled), f in functions
        result = f(str)

        # The result must be the same as the one obtained with the equivalent `String`,
        # which also verifies that every returned string is a `String`.
        expected = f(String(str))
        @test result == expected
        @test typeof(result) == typeof(expected)
    end
end
