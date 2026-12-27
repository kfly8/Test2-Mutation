package Test2::Mutation::Report;
use v5.38;

use Exporter qw(import);

our @EXPORT_OK = qw(STATUSES rank_of read_report);

use constant STATUSES => ('killed', 'timeout', 'survived', 'not tried', 'not reached');

# When a mutant has several statuses, the higher one counts
sub rank_of ($status) {
    state %rank = map { (STATUSES)[-1 - $_] => $_ } 0 .. (() = STATUSES) - 1;
    return $rank{$status};
}

# What Test2::Mutation::Worker has written
sub read_report ($path) {
    my %result = (loaded => [], mutants => {}, status => {}, seen => {}, differs => {}, left => {});
    my (%ids_of, %tried, %is_blocked, %is_reached, %is_recorded, %is_elsewhere, %is_different, $is_complete, $is_in_recorder);
    # None when the test did not load any of the files
    open my $in, '<', $path or return \%result;
    local $/ = "\n";    # it is also read in the middle of a test
    while (my $line = <$in>) {
        chomp $line;
        my ($kind, @values) = split /\t/, $line;
        if ($kind eq 'mutation') {
            my ($point, $choice, $id, $path, $line_number, $column, $text, $replacement) = @values;
            $ids_of{$point}[$choice] = $id;
            $result{mutants}{$id} //= {
                path => $path, line => $line_number, column => $column, order => $choice,
                text => $text, replacement => $replacement, status => 'not reached',
            };
        }
        elsif ($kind eq 'status') {
            my $id = $ids_of{ $values[0] }[ $values[1] ];
            # Several times when the test loads the file again
            $tried{$id} = $values[2] if !$tried{$id} || rank_of($values[2]) > rank_of($tried{$id});
        }
        elsif ($kind eq 'seen') {
            my ($point, $visits, $last_subtest, @is_different) = @values;
            my @ids = $ids_of{$point}->@*;
            $is_different{$_} = 1 for @ids[grep { $is_different[$_] } 0 .. $#ids];
            my $seen = $result{seen}{ join ':', $result{mutants}{ $ids[0] }->@{qw(path line column)} } //= [0, 0];
            $seen->[0] = $visits       if $visits > $seen->[0];
            $seen->[1] = $last_subtest if $last_subtest < 0 || $seen->[1] >= 0 && $last_subtest > $seen->[1];
        }
        elsif ($kind eq 'left')      { $result{left}{ $ids_of{ $values[0] }[ $values[1] ] } = 1 }
        elsif ($kind eq 'blocked')   { $is_blocked{ $ids_of{ $values[0] }[ $values[1] ] } = 1 }
        elsif ($kind eq 'reached')   { ($is_in_recorder ? \%is_recorded : \%is_reached)->{$_} = 1 for $ids_of{ $values[0] }->@* }
        elsif ($kind eq 'elsewhere') { $is_elsewhere{$_} = 1 for $ids_of{ $values[0] }->@* }
        elsif ($kind eq 'loaded')    { push $result{loaded}->@*, $values[0] }
        elsif ($kind eq 'error')     { $result{error} //= $values[0] }
        # What follows, up to the outcome, was in another process than the one that tries the mutants
        elsif ($kind eq 'recorder')  { ($result{recorder}, $is_in_recorder) = ($values[0], 1) }
        elsif ($kind eq 'outcome')   { ($is_in_recorder, @result{qw(outcome longest rest)}) = (0, @values) }
        elsif ($kind eq 'end')       { $is_complete = 1 }
    }
    # Nobody knows in which subtest a process of the test was there
    ($result{seen}{ join ':', $result{mutants}{$_}->@{qw(path line column)} } //= [0, 0])->[1] = -1 for keys %is_elsewhere;
    # A test that ends by itself, such as with POSIX::_exit, does not tell what it has seen
    $result{differs} = $is_complete ? \%is_different : { %is_reached, %is_recorded };
    # Without any mutant to try, there is only that one
    my $is_trying = ($result{outcome} // '') eq 'tried';
    %is_reached = (%is_reached, %is_recorded) if !$is_trying;
    # A mutant that is reached and not tried would have done the same, unless something was in the way, or only
    # another process gets there
    for my $id (keys $result{mutants}->%*) {
        next if $result{left}{$id} && !$tried{$id};    # the status is the one of another process
        my $is_missed = $is_blocked{$id} || $is_trying && $is_different{$id} || !$is_reached{$id} && ($is_recorded{$id} || $is_elsewhere{$id});
        $result{status}{$id} = $tried{$id} // ($is_missed ? 'not tried' : $is_reached{$id} ? 'survived' : 'not reached');
    }
    $result{tried} = \%tried;
    return \%result;
}

1;
