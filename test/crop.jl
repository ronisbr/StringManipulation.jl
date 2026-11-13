## Description #############################################################################
#
# Tests related to the string cropping.
#
############################################################################################

@testset "Left Cropping" begin
    str = "Test 😅 \e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m"

    expected = "😅 \e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m"
    cropped_str = *(left_crop(str, 5)...)
    @test cropped_str == expected

    expected = "  \e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m"
    cropped_str = *(left_crop(str, 6)...)
    @test cropped_str == expected

    expected = "\e[38;5;231;48;5;243mst 😅 \e[38;5;201;48;5;243mTest\e[0m"
    cropped_str = *(left_crop(str, 10)...)
    @test cropped_str == expected

    expected = "\e[38;5;231;48;5;243m\e[38;5;201;48;5;243mest\e[0m"
    cropped_str = *(left_crop(str, 17)...)
    @test cropped_str == expected

    ansi_escape_seq, ~ = left_crop(str, 17)
    @test ansi_escape_seq == "\e[38;5;231;48;5;243m\e[38;5;201;48;5;243m"

    # == Hyperlinks (OSC 8) ================================================================

    str = "\e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test Test"

    expected_left = "\e]8;;https://ronanarraes.com\e\\"
    expected_right = "y Website\e]8;;\e\\ Test Test"
    r = left_crop(str, 1)

    @test first(r) == expected_left
    @test last(r) == expected_right

    str = "\e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test Test"

    expected_left = "\e]8;;https://ronanarraes.com\e\\\e]8;;\e\\"
    expected_right = "est Test"
    r = left_crop(str, 12)

    @test first(r) == expected_left
    @test last(r) == expected_right

    str = "Test \e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test Test"

    expected_left = ""
    expected_right = "t \e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test Test"
    r = left_crop(str, 3)

    @test first(r) == expected_left
    @test last(r) == expected_right
end

@testset "Fit Field" begin
    str = "Test 😅 \e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m"
    printable_string_width = printable_textwidth(str)

    # Cropping from The Right
    # ======================================================================================

    cropped_str = fit_string_in_field(str, 8)
    expected = "Test 😅…\e[38;5;231;48;5;243m\e[38;5;201;48;5;243m\e[0m"
    @test cropped_str == expected

    cropped_str = fit_string_in_field(str, 8; printable_string_width)
    expected = "Test 😅…\e[38;5;231;48;5;243m\e[38;5;201;48;5;243m\e[0m"
    @test cropped_str == expected

    cropped_str = fit_string_in_field(str, 8; add_space_in_continuation_char = true)
    expected = "Test   …\e[38;5;231;48;5;243m\e[38;5;201;48;5;243m\e[0m"
    @test cropped_str == expected

    cropped_str = fit_string_in_field(
        str, 8; add_space_in_continuation_char = true, keep_escape_seq = false
    )
    expected = "Test   …"
    @test cropped_str == expected

    # Cropping from The Left
    # ======================================================================================

    cropped_str = fit_string_in_field(str, 8; crop_side = :left)
    expected = "\e[38;5;231;48;5;243m…😅 \e[38;5;201;48;5;243mTest\e[0m"
    @test cropped_str == expected

    cropped_str = fit_string_in_field(str, 8; crop_side = :left, printable_string_width)
    expected = "\e[38;5;231;48;5;243m…😅 \e[38;5;201;48;5;243mTest\e[0m"
    @test cropped_str == expected

    cropped_str = fit_string_in_field(
        str, 8; add_space_in_continuation_char = true, crop_side = :left
    )
    expected = "\e[38;5;231;48;5;243m…   \e[38;5;201;48;5;243mTest\e[0m"
    @test cropped_str == expected

    # == Hyperlinks (OSC 8) ================================================================

    str = "\e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test Test"

    expected = "\e]8;;https://ronanarraes.com\e\\My W …\e]8;;\e\\"
    cropped_str = fit_string_in_field(
        str, 6; add_space_in_continuation_char = true, crop_side = :right
    )

    @test cropped_str == expected

    expected = "\e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ T …"

    cropped_str = fit_string_in_field(
        str, 14; add_space_in_continuation_char = true, crop_side = :right
    )

    @test cropped_str == expected

    expected = "\e]8;;https://ronanarraes.com\e\\\e]8;;\e\\… Test"

    cropped_str = fit_string_in_field(
        str, 6; add_space_in_continuation_char = true, crop_side = :left
    )

    @test cropped_str == expected

    expected = "\e]8;;https://ronanarraes.com\e\\… e\e]8;;\e\\ Test Test"

    cropped_str = fit_string_in_field(
        str, 13; add_space_in_continuation_char = true, crop_side = :left
    )

    @test cropped_str == expected
