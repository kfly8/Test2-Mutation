#!/usr/bin/env perl
# chart.pl results.jsonl: prints an SVG image about the newest result, which is the last line, for the README
use v5.36;
use utf8;
use JSON::PP;
use List::Util qw(max);

use constant {
    WIDTH  => 760,
    TOP    => 76,     # of the first row
    ROW    => 32,
    BAR    => 16,
    LEFT   => 232,    # of the bars
    RIGHT  => 92,     # room for the number after the longest one
    MARGIN => 24,
};

binmode STDOUT, ':encoding(UTF-8)';
open my $in, '<', $ARGV[0] or die "$ARGV[0]: $!";
my @results = map { decode_json($_) } <$in>;
my $newest  = $results[-1] or die "$ARGV[0] has no results\n";

sub text ($text) { return $text =~ s/&/&amp;/gr =~ s/</&lt;/gr =~ s/>/&gt;/gr =~ s/"/&quot;/gr }

my @tools = sort { $a->{each} <=> $b->{each} } map { { %$_, each => 1000 * $_->{seconds}{1} / $_->{mutants} } } $newest->{tools}->@*;
my $most  = max map { $_->{each} } @tools or die "$ARGV[0] has no tools\n";
my $scale = (WIDTH - LEFT - RIGHT) / $most;

my ($rows, @said) = ('');
for my $index (0 .. $#tools) {
    my $tool   = $tools[$index];
    my $y      = TOP + ROW * $index;
    my $base   = $y + BAR / 2 + 5;    # of the text, to be in the middle
    my $length = $tool->{each} * $scale;
    my $round  = $length < 4 ? $length : 4;    # only at the end of the bar
    my $number = sprintf('%.0f', $tool->{each}) =~ s/(?<=\d)(?=(?:\d{3})+\z)/,/gr . ' ms';
    my $class  = $tool->{name} eq 'Test2::Mutation' ? 'this' : 'other';
    push @said, "$tool->{name} $number";
    $rows .= sprintf qq{<text class="name $class" x="%d" y="%d">%s <tspan class="language">%s</tspan></text>\n}, MARGIN, $base, text($tool->{name}), text($tool->{language});
    $rows .= sprintf qq{<path class="$class" d="M%d %d h%.2f a%.2f %.2f 0 0 1 %.2f %.2f v%.2f a%.2f %.2f 0 0 1 -%.2f %.2f h-%.2f z"/>\n},
        LEFT, $y, $length - $round, ($round) x 4, BAR - 2 * $round, ($round) x 4, $length - $round;
    $rows .= sprintf qq{<text class="number $class" x="%.1f" y="%d">%s</text>\n}, LEFT + $length + 8, $base, $number;
}

my $end    = TOP + ROW * @tools;
my $height = $end + 34;
my $axis   = sprintf 'M%.1f %d V%d', LEFT - 0.5, TOP - 6, $end - ROW + BAR + 6;
my $said   = text(join ', ', @said);
print <<"SVG";
<svg xmlns="http://www.w3.org/2000/svg" width="@{[ WIDTH ]}" height="$height" viewBox="0 0 @{[ WIDTH ]} $height" role="img" aria-labelledby="title description">
<title id="title">Time for one mutant</title>
<desc id="description">$said</desc>
<style>
text { font: 14px system-ui, -apple-system, "Segoe UI", Helvetica, Arial, sans-serif; fill: #191919 }
.title { font-size: 17px; font-weight: 600 }
.small, .language { font-size: 12px; font-weight: 400; fill: #666 }
.number { font-variant-numeric: tabular-nums }
text.this { font-weight: 600 }
path.this { fill: #257de0 }
path.other { fill: #b3b3b3 }
.axis { stroke: #c2c2c2; fill: none }
</style>
<rect x="0.5" y="0.5" width="@{[ WIDTH - 1 ]}" height="@{[ $height - 1 ]}" rx="8" fill="#fff" stroke="#e7e7e7"/>
<text class="title" x="@{[ MARGIN ]}" y="32">Time for one mutant</text>
<text class="small" x="@{[ MARGIN ]}" y="52">The same small library and tests in each language, one mutant after the other. Shorter is better.</text>
$rows<path class="axis" d="$axis"/>
<text class="small" x="@{[ MARGIN ]}" y="@{[ $height - 16 ]}">Measured by GitHub Actions on $newest->{date}</text>
</svg>
SVG
