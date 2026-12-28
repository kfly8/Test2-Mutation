#!/usr/bin/env perl
# chart.pl results.jsonl: prints an SVG image about the newest result, which is the last line, for the documentation
use v5.36;
use utf8;
use JSON::PP;
use List::Util qw(max);

use constant {
    WIDTH  => 760,
    TOP    => 108,    # of the first row
    ROW    => 50,
    BAR    => 14,
    GAP    => 2,      # between the two bars of a row
    LEFT   => 200,    # of the bars
    RIGHT  => 84,     # room for the number after the longest one
    MARGIN => 24,
};

binmode STDOUT, ':encoding(UTF-8)';
open my $in, '<', $ARGV[0] or die "$ARGV[0]: $!";
my @results = map { decode_json($_) } <$in>;
my $newest  = $results[-1] or die "$ARGV[0] has no results\n";

my @distributions = sort { $a->{seconds}{1} <=> $b->{seconds}{1} } $newest->{distributions}->@*;
my $most          = max map { $_->{tests}, $_->{seconds}{1} } @distributions or die "$ARGV[0] has no distributions\n";
my $scale         = (WIDTH - LEFT - RIGHT) / $most;

sub text ($text) { return $text =~ s/&/&amp;/gr =~ s/</&lt;/gr =~ s/>/&gt;/gr =~ s/"/&quot;/gr }

sub bar ($class, $top, $seconds) {
    my $length = $seconds * $scale;
    my $round  = $length < 4 ? $length : 4;    # only at the end of the bar
    return sprintf(qq{<path class="$class" d="M%d %d h%.2f a%.2f %.2f 0 0 1 %.2f %.2f v%.2f a%.2f %.2f 0 0 1 -%.2f %.2f h-%.2f z"/>\n},
        LEFT, $top, $length - $round, ($round) x 4, BAR - 2 * $round, ($round) x 4, $length - $round)
        . sprintf qq{<text class="number" x="%.1f" y="%d">%.1f s</text>\n}, LEFT + $length + 8, $top + BAR / 2 + 4, $seconds;
}

my ($rows, @said) = ('');
for my $index (0 .. $#distributions) {
    my $distribution = $distributions[$index];
    my ($name, $version) = $distribution->{name} =~ /\A(.+)-(v?[\d.]+)\z/ or die "No version in $distribution->{name}\n";
    my $top = TOP + ROW * $index;
    $name =~ s/-/::/g;
    push @said, sprintf '%s: %.1f s for the tests alone, %.1f s with %d mutants', $name, $distribution->{tests}, $distribution->{seconds}{1}, $distribution->{mutants};
    $rows .= sprintf qq{<text class="name" x="%d" y="%d">%s</text>\n<text class="small" x="%d" y="%d">%s, %d mutants</text>\n},
            MARGIN, $top + 11, text($name), MARGIN, $top + 28, text($version), $distribution->{mutants};
    $rows .= bar('tests', $top, $distribution->{tests}) . bar('mutants', $top + BAR + GAP, $distribution->{seconds}{1});
}

my $end    = TOP + ROW * @distributions;
my $height = $end + 6;
my $axis   = sprintf 'M%.1f %d V%d', LEFT - 0.5, TOP - 6, $end - ROW + 2 * BAR + GAP + 6;
my $said   = text(join '; ', @said);
print <<"SVG";
<svg xmlns="http://www.w3.org/2000/svg" width="@{[ WIDTH ]}" height="$height" viewBox="0 0 @{[ WIDTH ]} $height" role="img" aria-labelledby="title description">
<title id="title">How long it takes</title>
<desc id="description">$said</desc>
<style>
text { font: 14px system-ui, -apple-system, "Segoe UI", Helvetica, Arial, sans-serif; fill: #191919 }
.title { font-size: 17px; font-weight: 600 }
.name { font-weight: 600 }
.small { font-size: 12px; fill: #666 }
.number { font-size: 13px }
.tests { fill: #b3b3b3 }
.mutants { fill: #257de0 }
.axis { stroke: #c2c2c2; fill: none }
</style>
<rect x="0.5" y="0.5" width="@{[ WIDTH - 1 ]}" height="@{[ $height - 1 ]}" rx="8" fill="#fff" stroke="#e7e7e7"/>
<text class="title" x="@{[ MARGIN ]}" y="32">How long it takes</text>
<text class="small" x="@{[ MARGIN ]}" y="52">Without -j, so only one process at a time. Measured by GitHub Actions on $newest->{date}.</text>
<rect class="tests" x="@{[ MARGIN ]}" y="68" width="12" height="12" rx="2"/>
<text class="small" x="@{[ MARGIN + 18 ]}" y="78">The tests alone</text>
<rect class="mutants" x="@{[ MARGIN + 124 ]}" y="68" width="12" height="12" rx="2"/>
<text class="small" x="@{[ MARGIN + 142 ]}" y="78">Test2::Mutation, with all mutants</text>
$rows<path class="axis" d="$axis"/>
</svg>
SVG
