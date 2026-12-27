#!/usr/bin/env perl
# page.pl results.jsonl: prints the page about the results of measure.pl, of which each line has one. The last is the newest.
use v5.36;
use utf8;
use JSON::PP;

use constant EARLIER => 20;
use constant URL     => 'https://github.com/kfly8/Test2-Mutation';

binmode STDOUT, ':encoding(UTF-8)';
open my $in, '<', $ARGV[0] or die "$ARGV[0]: $!";
my @results = map { decode_json($_) } <$in>;
my $newest  = $results[-1] or die "$ARGV[0] has no results\n";
my $jobs    = $newest->{jobs};

sub seconds ($seconds) { return !defined $seconds ? '-' : sprintf $seconds < 10 ? '%.2f s' : '%.0f s', $seconds }
sub row (@cells)       { return '| ' . join(' | ', @cells) . " |\n" }
sub head (@cells)      { return row(map { s/^>//r } @cells) . row(map { /^>/ ? '---:' : '---' } @cells) }
sub commit ($result)   { my $short = substr $result->{commit}, 0, 7; return "[`$short`](@{[ URL ]}/commit/$result->{commit})" }

sub columns ($measured) {
    return ("$measured->{noticed} of $measured->{mutants}", seconds($measured->{tests}), map { seconds($measured->{seconds}{$_}) } 1, $jobs);
}

my $tools = join '', map {
    row($_->{name}, $_->{version}, $_->{language}, columns($_), sprintf '%.0f ms', 1000 * $_->{seconds}{1} / $_->{mutants})
} sort { $a->{seconds}{1} / $a->{mutants} <=> $b->{seconds}{1} / $b->{mutants} } $newest->{tools}->@*;
my $distributions = join '', map { row($_->{name}, columns($_)) } $newest->{distributions}->@*;

# The same distributions with the tools that write each change to the file
sub tool_row ($name, $measured) {
    my $waiting = $measured->{waiting} // 0;
    return row($name, "$measured->{tool} $measured->{version}", "$measured->{noticed} of $measured->{mutants}",
        seconds($measured->{seconds}{1} - $waiting), $waiting ? seconds($waiting) : '-');
}
my %rewritten;
for my $measured (($newest->{rewritten} // [])->@*) {
    my ($tool, $distribution) = split /, /, $measured->{name};
    push $rewritten{$distribution}->@*, { %$measured, tool => $tool };
}
my $rewritten = join '', map {
    my $name = $_->{name};
    !$rewritten{$name} ? () : (tool_row($name, { %$_, tool => 'Test2::Mutation' }), map { tool_row('', $_) } $rewritten{$name}->@*);
} $newest->{distributions}->@*;

# The same library in two languages
my @same_logic = ($newest->{same_logic} // [])->@*;
my $same_rows  = join '',
    head('', map { ">@{[ $_->{name} =~ s/,.*//r ]} $_->{version}" } @same_logic),
    row('Mutants', map { $_->{mutants} } @same_logic),
    row('Noticed', map { sprintf '%d (%.0f%%)', $_->{noticed}, 100 * $_->{noticed} / $_->{mutants} } @same_logic),
    row('Tests alone', map { seconds($_->{tests}) } @same_logic),
    row('One at a time', map { seconds($_->{seconds}{1} - ($_->{waiting} // 0)) } @same_logic),
    row("$jobs at a time", map { seconds($_->{seconds}{$jobs}) } @same_logic),
    row('Waiting', map { $_->{waiting} ? seconds($_->{waiting}) : '-' } @same_logic);
my $same_logic = !@same_logic ? '' : <<"MARKDOWN";
## The same logic in Perl and JavaScript

[StrykerJS](https://stryker-mutator.io/) is a widely used tool for JavaScript. Like Test2::Mutation, it keeps the tests loaded, runs only the
ones that reach a mutant, and counts to find loops that never end. So both should need about the same time for the same work.

This is a small library for dates, written twice, function by function, and with the same tests:
[Calendar.pm](@{[ URL ]}/blob/main/author/benchmark/perl/calendar/lib/Calendar.pm) and
[calendar.mjs](@{[ URL ]}/blob/main/author/benchmark/javascript/calendar/src/calendar.mjs).

$same_rows
Test2::Mutation and StrykerJS change the same operators in the same way: arithmetic, comparisons, `&&`, `||` and assignments.
Test2::Mutation also changes the conditions of `if`, `?:` and loops. StrykerJS has more kinds of changes, which are turned off here.

[Devel::Mutator](https://metacpan.org/pod/Devel::Mutator) and [App::Test::Generator](https://metacpan.org/pod/App::Test::Generator) run all tests again for each mutant, one after the other. They have other kinds of
changes, and fewer mutants. When one never ends, they wait for 10 seconds, as set here. "Waiting" is the sum of these, and not a part of
the time above.

MARKDOWN

# How it has changed: the same for each of the earlier results, as far as it was measured then
my @own     = ('Test2::Mutation', map { $_->{name} } $newest->{distributions}->@*);
my @earlier = reverse @results;
splice @earlier, EARLIER if @earlier > EARLIER;
my %newest  = map { $_->{name} => $_ } $newest->{tools}->@*, $newest->{distributions}->@*;
my $history = join '', map {
    my $result = $_;
    my %of     = map { $_->{name} => $_ } $result->{tools}->@*, $result->{distributions}->@*;
    # Only what can be compared: with other mutants it was not the same work
    my @same = map { $of{$_} && $of{$_}{mutants} == $newest{$_}{mutants} ? $of{$_} : undef } @own;
    !grep({ $_ } @same) ? () : row($result->{date}, commit($result), $result->{processor}, map {
        my $measured = $_;
        $measured ? join ' / ', map { seconds($measured->{seconds}{$_}) } 1, $result->{jobs} : '-'
    } @same);
} @earlier;

print <<"MARKDOWN";
# How fast is Test2::Mutation?

GitHub Actions writes this page after each change of [Test2::Mutation](@{[ URL ]}). The newest results are of @{[ commit($newest) ]}
on $newest->{date}, on a machine with this processor: $newest->{processor}.

## Well-known distributions from CPAN

![The time for the tests alone, and with all mutants, by distribution](speed.svg)

With their own tests. "Tests alone" is one run of `prove -lr t`.

@{[ head('Distribution', '>Noticed', '>Tests alone', '>`-j 1`', ">`-j $jobs`") ]}$distributions
$same_logic## With other tools for Perl

[Devel::Mutator](https://metacpan.org/pod/Devel::Mutator) and [App::Test::Generator](https://metacpan.org/pod/App::Test::Generator) write each change to the file, and run all tests again. So each mutant takes about as long as the tests, or longer.
Test2::Mutation starts the tests once, and forks where a change first makes a difference. Only the rest of the test runs again.

@{[ head('Distribution', 'Tool', '>Noticed', '>Time', '>Waiting') ]}$rewritten
All do one mutant after the other here. They do not change the same things, so the numbers of mutants tell nothing about how good
a tool is. "Waiting" is for mutants that never end, 10 seconds for each, and not a part of the time in this table.

## Tools of other languages

This is not about which tool is the best. It tells how much time a tool needs in addition to the tests, which take almost
none here: six functions without a loop, in 25 lines, and the same tests for them in each language. Every tool has its own
ideas of what to change, so the last column has the time for one mutant, one after the other.

@{[ head('Tool', 'Version', 'Language', '>Noticed', '>Tests alone', '>One at a time', ">$jobs at a time", '>For each mutant') ]}$tools
"-" is for the tools that cannot do this on their own.

A mutant of a loop may never end. Test2::Mutation and StrykerJS count how often the code runs, and stop it soon. The others
wait for some seconds, which can be nearly all of their time, but depends on their settings. This is why there are no loops.

## Earlier results

Of Test2::Mutation, with `-j 1` / `-j $jobs`. The machines are not always the same, so small differences mean nothing.

@{[ head('Date', 'Commit', 'Processor', map { $_ eq 'Test2::Mutation' ? '>The small library' : ">$_" } @own) ]}$history
## How it is measured

[measure.pl](@{[ URL ]}/blob/main/author/benchmark/measure.pl) runs each command in a new container without a network, and nothing else
at the same time. The times are of the whole command, from its start to its end, without the start of the container. They
are the median of 5 runs for the tests alone and the small libraries with Test2::Mutation and StrykerJS, and of 3 runs for
the distributions from CPAN with Test2::Mutation. The others run once, as they take long. To try it with Docker:

```
perl author/benchmark/measure.pl > results.jsonl
perl author/benchmark/page.pl results.jsonl
```
MARKDOWN
