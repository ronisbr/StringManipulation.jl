## Description #############################################################################
#
# Tests related with string decorations.
#
############################################################################################

@testset "Copy a Decoration with Keywords" begin
    d = Decoration(;
        foreground = "31",
        bold = StringManipulation.active,
        reset = true,
        hyperlink_url = "https://ronanarraes.com",
        hyperlink_url_changed = true,
    )

    @test Decoration(d) === d
    @test Decoration(d; reset = false) == Decoration(;
        foreground = "31",
        bold = StringManipulation.active,
        hyperlink_url = "https://ronanarraes.com",
        hyperlink_url_changed = true,
    )
    @test Decoration(d; background = "44", bold = StringManipulation.inactive) ==
        Decoration(;
        foreground = "31",
        background = "44",
        bold = StringManipulation.inactive,
        reset = true,
        hyperlink_url = "https://ronanarraes.com",
        hyperlink_url_changed = true,
    )
    @test String(Decoration(d; reset = false, hyperlink_url_changed = false)) == "\e[31;1m"
end

@testset "Convert Decoration to String" begin
    d = Decoration(;
        foreground = "35", background = "48;5;243", underline = StringManipulation.active
    )

    expected = "\e[35;48;5;243;4m"
    result = String(d)
    @test result == expected

    d = Decoration(;
        foreground = "35", background = "48;5;243", underline = StringManipulation.inactive
    )

    expected = "\e[35;48;5;243;24m"
    result = String(d)
    @test result == expected

    d = Decoration(; foreground = "35", background = "", bold = StringManipulation.active)

    expected = "\e[35;1m"
    result = String(d)
    @test result == expected

    d = Decoration(; foreground = "35", background = "", bold = StringManipulation.inactive)

    expected = "\e[35;22m"
    result = String(d)
    @test result == expected

    d = Decoration(;
        foreground = "", background = "45", reversed = StringManipulation.active
    )

    expected = "\e[45;7m"
    result = String(d)
    @test result == expected

    d = Decoration(;
        foreground = "", background = "45", reversed = StringManipulation.inactive
    )

    expected = "\e[45;27m"
    result = String(d)

    @test result == expected

    d = Decoration(;
        foreground = "35",
        background = "45",
        bold = StringManipulation.active,
        italic = StringManipulation.active,
    )

    expected = "\e[35;45;1;3m"
    result = String(d)

    @test result == expected

    d = Decoration(;
        foreground = "35",
        background = "45",
        bold = StringManipulation.active,
        italic = StringManipulation.active,
        hyperlink_url = "https://ronanarraes.com",
        hyperlink_url_changed = false,
    )

    expected = "\e[35;45;1;3m"
    result = String(d)
    @test result == expected

    d = Decoration(;
        foreground = "35",
        background = "45",
        bold = StringManipulation.active,
        italic = StringManipulation.active,
        hyperlink_url = "https://ronanarraes.com",
        hyperlink_url_changed = true,
    )

    expected = "\e]8;;https://ronanarraes.com\e\\\e[35;45;1;3m"
    result = String(d)
    @test result == expected

    # == Faint and Strikethrough ===========================================================

    d = Decoration(;
        faint = StringManipulation.active, strikethrough = StringManipulation.active
    )
    @test String(d) == "\e[2;9m"

    d = Decoration(;
        faint = StringManipulation.inactive, strikethrough = StringManipulation.inactive
    )
    @test String(d) == "\e[22;29m"

    # The code 22 turns off both the bold and the faint. Hence, it must be written once, and
    # before the code that turns on the other attribute.
    d = Decoration(;
        bold = StringManipulation.inactive, faint = StringManipulation.inactive
    )
    @test String(d) == "\e[22m"

    d = Decoration(; bold = StringManipulation.active, faint = StringManipulation.inactive)
    @test String(d) == "\e[22;1m"

    d = Decoration(; bold = StringManipulation.inactive, faint = StringManipulation.active)
    @test String(d) == "\e[22;2m"

    d = Decoration(; bold = StringManipulation.active, faint = StringManipulation.active)
    @test String(d) == "\e[1;2m"
end

