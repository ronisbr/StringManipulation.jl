StringManipulation.jl Changelog
===============================

Version 0.7.0
-------------

- ![BREAKING][badge-breaking] Remove `textview`, `TextViewLayout`, and the method of
  `string_search_per_line` that receives a layout. They were used only by TerminalPager.jl,
  which now renders its views by itself.
- ![Enhancement][badge-enhancement] Parse the escape sequences in place, without copying
  each one of them to a buffer, and write the decorations directly to the output. On a line
  with 300 bytes and 16 escape sequences, `parse_decoration` is six times faster,
  `parse_ansi_string` and `replace_default_background` are four times faster, and
  `highlight_search` is almost three times faster, with less than 10% of the allocations.
- ![Enhancement][badge-enhancement] Crop and split the strings without writing the kept text
  character by character, which makes `left_crop`, `right_crop`, `split_string`, and
  `fit_string_in_field` two to four times faster.
- ![Enhancement][badge-enhancement] Compute `printable_textwidth` of a string with escape
  sequences 2.5 times faster, which also speeds up the alignment functions.
- ![Enhancement][badge-enhancement] Reduce the loading time of the package by 40%.
- ![Enhancement][badge-enhancement] Accept any `AbstractString` in `update_decoration`,
  which ignores the text and applies each complete escape sequence.
- ![Bugfix][badge-bugfix] End the escape sequences with two characters, like the reverse
  index (`\eM`) and the string terminator (`\e\\`), at their second character. The next
  printable character was swallowed as if it were part of the sequence, so that the
  printable width was one column short and the crops moved that character to the escape
  sequences.
- ![Bugfix][badge-bugfix] Begin a new escape sequence at an escape character that cannot
  continue the sequence being read, like in `\e\e[1m`, instead of treating the new sequence
  as text. In addition, `highlight_search` keeps the sequences that were never terminated
  where they are instead of moving them.
- ![Bugfix][badge-bugfix] Apply the escape sequences that follow a hyperlink that was never
  terminated in `update_decoration`, like `parse_decoration` does.
- ![Bugfix][badge-bugfix] Ignore the CSI sequences terminated by `m` whose parameters are
  private, like the one that sets the key modifier options of XTerm (`\e[>4;2m`), instead of
  parsing them as SGR.
- ![Bugfix][badge-bugfix] Discard the attributes of the first decoration in
  `update_decoration(decoration, new)` if `new` resets them, and keep a hyperlink that was
  not written yet if `new` does not change it.
- ![Bugfix][badge-bugfix] Keep the attributes set after a reset in the same sequence, like
  the red foreground in `\e[0;31m`, in `replace_default_background`.
- ![Bugfix][badge-bugfix] Never return a string wider than the field in
  `fit_string_in_field`. A string that fits in the field was cropped if there was a margin
  and a continuation character, a string was not cropped if the margin was at least as large
  as its width, a negative margin enlarged the field, and the space of
  `add_space_in_continuation_char` was written without the continuation character.
- ![Bugfix][badge-bugfix] Keep the characters without width that are attached to the
  previous one, like the combining marks, with their base character in `left_crop`,
  `right_crop`, `split_string`, `fit_string_in_field`, and `highlight_search`.
- ![Bugfix][badge-bugfix] Keep the escape sequences that follow a wide character replaced by
  spaces at the split point after the space in the second string returned by `split_string`.
- ![Bugfix][badge-bugfix] Restore the decoration left by the previous lines after a
  highlight in the method of `highlight_search` that receives a vector of lines.
- ![Bugfix][badge-bugfix] Accept the strings whose characters are not `Char`s, like an
  `AnnotatedString` of StyledStrings.jl, which threw a `MethodError` in most functions, and
  always return a `String` from `align_string` and `remove_decorations`.
- ![Bugfix][badge-bugfix] Do not throw an `OutOfMemoryError` in `align_string_per_line` with
  a very large field, nor in `left_crop` and `right_crop` with a very negative crop width.
- ![Bugfix][badge-bugfix] Do not throw a `StackOverflowError` when converting to a
  `Decoration` a face whose color names faces that name each other.

Version 0.6.1
-------------

- ![Bugfix][badge-bugfix] Render a `Decoration` as a single SGR sequence, like `"\e[31;1m"`,
  instead of one sequence per attribute, like `"\e[31m\e[1m"`. The parameters and their
  order are unchanged, so that the result is equivalent, shorter, and identical to the
  sequence written by Crayons.jl for the same attributes.
- ![Feature][badge-feature] Add `Decoration(d::Decoration; kwargs...)`, which creates a copy
  of a decoration replacing the fields passed as keywords.
- ![Feature][badge-feature] Add `face_color_rgb`, which returns the 24-bit value of a color
  of a face of StyledStrings.jl, resolving the 16 terminal colors and the colors that name
  another face.