end

@testset "Right Cropping" begin
    str = "Test 😅 \e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m"

    expected = "Test 😅 \e[38;5;231;48;5;243mTest 😅\e[38;5;201;48;5;243m\e[0m"
    cropped_str = *(right_crop(str, 5)...)
    @test cropped_str == expected

    expected = "Test 😅 \e[38;5;231;48;5;243mTest  \e[38;5;201;48;5;243m\e[0m"
    cropped_str = *(right_crop(str, 6)...)
    @test cropped_str == expected

    expected = "Test 😅\e[38;5;231;48;5;243m\e[38;5;201;48;5;243m\e[0m"
    cropped_str = *(right_crop(str, 13)...)
    @test cropped_str == expected

    expected = "Test  \e[38;5;231;48;5;243m\e[38;5;201;48;5;243m\e[0m"
    cropped_str = *(right_crop(str, 14)...)
    @test cropped_str == expected

    ~, ansi_escape_seq = right_crop(str, 14)
    @test ansi_escape_seq == "\e[38;5;231;48;5;243m\e[38;5;201;48;5;243m\e[0m"

    # Test passing the string printable width.
    printable_string_width = printable_textwidth(str)
    expected = "Test 😅 \e[38;5;231;48;5;243mTest 😅\e[38;5;201;48;5;243m\e[0m"
    cropped_str = *(right_crop(str, 5; printable_string_width)...)
    @test cropped_str == expected

    # == Hyperlinks (OSC 8) ================================================================

    str = "\e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test Test"

    expected_left = "\e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test"
    expected_right = ""
    r = right_crop(str, 5)

    @test first(r) == expected_left
    @test last(r) == expected_right

    str = "\e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test Test"

    expected_left = "\e]8;;https://ronanarraes.com\e\\My Websi"
    expected_right = "\e]8;;\e\\"
    r = right_crop(str, 12)

    @test first(r) == expected_left
    @test last(r) == expected_right

    r = right_crop(str, 12; keep_escape_seq = false)
    @test first(r) == expected_left
    @test last(r) == ""

    str = "Test \e]8;;https://ronanarraes.com\e\\My Website\e]8;;\e\\ Test Test"

    expected_left = "Test"
    expected_right = "\e]8;;https://ronanarraes.com\e\\\e]8;;\e\\"
    r = right_crop(str, 21)

    @test first(r) == expected_left
    @test last(r) == expected_right
end

