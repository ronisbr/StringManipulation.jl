## Description #############################################################################
#
# Tests related to the ANSI escape sequences.
#
############################################################################################

@testset "Parsing ANSI Strings" begin
    str = "Test \e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m End"

    parsed = parse_ansi_string(str)

    @test length(parsed) == 4
    @test parsed[1] == ("Test " => Decoration())
    @test parsed[2] ==
        ("Test 😅 " => Decoration(; foreground = "38;5;231", background = "48;5;243"))
    @test parsed[3] ==
        ("Test" => Decoration(; foreground = "38;5;201", background = "48;5;243"))
    @test parsed[4] == (" End" => Decoration(; reset = true))

    str = "Test \e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m"

    parsed = parse_ansi_string(str)

    @test length(parsed) == 4
    @test parsed[1] == ("Test " => Decoration())
    @test parsed[2] ==
        ("Test 😅 " => Decoration(; foreground = "38;5;231", background = "48;5;243"))
    @test parsed[3] ==
        ("Test" => Decoration(; foreground = "38;5;201", background = "48;5;243"))
    @test parsed[4] == ("" => Decoration(; reset = true))

    str = "\e[38;5;231;48;5;243mTest 😅 \e[38;5;201;48;5;243mTest\e[0m"

    parsed = parse_ansi_string(str)

    @test length(parsed) == 3
    @test parsed[1] ==
        ("Test 😅 " => Decoration(; foreground = "38;5;231", background = "48;5;243"))
    @test parsed[2] ==
        ("Test" => Decoration(; foreground = "38;5;201", background = "48;5;243"))
    @test parsed[3] == ("" => Decoration(; reset = true))
end

@testset "Malformed Extended ANSI Colors" begin
    parse_code(code) = StringManipulation._parse_ansi_decoration_code(Decoration(), code)

    for code in ("\e[38;?m", "\e[38;:m", "\e[38;5;:m")
        @test parse_decoration(code) == Decoration()
    end
    @test parse_decoration("\e[48;?;1m").bold == StringManipulation.active
    @test parse_decoration("\e[48;5;:;3m").italic == StringManipulation.active

    # Malformed and unsupported modes are ignored without hiding later SGR tokens.
    @test parse_code("38;invalid;1").bold == StringManipulation.active
    @test parse_code("48;;3").italic == StringManipulation.active
    @test parse_code("38;999;4").underline == StringManipulation.active

    # Malformed 256-color values are ignored for both foreground and background.
    decoration = parse_code("38;5;invalid;1;48;5;;3")
    @test decoration.foreground == ""
    @test decoration.background == ""
    @test decoration.bold == StringManipulation.active
    @test decoration.italic == StringManipulation.active

    overflow = "999999999999999999999999999999999999999999999999999999999999"
    decoration = parse_code("38;5;$overflow;4;48;5;$overflow;7")
    @test decoration.foreground == ""
    @test decoration.background == ""
    @test decoration.underline == StringManipulation.active
    @test decoration.reversed == StringManipulation.active

    # Each malformed RGB component is ignored, and parsing resumes after the RGB tuple.
    @test parse_code("38;2;bad;20;30;1").bold == StringManipulation.active
    @test parse_code("38;2;10;;30;3").italic == StringManipulation.active
    @test parse_code("48;2;10;20;bad;4").underline == StringManipulation.active
    @test parse_code("48;2;$overflow;20;30;7").reversed == StringManipulation.active

    # Missing components terminate cleanly and preserve the current decoration.
    current = Decoration(; foreground = "32", background = "44")
    for code in ("38", "38;5", "38;2;1;2", "48", "48;5", "48;2;1;2")
        @test StringManipulation._parse_ansi_decoration_code(current, code) == current
    end

    # Valid extended colors retain their existing behavior.
    decoration = parse_code("38;5;231;48;2;216;210;203")
    @test decoration.foreground == "38;5;231"
    @test decoration.background == "48;2;216;210;203"
end

