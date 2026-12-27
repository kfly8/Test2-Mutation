use v5.38;
use Test2::V0;
use Test2::Mutation;

# The mutant is at the first place where the text is
sub diff_of ($source, $text, $replacement, @condition) {
    my @lines  = split /^/, $source;
    my ($line) = grep { $lines[$_ - 1] =~ /\Q$text\E/ } 1 .. @lines;
    my $mutant = {
        path => 'lib/My.pm', status => 'survived', line => $line, column => index($lines[$line - 1], $text), text => $text, replacement => $replacement,
        (@condition ? (condition => \@condition) : ()),
    };
    return Test2::Mutation->format_mutant($mutant, \@lines) =~ s/\A.*\n//r;
}

is diff_of("one;\n\t\$x == 1;\ntwo;\n", '==', '!='), "-   \t\$x == 1;\n+   \t\$x != 1;\n", 'an operator';
is diff_of("return if \$x;\r\n", 'if', 'unless'), "-   return if \$x;\n+   return unless \$x;\n", 'a keyword, with the ends of the lines that Windows has';

is diff_of('f($x) ? 1 : 0', '?', 'not ?', 1, 0, 1, 5), "-   f(\$x) ? 1 : 0\n+   !(f(\$x)) ? 1 : 0\n", '? :';
is diff_of('1 while $x or $y;', 'while', 'never while', 1, 8, 1, 16), "-   1 while \$x or \$y;\n+   1 while (\$x or \$y) and 0;\n", 'while';
is diff_of('until ($x) { 1 }', 'until', 'never until', 1, 7, 1, 9), "-   until (\$x) { 1 }\n+   until ((\$x) or 1) { 1 }\n", 'until';
is diff_of(<<'PERL', 'while', 'never while', 2, 4, 4, 9), <<'DIFF', 'a condition of several lines';
while (
    $x
    && # and
    f($y)
) { 1 }
PERL
-       $x
+       ($x
        && # and
-       f($y)
+       f($y)) and 0
DIFF

is diff_of("\t\$x ? 1 : 0", '?', 'not ?'), "    \t\$x ? 1 : 0\n    \t   ^\n", 'only its place, when nobody knows where the condition is';

done_testing;