- ![Enhancement][badge-enhancement] Render the rows of a text view that need no highlight
  nor visual background without copying them, and write the ruler without allocating, which
  removes about 20 KB of allocations per frame of a 60 row view with the ruler.

Version 0.6.0
-------------

- ![BREAKING][badge-breaking] Add the fields `faint` and `strikethrough` to `Decoration`,
  which changes its positional constructor. The SGR codes 2, 9, 22, and 29 are now parsed
  and rendered, so that those attributes are preserved by the functions that rebuild the
  decorations, and the code 22 turns off both the bold and the faint, as ECMA-48 defines it.
- ![Feature][badge-feature] Add the constructor `Decoration(::StyledStrings.Face)`, which
  converts a face of StyledStrings.jl into the decoration that renders it, so that
  `String(Decoration(face))` is the escape sequence with the attributes of the face.
  StyledStrings.jl is now a dependency.

Version 0.5.0
-------------

- ![BREAKING][badge-breaking] Remove `convert(::Type{String}, ::Decoration)`, which
  invalidated every compiled call site of `convert(String, ::Any)` in Base and in other
  packages, increasing the load time of the entire session. Use the equivalent constructor
  `String(::Decoration)` instead.

Version 0.4.7
-------------

- ![Enhancement][badge-enhancement] Highlight the search matches of a line in a single pass,
  making `highlight_search` linear instead of quadratic in the number of matches.
- ![Enhancement][badge-enhancement] Compute `printable_textwidth` without building an
  undecorated copy of the string.
- ![Enhancement][badge-enhancement] Parse the SGR parameters without splitting them, which
  removes the allocations of the most common escape sequences.
- ![Enhancement][badge-enhancement] Reduce the allocations of `parse_ansi_string`,
  `split_string`, `align_string_per_line`, and the `TextViewLayout` construction.
- ![Enhancement][badge-enhancement] Add the keyword `keep_escape_seq` to `left_crop`, which
  `right_crop` already supported.
- ![Enhancement][badge-enhancement] Return a `String` from every code path of
  `align_string`, `align_string_per_line`, `fit_string_in_field`, and `highlight_search`,
  and remove two type instabilities in `textview`.
- ![Bugfix][badge-bugfix] Keep the codes that follow a reset in the same SGR sequence, so
  that `\e[0;31m` is no longer parsed as a bare `\e[0m`.
- ![Bugfix][badge-bugfix] Ignore the CSI sequences that are not SGR, so that a cursor
  movement or an erase no longer changes the decorations.
- ![Bugfix][badge-bugfix] Treat an omitted SGR parameter as the code 0, so that `\e[m`
  resets the decorations.
- ![Bugfix][badge-bugfix] Support the OSC 8 hyperlinks terminated by BEL, and stop an
  unterminated hyperlink from consuming the remaining text.
- ![Bugfix][badge-bugfix] Report the correct column in `string_search` when a match begins
  with a wide character, and stop throwing a `BoundsError` when the regex can match an empty
  string at the end.
- ![Bugfix][badge-bugfix] Preserve the reverse video and the hyperlink in
  `replace_default_background`.
- ![Bugfix][badge-bugfix] Clamp `end_line` in `highlight_search` instead of throwing a
  `BoundsError`.
- ![Bugfix][badge-bugfix] Never return a string wider than the field in
  `fit_string_in_field`, and reject an invalid `crop_side`.
- ![Bugfix][badge-bugfix] Fix the search highlighting and the title cropping in `textview`
  when the view width is unbounded.
- ![Bugfix][badge-bugfix] Exercise the ANSI parsing in the precompilation workload, which
  used a literal backslash instead of the escape character.
- ![Info][badge-info] Improve the documentation, the code style, and the repository guide.

Version 0.4.6
-------------

- ![Feature][badge-feature] Add `TextViewLayout` as an owned, read-only text snapshot for
  repeated viewport rendering and searching.
- ![Feature][badge-feature] Add `active_match_location` to select a `textview` search match
  by its line and within-line index.
- ![Enhancement][badge-enhancement] Accelerate prepared views with cached widths, sparse
  Unicode and ANSI checkpoints, compact ANSI metadata, and sparse match counting.
- ![Bugfix][badge-bugfix] Preserve wide and zero-width Unicode characters, ANSI resets, and
  hyperlinks at prepared viewport boundaries.

Version 0.4.5
-------------

- ![Feature][badge-feature] Add an option to hide the title lines in `textview`.
- ![Enhancement][badge-enhancement] Optimize `textview` rendering.
- ![Enhancement][badge-enhancement] Reduce allocations in string alignment.
- ![Bugfix][badge-bugfix] Handle malformed ANSI colors.
- ![Bugfix][badge-bugfix] Fix Unicode search indexing.
- ![Info][badge-info] Improve string documentation.

Version 0.4.4
-------------