@testset "Extended Colors With Leading Zeros" begin
    # The parameters are always stored without leading zeros, even if they are copied from
    # the sequence when they have none.
    @test parse_decoration("\e[38;5;201m").foreground == "38;5;201"
    @test parse_decoration("\e[038;05;0201m").foreground == "38;5;201"
    @test parse_decoration("\e[48;2;1;2;3m").background == "48;2;1;2;3"
    @test parse_decoration("\e[48;2;001;02;3m").background == "48;2;1;2;3"
    @test parse_decoration("\e[1;38;5;0;4m").foreground == "38;5;0"
    @test parse_decoration("\e[38;5;7;48;2;0;0;0m") ==
        Decoration(; foreground = "38;5;7", background = "48;2;0;0;0")
    @test parse_decoration("\e[031;0107m") ==
        Decoration(; foreground = "31", background = "107")
end

@testset "SGR Parameter Scanning" begin
    parse_code(code) = StringManipulation._parse_ansi_decoration_code(Decoration(), code)

    # A parameter is only valid if it is composed of digits. Anything else must be skipped
    # without hiding the parameters that follow it.
    @test parse_code("48;5;-1").background == ""
    @test parse_code("1 ;3").italic == StringManipulation.active
    @test parse_code("38;5; 1;7").reversed == StringManipulation.active

    # Leading zeros must be handled like any other number.
    @test parse_code("007").reversed == StringManipulation.active
    @test parse_code("038;5;231").foreground == "38;5;231"

    # Scanning the parameters instead of splitting them made the amount allocated
    # independent of how many parameters the code has. Notice that we must not require zero
    # allocations here: the returned `Decoration` is not an `isbits` type, so whether its
    # allocation is elided depends on the Julia version.
    sgr_allocations(d, code) =
        @allocated StringManipulation._parse_ansi_decoration_code(d, code)

    decoration = Decoration()
    codes = ("0", "1", "22;24", "22;24;27;23;1;3;4;7")

    # Warm up so that the compilation is not measured.
    for code in codes
        sgr_allocations(decoration, code)
    end

    baseline = sgr_allocations(decoration, first(codes))

    for code in codes
        @test sgr_allocations(decoration, code) == baseline
    end
end

@testset "Faint and Strikethrough" begin
    decoration = parse_decoration("\e[2;9m")
    @test decoration.faint == StringManipulation.active
    @test decoration.strikethrough == StringManipulation.active
    @test decoration.bold == StringManipulation.unchanged
    @test String(decoration) == "\e[2;9m"

    # The code 22 selects the normal intensity, which turns off both the bold and the faint.
    decoration = parse_decoration("\e[1;2m\e[22m")
    @test decoration.bold == StringManipulation.inactive
    @test decoration.faint == StringManipulation.inactive
    @test String(decoration) == "\e[22m"

    decoration = parse_decoration("\e[22;1m")
    @test decoration.bold == StringManipulation.active
    @test decoration.faint == StringManipulation.inactive
    @test String(decoration) == "\e[22;1m"

    @test parse_decoration("\e[29m").strikethrough == StringManipulation.inactive
    @test String(parse_decoration("\e[9;29m")) == "\e[29m"

    # A reset clears both attributes.
    decoration = parse_decoration("\e[2;9;0m")
    @test decoration.faint == StringManipulation.unchanged
    @test decoration.strikethrough == StringManipulation.unchanged
    @test decoration.reset

    # The attributes are preserved by the functions that rebuild the decorations.
    str = "\e[2mfaint\e[22m \e[9mstruck\e[29m end"
    parsed = parse_ansi_string(str)
    @test parsed[1][2].faint == StringManipulation.active
    @test parsed[2][2].faint == StringManipulation.inactive
    @test parsed[3][2].strikethrough == StringManipulation.active
    @test parsed[4][2].strikethrough == StringManipulation.inactive
    @test right_crop(str, 4) == ("\e[2mfaint\e[22m \e[9mstruck", "\e[29m")
    @test split_string(str, 8) == ("\e[2mfaint\e[22m \e[9mst", "ruck\e[29m end")
end

@testset "Reset Followed by Other Codes" begin
    # A reset must not discard the codes that follow it in the same sequence.
    @test String(parse_decoration("\e[0;31m")) == "\e[0;31m"
    @test String(parse_decoration("\e[0m")) == "\e[0m"

    # A code before the reset must be discarded.
    @test String(parse_decoration("\e[1;0;4m")) == "\e[0;4m"

    decoration = parse_decoration("\e[0;31m")
    @test decoration.reset
    @test decoration.foreground == "31"
end