@testset "Drop Inactive Decorations" begin
    decoration = Decoration(;
        foreground    = "39",
        background    = "49",
        bold          = StringManipulation.inactive,
        faint         = StringManipulation.inactive,
        italic        = StringManipulation.inactive,
        underline     = StringManipulation.inactive,
        strikethrough = StringManipulation.inactive,
        reversed      = StringManipulation.inactive,
    )

    decoration = drop_inactive_properties(decoration)

    @test decoration === Decoration()

    decoration = Decoration(;
        faint = StringManipulation.active, strikethrough = StringManipulation.active
    )

    @test drop_inactive_properties(decoration) === decoration

    decoration = Decoration(;
        foreground = "39",
        background = "245",
        bold       = StringManipulation.inactive,
        italic     = StringManipulation.inactive,
        underline  = StringManipulation.inactive,
        reversed   = StringManipulation.inactive,
    )

    decoration = drop_inactive_properties(decoration)

    @test decoration === Decoration(; background = "245")
end

@testset "Get Decorations" begin
    str = "Test 😅 \e[38;5;231;48;5;243;3m\e]8;;https://ronanarraes.com\e\\Test 😅 \e[38;5;201;48;5;243;23mTest\e[0m"
    expected = "\e[38;5;231;48;5;243;3m\e]8;;https://ronanarraes.com\e\\\e[38;5;201;48;5;243;23m\e[0m"
    result = get_decorations(str)
    @test expected == result
end

@testset "Get and Remove Decorations" begin
    str = "Test 😅 \e[38;5;231;48;5;243;3m\e]8;;https://ronanarraes.com\e\\Test 😅 \e[38;5;201;48;5;243;23mTest\e[0m"
    expected_decorations = "\e[38;5;231;48;5;243;3m\e]8;;https://ronanarraes.com\e\\\e[38;5;201;48;5;243;23m\e[0m"
    expected_text = "Test 😅 Test 😅 Test"
    decorations, text = get_and_remove_decorations(str)
    @test expected_decorations == decorations
    @test expected_text === text
end

# Those tests are also used to verify the function `_parse_ansi_decoration_code`.
@testset "Parse Decorations" begin
    decoration = parse_decoration("\e[35m\e[48;5;243m\e[4;27m")

    @test decoration.foreground == "35"
    @test decoration.background == "48;5;243"
    @test decoration.underline == StringManipulation.active
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.inactive

    decoration = parse_decoration("\e[45;1;3m")

    @test decoration.foreground == ""
    @test decoration.background == "45"
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.active
    @test decoration.italic == StringManipulation.active
    @test decoration.reversed == StringManipulation.unchanged

    decoration = parse_decoration("\e[48;5;243;7;22;3m")

    @test decoration.foreground == ""
    @test decoration.background == "48;5;243"
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.inactive
    @test decoration.italic == StringManipulation.active
    @test decoration.reversed == StringManipulation.active

    decoration = parse_decoration("\e[39;49;1;7;23m")

    @test decoration.foreground == "39"
    @test decoration.background == "49"
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.active
    @test decoration.italic == StringManipulation.inactive
    @test decoration.reversed == StringManipulation.active

    decoration = parse_decoration("\e[92;103;24m")

    @test decoration.foreground == "92"
    @test decoration.background == "103"
    @test decoration.underline == StringManipulation.inactive
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged

    # Parse decorations with text in the middle.
    decoration = parse_decoration(
        "\e[35m\e[48;5;243;3mThis text should be discarded\e[4;27m"
    )

    @test decoration.foreground == "35"
    @test decoration.background == "48;5;243"
    @test decoration.underline == StringManipulation.active
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.active
    @test decoration.reversed == StringManipulation.inactive

    # Unsupported escape sequences.
    decoration = parse_decoration("\e]8")
    @test decoration === Decoration()

    # True-color mode.
    decoration = parse_decoration("\e[38;2;28;101;140;48;2;216;210;203mFirst decoration")

    @test decoration.foreground == "38;2;28;101;140"
    @test decoration.background == "48;2;216;210;203"
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
end

@testset "Remove Decorations" begin
    str = "Test 😅 \e[38;5;231;48;5;243;3m\e]8;;https://ronanarraes.com\e\\Test 😅 \e[38;5;201;48;5;243;23mTest\e[0m"
    expected = "Test 😅 Test 😅 Test"
    result = remove_decorations(str)
    @test expected == result

    str = "This string does not have decorations"
    result = remove_decorations(str)
    @test result == str
end