- ![Enhancement][badge-enhancement] Improve performance of string search.

Version 0.4.3
-------------

- ![Enhancement][badge-enhancement] General improvements.

Version 0.4.2
-------------

- ![Feature][badge-feature] The function `parse_ansi_string` can be used to parse a string
  and obtain the text and decorations one must apply to obtain the same result as if the
  string was printed to the terminal.

Version 0.4.1
-------------

- ![Bugfix][badge-bugfix] We fixed the tests against the upcoming Julia 1.12.

Version 0.4.0
-------------

- ![BREAKING][badge-breaking] Rename keyword `keep_ansi` to `keep_escape_seq` in
  `fit_string_in_field`.
- ![BREAKING][badge-breaking] Rename `get_padding_for_string_alignment` to
  `padding_for_string_alignment`.
- ![BREAKING][badge-breaking] Rename `get_crop_to_fit_string_in_field` to
  `crop_width_to_fit_string_in_field`.
- ![Feature][badge-feature] The package now supports italics in the decorations.
- ![Feature][badge-feature] The package now fully supports hyperlinks (OSC 8).
- ![Deprecation][badge-deprecation] Drop support for Julia versions lower than 1.10.

Version 0.3.4
-------------

- ![Bugfix][badge-bugfix] The `textview` was providing a wrong decoration if the visual line
  is in a line that needs cropping to fit the view.

Version 0.3.3
-------------

- ![Enhancement][badge-enhancement] Add `sizehint` to `IOBuffer` to reduce the allocations.
- ![Enhancement][badge-enhancement] The `textview` performance was highly improved. This
  enhancement required to rewrite the highlighting algorithm. Now, it is cleaner and avoids
  writing unnecessary escape sequences, meaning that the output is now different. However,
  we do not consider this a breaking change because the output after applying the decoration
  is precisely the same.

Version 0.3.2
-------------

- ![Bugfix][badge-bugfix] The visual line background was not being applied to the frozen
  columns.

Version 0.3.1
-------------

- ![Feature][badge-feature] The function `replace_default_background` can be used to replace
  the default background in a string.
- ![Feature][badge-feature] `textview` can now have visual lines, which are lines that has a
  different default background.
- ![Enhancement][badge-enhancement] The precompilation is now performed by the package
  **PrecompilationTools.jl**.

Version 0.3.0
-------------

- ![Feature][badge-feature] The function `get_padding_for_string_alignment` can be used to
  return the left and right padding required to align a string in a field.
- ![Feature][badge-feature] The function `get_crop_to_fit_string_in_field` can be used to
  return the number of characters we must crop from a string to fit it in a field.
- ![Feature][badge-feature] The keyword `field_margin` can be used in the function
  `fit_string_in_field` to define an additional margin when cropping is required.
- ![Feature][badge-feature] The function `drop_inactive_properties` can be used to change
  inactive properties in a decoration to unchanged. This function is useful to save printing
  escape sequences when a reset was performed.
- ![Enhancement][badge-enhancement] The performance was improved by including some manual
  precompilations statements.
- ![Bugfix][badge-bugfix] The crop algorithm was improved by avoiding cropping if the string
  has the same size of the field.

Version 0.2.1
-------------

- ![Enhancement][badge-enhancement] The performance was improved by removing functions that
  could trigger runtime dispatch.

Version 0.2.0
-------------

- ![Feature][badge-feature] Functions to split strings were added.
- ![Feature][badge-feature] Functions to search patterns given by regexes were added.
- ![Feature][badge-feature] A function to concurrently get and remove decorations were added
  to improve performance in some scenarios.
- ![Feature][badge-feature] The function `textview` can be used to create views of a text.
- ![Feature][badge-feature] The function `fit_string_in_field` can be used to make a string
  fit in a field, adding continuation character if required.
- ![Feature][badge-feature] The ANSI parsing function now supports true-color (24-bit) in
  escape sequences.
- ![Enhancement][badge-enhancement] Decorations can now be parsed and updated, leading to a
  more clean result by compiling many escape sequences into one.
- ![Enhancement][badge-enhancement] Pre-compilations statements were added to highly improve
  the package performance.
- ![Enhancement][badge-enhancement] Many performance improvements were applied to some
  functions.

Version 0.1.0
-------------

- Initial version.

[badge-breaking]: https://img.shields.io/badge/Breaking-DC2626?style=flat-square
[badge-deprecation]: https://img.shields.io/badge/Deprecation-D97706?style=flat-square
[badge-feature]: https://img.shields.io/badge/Feature-16A34A?style=flat-square
[badge-enhancement]: https://img.shields.io/badge/Enhancement-0284C7?style=flat-square
[badge-bugfix]: https://img.shields.io/badge/Bugfix-DB2777?style=flat-square
[badge-info]: https://img.shields.io/badge/Info-475569?style=flat-square