@testset "Omitted SGR Parameters" begin
    # ECMA-48 states that an omitted parameter takes its default value, 0 for SGR.
    @test String(parse_decoration("\e[m")) == "\e[0m"
    @test parse_decoration("\e[m").reset
    @test String(parse_decoration("\e[;31m")) == "\e[0;31m"
end

@testset "Non-SGR CSI Sequences" begin
    # Only the sequences terminated by `m` change the decoration.
    for code in ("\e[1A", "\e[0K", "\e[2J", "\e[3J", "\e[1;1H", "\e[4G", "\e[K")
        decoration = parse_decoration(code)
        @test decoration == Decoration()
        @test String(decoration) == ""
    end

    # A cursor movement between two SGR sequences must not disturb them.
    @test parse_decoration("\e[1m\e[1A\e[31m").bold == StringManipulation.active
    @test parse_decoration("\e[1m\e[1A\e[31m").foreground == "31"

    # They also must not be counted as printable text.
    @test printable_textwidth("a\e[1Ab\e[0Kc") == 3

    # A sequence terminated by `m` whose parameters are private is not SGR.
    for code in ("\e[>4;2m", "\e[?1m", "\e[<31m", "\e[=7m")
        @test parse_decoration(code) == Decoration()
        @test printable_textwidth(code) == 0
    end

    @test parse_decoration("\e[1m\e[>4;2m").bold == StringManipulation.active
    @test parse_decoration("\e[1m\e[>4;2m").faint == StringManipulation.unchanged
end

@testset "Hyperlink Terminators" begin
    # An OSC 8 hyperlink can be terminated by either ST or BEL.
    bel = "\e]8;;http://a\aX\e]8;;\a"
    st  = "\e]8;;http://a\e\\X\e]8;;\e\\"

    @test remove_decorations(bel) == "X"
    @test remove_decorations(st) == "X"
    @test printable_textwidth(bel) == 1
    @test printable_textwidth(st) == 1

    @test parse_decoration("\e]8;;http://a\a").hyperlink_url == "http://a"
    @test parse_decoration("\e]8;;http://a\e\\").hyperlink_url == "http://a"
    @test parse_decoration("\e]8;;http://a\a").hyperlink_url_changed
    @test parse_decoration("\e]8;;\a").hyperlink_url == ""

    @test first(first(parse_ansi_string(bel))) == "X"
    @test first(first(parse_ansi_string(st))) == "X"

    # An unterminated hyperlink must not consume the following lines.
    @test occursin(
        "rest of text", join(first.(parse_ansi_string("\e]8;;bad\nrest of text")))
    )
end

@testset "Two-Character Escape Sequences" begin
    # An escape sequence with two characters, like the reverse index, ends at its second
    # character. Hence, the character after it is printable text.
    @test printable_textwidth("\eMabc") == 3
    @test printable_textwidth("x\e\\abc") == 4
    @test first.(parse_ansi_string("\eMabc")) == ["abc"]
    @test right_crop("ab\eMcd", 1) == ("ab\eMc", "")
    @test left_crop("\eMabcd", 1) == ("\eM", "bcd")
    @test split_string("ab\eMcd", 2) == ("ab\eM", "cd")
    @test highlight_search("\eMabc", r"b") == "\eMa\e[7mb\e[0mc"

    # Those sequences do not change the decoration.
    @test parse_decoration("\eM") == Decoration()
    @test parse_decoration("\eM;1m") == Decoration()
end

@testset "Abandoned Escape Sequences" begin
    # An escape character that cannot continue a sequence begins a new one.
    @test printable_textwidth("\e\e[1mabc") == 3
    @test printable_textwidth("\e[1\e[31mabc") == 3
    @test printable_textwidth("\e]8\e[31mabc") == 3
    @test parse_decoration("\e[1\e[31m") == Decoration(; foreground = "31")
    @test parse_ansi_string("\e\e[1mabc") == ["abc" => parse_decoration("\e[1m")]

    # The abandoned sequences are kept where they are when the matches are highlighted,
    # and they do not disturb the decoration that is restored after a match.
    @test highlight_search("a\eb\e[1mcd", r"c") == "a\eb\e[1m\e[7mc\e[0m\e[1md"
    @test highlight_search("ab\e]8;;bad\ncd\e[31", r"a") ==
        "\e[7ma\e[0mb\e]8;;bad\ncd\e[31"
end