@testset "Replace the Default Background" begin
    str = "\e[35mThis is a \e[45;1mtest string with \e]8;;https://ronanarraes.com\e\\hyperlink\e]8;;\e\\ to \e[0mverify if \e[45mthe background \e[49;1mwas replaced correctly."
    exp = "\e[43m\e[35mThis is a \e[45;1mtest string with \e]8;;https://ronanarraes.com\e\\hyperlink\e]8;;\e\\ to \e[0m\e[43mverify if \e[45mthe background \e[43;1mwas replaced correctly.\e[49m"
    new = replace_default_background(str, "43")

    @test new == exp

    # The properties that are not related to the background must be preserved when the
    # default background is replaced.
    @test replace_default_background("\e[7;49mX\e[0mY", "44") ==
        "\e[44m\e[7mX\e[0m\e[44mY\e[49m"

    @test replace_default_background("A\e]8;;u\e\\\e[49mX\e[0mY", "44") ==
        "\e[44mA\e]8;;u\e\\\e[44mX\e[0m\e[44mY\e[49m"

    # The background must not be written twice in a row when nothing is written in between.
    @test replace_default_background("\e[49mX", "44") == "\e[44mX\e[49m"

    # An operating system command that is not a hyperlink must not disturb the others.
    @test replace_default_background("a\e]0;title\ab\e[49mc", "44") ==
        "\e[44ma\e]0;title\ab\e[44mc\e[49m"
    @test get_decorations("a\e]0;title\ab\e[49mc") == "\e]\e[49m"
    @test get_and_remove_decorations("a\e]0;title\ab\e[49mc") ==
        ("\e]\e[49m", "a0;title\abc")
    @test get_and_remove_decorations("é\e[1mé\e]8;;é\e\\é") == ("\e[1m\e]8;;é\e\\", "ééé")

    # The attributes that follow a reset in the same sequence must be preserved.
    @test replace_default_background("\e[0;31mabc", "43") ==
        "\e[43m\e[0m\e[43m\e[31mabc\e[49m"
    @test replace_default_background("\e[0;41mabc", "43") == "\e[43m\e[0m\e[43m\e[41mabc"
    @test replace_default_background("x\e[0;49;1my", "43") ==
        "\e[43mx\e[0m\e[43m\e[1my\e[49m"
    @test replace_default_background("x\e[0;1;31merror:\e[0m msg", "43") ==
        "\e[43mx\e[0m\e[43m\e[31;1merror:\e[0m\e[43m msg\e[49m"
end

@testset "Unterminated Escape Sequences" begin
    # A sequence that was never terminated must not disturb the ones after it.
    code = "\e]8;;url\n\e[31m"
    @test update_decoration(Decoration(), code).foreground == "31"
    @test update_decoration(Decoration(), code).hyperlink_url == ""
    @test !update_decoration(Decoration(), code).hyperlink_url_changed
    @test parse_decoration(code) == update_decoration(Decoration(), code)

    # The string and its views are parsed alike.
    code = "x\e[1;38;5;201m\e]8;;https://jul.ia/é\e\\y\e[4m"
    decoration = update_decoration(Decoration(), code)
    @test decoration.foreground == "38;5;201"
    @test decoration.bold == StringManipulation.active
    @test decoration.underline == StringManipulation.active
    @test decoration.hyperlink_url == "https://jul.ia/é"
    @test update_decoration(Decoration(), SubString(code, 2)) == decoration
    @test parse_decoration(SubString(code, 2)) == decoration
end

