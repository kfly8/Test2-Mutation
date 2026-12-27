package Test2::Mutation::Mutators;
use v5.38;
use Exporter 'import';

our @EXPORT_OK = qw(mutations_of changes_of describe);

# What is written in the source => what could be written instead, and the op that does it
my %comparisons = (
    '==' => [['!=', 'ne']],
    '!=' => [['==', 'eq']],
    '<'  => [['<=', 'le'], ['>=', 'ge']],
    '<=' => [['<',  'lt'], ['>',  'gt']],
    '>'  => [['>=', 'ge'], ['<=', 'le']],
    '>=' => [['>',  'gt'], ['<',  'lt']],
    'eq' => [['ne', 'sne']],
    'ne' => [['eq', 'seq']],
    'lt' => [['le', 'sle'], ['ge', 'sge']],
    'le' => [['lt', 'slt'], ['gt', 'sgt']],
    'gt' => [['ge', 'sge'], ['le', 'sle']],
    'ge' => [['gt', 'sgt'], ['lt', 'slt']],
);

my %arithmetic = (
    '+'  => [['-', 'subtract']],
    '-'  => [['+', 'add']],
    '*'  => [['/', 'divide']],
    '/'  => [['*', 'multiply']],
    '%'  => [['*', 'multiply']],
    '**' => [['*', 'multiply']],
);

my %assignments = (
    (map { my $text = $_; ("$text=" => [map { ["$_->[0]=", $_->[1]] } $arithmetic{$text}->@*]) } keys %arithmetic),
    '&&=' => [['||=', 'orassign']],
    '||=' => [['&&=', 'andassign']],
    '//=' => [['||=', 'orassign']],
);

# Perl compiles "!$x && $y" to an "or", so the other op depends on the op and not on the text
my %logic = ('&&' => '||', '||' => '&&', 'and' => 'or', 'or' => 'and');

my %conditions = (
    'if'     => ['unless',     'negate'],
    'unless' => ['if',         'negate'],
    'elsif'  => ['elsif not',  'negate'],
    '?'      => ['not ?',      'negate'],
    'while'  => ['never while', 'never'],
    'until'  => ['never until', 'never'],
    'for'    => ['never for',   'never'],
);

my %plain = (%comparisons, %arithmetic, %assignments, '//' => [['||', 'or']]);

# Returns the mutations of an operator of B::SourceMap: { text => '||', op => 'or' }
sub mutations_of ($operator) {
    my ($op, $text) = $operator->@{qw(op text)};
    my @found
        = $conditions{$text} ? $conditions{$text}
        : $logic{$text}      ? [$logic{$text}, $op eq 'and' ? 'or' : 'and']
        :                      ($plain{$text} // [])->@*;
    # The ones of "use integer"
    my $prefix = $op =~ /\Ai_/ ? 'i_' : '';
    return map { { text => $_->[0], op => $prefix . $_->[1] } } @found;
}

# What to write instead: the changes of the source, each as [line, column, length, text]. Returns nothing when
# the place of a condition is not known.
sub changes_of ($mutant) {
    my ($text, $replacement, $condition) = $mutant->@{qw(text replacement condition)};
    return [$mutant->@{qw(line column)}, length $text, $replacement] if $replacement !~ / /;
    return if !$condition;
    my ($before, $after) = $replacement !~ /\Anever/ ? ('!(', ')') : $text eq 'until' ? ('(', ') or 1') : ('(', ') and 0');
    return [$condition->@[0, 1], 0, $before], [$condition->@[2, 3], 0, $after];
}

# The same in words
sub describe ($mutant) {
    my ($text, $replacement) = $mutant->@{qw(text replacement)};
    return "skipped the $text loop" if $replacement =~ /\Anever/;
    return 'negated the condition of ' . ($text eq '?' ? '?:' : $text);
}

1;
__END__

=encoding utf-8

=head1 NAME

Test2::Mutation::Mutators - What each operator can be changed to

=head1 DESCRIPTION

The table is in the documentation of L<Test2::Mutation>.

=cut