@testset "Corner Cases" begin
    str = "Test 😅 \e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m"
    cropped_str = fit_string_in_field(str, 25)
    @test cropped_str == str

    # A field with no width cannot hold the continuation character. Only the ANSI escape
    # sequences, which have no printable width, can be kept.
    expected = "\e[38;5;231;48;5;243m\e[38;5;201;48;5;243m\e[0m"
    cropped_str = fit_string_in_field(str, 0)
    @test cropped_str == expected

    expected = ""
    cropped_str = fit_string_in_field(str, 0; keep_escape_seq = false)
    @test cropped_str == expected

    # An invalid `crop_side` must be rejected instead of silently cropping from the left.
    @test_throws ArgumentError fit_string_in_field("abcdef", 3; crop_side = :rigth)

    # The result must never be wider than the field.
    for field_width in -3:5
        for kwargs in (
            (;),
            (; crop_side = :left),
            (; add_space_in_continuation_char = true),
            (; continuation_char = '…', add_space_in_continuation_char = true),
        )
            result = fit_string_in_field("Test 😅 string", field_width; kwargs...)
            @test printable_textwidth(result) ≤ max(field_width, 0)
        end
    end

    # The same must hold with a margin and without the continuation character, and a
    # string that fits in the field must not be modified.
    str = "Test 😅 string"

    for field_width in -3:20, field_margin in -2:16, crop_side in (:right, :left)
        for kwargs in (
            (;),
            (; add_space_in_continuation_char = true),
            (; add_continuation_char = false),
            (; add_continuation_char = false, add_space_in_continuation_char = true),
        )
            result = fit_string_in_field(
                str, field_width; crop_side, field_margin, kwargs...
            )

            if printable_textwidth(str) ≤ field_width
                @test result == str
            else
                available_width = max(field_width, 0) - max(field_margin, 0)
                @test printable_textwidth(result) ≤ max(available_width, 0)
            end
        end
    end

    @test fit_string_in_field("abcdefgh", 4; add_continuation_char = false) == "abcd"
    @test fit_string_in_field(
        "abcdefgh", 4; add_continuation_char = false, add_space_in_continuation_char = true
    ) == "abcd"
    @test fit_string_in_field("abc", 1; field_margin = 3) == ""
    @test fit_string_in_field("abcdef", 6; field_margin = 1) == "abcdef"
    @test fit_string_in_field("abcdefg", 6; field_margin = 1) == "abcd…"
    @test fit_string_in_field("abcdefg", 6; field_margin = -2) == "abcde…"
    @test fit_string_in_field("abc", typemin(Int)) == ""
end

@testset "Combining Characters" begin
    # A combining mark has no width and occupies the column of its base character. Hence,
    # they must be kept or cropped together.
    @test right_crop("e\u0301", 0) == ("e\u0301", "")
    @test right_crop("ae\u0301bcd", 3) == ("ae\u0301", "")
    @test right_crop("ae\u0301\u0302bcd", 3) == ("ae\u0301\u0302", "")
    @test right_crop("ae\u0301bcd", 4) == ("a", "")
    @test right_crop("ae\u0301\e[1mbcd", 3) == ("ae\u0301", "\e[1m")
    @test right_crop("ae\u0301bcd", 3; keep_escape_seq = false) == ("ae\u0301", "")

    @test left_crop("e\u0301abc", 1) == ("", "abc")
    @test left_crop("e\u0301\u0302abc", 1) == ("", "abc")
    @test left_crop("ae\u0301bc", 1) == ("", "e\u0301bc")
    @test left_crop("\e[1me\u0301\e[4mabc", 1) == ("\e[1m", "\e[4mabc")

    # The marks of a wide character that was replaced by spaces are dropped.
    @test left_crop("你\u0301abc", 1) == ("", " abc")
    @test right_crop("ab你\u0301", 1) == ("ab ", "")

    @test fit_string_in_field("ae\u0301bcd", 3) == "ae\u0301…"
    @test fit_string_in_field("abce\u0301defg", 5; crop_side = :left) == "…defg"

    # The control characters have no width, but they are not attached to any character.
    @test right_crop("a\nb", 1) == ("a", "")
    @test left_crop("a\nb", 1) == ("", "\nb")
end

@testset "Huge Crop Width" begin
    # The crop width is selected by the caller. Hence, it must not be used to size the
    # buffers without being limited by the size of the string.
    @test left_crop("abc", -10^15) == ("", "abc")
    @test right_crop("abc", -10^15) == ("abc", "")
    @test left_crop("abc", typemin(Int)) == ("", "abc")
    @test right_crop("abc", typemin(Int)) == ("abc", "")
    @test left_crop("abc", typemax(Int)) == ("", "")
    @test right_crop("abc", typemax(Int)) == ("", "")
end