@testset "Update Decorations" begin

    # == Update Decorations Given a String =================================================

    decoration = Decoration()

    decoration = update_decoration(decoration, "\e[38;5;231m")
    @test decoration.foreground == "38;5;231"
    @test decoration.background == ""
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == false
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    decoration = update_decoration(decoration, "\e[48;5;243m")
    @test decoration.foreground == "38;5;231"
    @test decoration.background == "48;5;243"
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == false
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    decoration = update_decoration(decoration, "\e[4;27m")
    @test decoration.foreground == "38;5;231"
    @test decoration.background == "48;5;243"
    @test decoration.underline == StringManipulation.active
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.inactive
    @test decoration.reset == false
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    decoration = update_decoration(decoration, "\e[3m")
    @test decoration.foreground == "38;5;231"
    @test decoration.background == "48;5;243"
    @test decoration.underline == StringManipulation.active
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.active
    @test decoration.reversed == StringManipulation.inactive
    @test decoration.reset == false
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    decoration = update_decoration(decoration, "\e[0m")
    @test decoration.foreground == ""
    @test decoration.background == ""
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == true
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    decoration = update_decoration(decoration, "\e[33m")
    @test decoration.foreground == "33"
    @test decoration.background == ""
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == false
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    decoration = update_decoration(decoration, "\e[3m\e]8;;https://ronanarraes.com\e\\")
    @test decoration.foreground == "33"
    @test decoration.background == ""
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.active
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == false
    @test decoration.hyperlink_url == "https://ronanarraes.com"
    @test decoration.hyperlink_url_changed == true

    decoration = update_decoration(decoration, "\e[0m")
    @test decoration.foreground == ""
    @test decoration.background == ""
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == true
    @test decoration.hyperlink_url == "https://ronanarraes.com"
    @test decoration.hyperlink_url_changed == true

    decoration = update_decoration(decoration, "\e[1m\e]8;;\e\\")
    @test decoration.foreground == ""
    @test decoration.background == ""
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.active
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == false
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == true

    # Update decorations with text in the middle.
    decoration = Decoration()

    decoration = update_decoration(
        decoration, "\e[38;5;231mThis text should be discarded\e[48;5;243m"
    )
    @test decoration.foreground == "38;5;231"
    @test decoration.background == "48;5;243"
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == false
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    decoration = update_decoration(
        decoration, "This also should \e[23mbe discarded\e[4;27m"
    )
    @test decoration.foreground == "38;5;231"
    @test decoration.background == "48;5;243"
    @test decoration.underline == StringManipulation.active
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.inactive
    @test decoration.reversed == StringManipulation.inactive
    @test decoration.reset == false
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    # True-color mode.
    decoration = Decoration()
    decoration = update_decoration(
        decoration, "\e[38;2;28;101;140;48;2;216;210;203mFirst decoration"
    )

    @test decoration.foreground == "38;2;28;101;140"
    @test decoration.background == "48;2;216;210;203"
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    decoration = update_decoration(decoration, "\e[38;2;57;138;185;1mSecond decoration")

    @test decoration.foreground == "38;2;57;138;185"
    @test decoration.background == "48;2;216;210;203"
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.bold == StringManipulation.active
    @test decoration.italic == StringManipulation.unchanged
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    # == Update Decoration Using a New Decoration ==========================================

    decoration = Decoration(;
        foreground = "33",
        bold       = StringManipulation.active,
        italic     = StringManipulation.inactive,
        reversed   = StringManipulation.inactive,
    )

    new_decoration = Decoration(; background = "43", bold = StringManipulation.inactive)

    decoration = update_decoration(decoration, new_decoration)

    @test decoration.foreground == "33"
    @test decoration.background == "43"
    @test decoration.bold == StringManipulation.inactive
    @test decoration.italic == StringManipulation.inactive
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.reset == false
    @test decoration.reversed == StringManipulation.inactive
    @test decoration.hyperlink_url == ""
    @test decoration.hyperlink_url_changed == false

    new_decoration = Decoration(;
        background            = "43",
        bold                  = StringManipulation.inactive,
        hyperlink_url         = "https://ronanarraes.com",
        hyperlink_url_changed = true,
    )

    decoration = update_decoration(decoration, new_decoration)

    @test decoration.foreground == "33"
    @test decoration.background == "43"
    @test decoration.bold == StringManipulation.inactive
    @test decoration.italic == StringManipulation.inactive
    @test decoration.underline == StringManipulation.unchanged
    @test decoration.reset == false
    @test decoration.reversed == StringManipulation.inactive
    @test decoration.hyperlink_url == "https://ronanarraes.com"
    @test decoration.hyperlink_url_changed == true

    # A hyperlink that was not written yet must not be lost.
    new_decoration = Decoration(; bold = StringManipulation.active)
    decoration = update_decoration(decoration, new_decoration)

    @test decoration.bold == StringManipulation.active
    @test decoration.hyperlink_url == "https://ronanarraes.com"
    @test decoration.hyperlink_url_changed == true

    # A reset discards the attributes, but not the hyperlink.
    decoration = update_decoration(
        decoration, Decoration(; reset = true, italic = StringManipulation.active)
    )

    @test decoration.foreground == ""
    @test decoration.background == ""
    @test decoration.bold == StringManipulation.unchanged
    @test decoration.italic == StringManipulation.active
    @test decoration.reversed == StringManipulation.unchanged
    @test decoration.reset == true
    @test decoration.hyperlink_url == "https://ronanarraes.com"
    @test decoration.hyperlink_url_changed == true

    # Both methods must lead to the same escape sequence.
    decoration = Decoration(; foreground = "31", bold = StringManipulation.active)

    for code in ("\e[0m", "\e[0;4m", "\e[32;22m", "\e]8;;url\e\\\e[1m")
        @test String(update_decoration(decoration, parse_decoration(code))) ==
            String(update_decoration(decoration, code))
    end
end
