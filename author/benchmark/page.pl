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

# How it has changed: the same for each of the earlier results, as far as it was measured then
my @own     = ('Test2::Mutation', map { $_->{name} } $newest->{distributions}->@*);
my @earlier = reverse @results;
splice @earlier, EARLIER if @earlier > EARLIER;
my $history = join '', map {
    my $result = $_;
    my %of     = map { $_->{name} => $_ } $result->{tools}->@*, $result->{distributions}->@*;
    row($result->{date}, commit($result), $result->{processor}, map {
        my $seconds = $of{$_}{seconds};
        join ' / ', map { seconds($seconds->{$_}) } 1, $result->{jobs}
    } @own);
} @earlier;

print <<"MARKDOWN";
# How fast is Test2::Mutation?

GitHub Actions writes this page after each change of [Test2::Mutation](@{[ URL ]}). The newest results are of @{[ commit($newest) ]}
on $newest->{date}, on a machine with this processor: $newest->{processor}.

## The same small library in four languages

![The time for one mutant, by tool](speed.svg)

Eight functions, such as a binary search, and the same tests for them, with a tool for each language. Every tool has its
own ideas of what to change, so the last column is the one to compare: the time for one mutant, one after the other.

@{[ head('Tool', 'Version', 'Language', '>Noticed', '>Tests alone', '>One at a time', ">$jobs at a time", '>For each mutant') ]}$tools
"-" is for the tools that cannot do this on their own. The tests take almost no time here, so this is mostly about what a
tool needs in addition to them.

## Distributions from CPAN

With their own tests, by Test2::Mutation.

@{[ head('Distribution', '>Noticed', '>Tests alone', '>`-j 1`', ">`-j $jobs`") ]}$distributions
## Earlier results

Of Test2::Mutation, with `-j 1` / `-j $jobs`. The machines are not always the same, so small differences mean nothing.

@{[ head('Date', 'Commit', 'Processor', map { $_ eq 'Test2::Mutation' ? '>The small library' : ">$_" } @own) ]}$history
## How it is measured

[measure.pl](@{[ URL ]}/blob/main/author/benchmark/measure.pl) runs each command in a new container without a network, and nothing else
at the same time. The times are of the whole command, from its start to its end, without the start of the container. They
are the median of 5 runs for the tests alone and the small library with Test2::Mutation and StrykerJS, and of 3 runs for
the distributions from CPAN. The others run once, as they take long. To try it with Docker:

```
perl author/benchmark/measure.pl > results.jsonl
perl author/benchmark/page.pl results.jsonl
```
MARKDOWN
