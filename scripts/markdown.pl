#!/usr/bin/env perl
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
use List::Util qw(max sum);
my $cols = shift // 80;
$cols = 80 unless $cols =~ /^\d+$/ && $cols > 10;
my $color = !$ENV{NO_COLOR};
my @colors = (39,42,221,177,81,246);
sub paint {
    my ($code,$text) = @_;
    return $color ? "\e[${code}m$text\e[0m" : $text;
}
sub width {
    my ($text) = @_;
    my $n = 0;
    while ($text =~ /(\X)/g) {
        my $c = $1;
        next if $c =~ /^\p{Mark}/;
        $n += $c =~ /[\p{East_Asian_Width=Wide}\p{East_Asian_Width=Fullwidth}\x{fe0f}]/ ? 2 : 1;
    }
    return $n;
}
sub cells {
    my ($line) = @_;
    $line =~ s/^\s*\|?\s*|\s*(?<!\\)\|\s*$//g;
    my @v = split /(?<!\\)\|/, $line, -1;
    for (@v) { s/^\s+|\s+$//g; s/\\\|/|/g; s/\t/    /g }
    return @v;
}
sub wrap {
    my ($text,$limit) = @_;
    my @lines = ('');
    my $used = 0;
    for my $c ($text =~ /\X/g) {
        my $w = width($c);
        if ($used+$w > $limit) { push @lines, ''; $used=0 }
        $lines[-1] .= $c;
        $used += $w;
    }
    return \@lines;
}
sub rule {
    my ($a,$b,$c,@w) = @_;
    print paint('2;36',$a.join($b,map {'─' x ($_+2)} @w).$c),"\n";
}
sub table {
    my ($align,@rows) = @_;
    my @ix = 0..$#$align;
    my @widths = map { my $i=$_; max(2,map {width($_->[$i] // '')} @rows) } @ix;
    my $available = $cols-1-3*@ix;
    if ($available < 3*@ix) {
        for my $r (1..$#rows) {
            for my $i (@ix) {
                print join("\n",@{wrap("$rows[0][$i]: ".($rows[$r][$i] // ''),$cols)}),"\n";
            }
            print "\n";
        }
        return;
    }
    # Share the available space without shrinking short columns.
    my $left = scalar @ix;
    for my $i (sort {$widths[$a]<=>$widths[$b]} @ix) {
        my $cap = int($available/$left--);
        $widths[$i] = $cap if $widths[$i]>$cap;
        $available -= $widths[$i];
    }
    rule('╭','┬','╮',@widths);
    for my $r (0..$#rows) {
        my @lines = map {wrap($rows[$r][$_] // '',$widths[$_])} @ix;
        my $height = max(map {scalar @$_} @lines);
        for my $k (0..$height-1) {
            print '│';
            for my $i (@ix) {
                my $v = $lines[$i][$k] // '';
                my $pad = $widths[$i] - width($v);
                my $before = $align->[$i] !~ /:$/ ? 0 : $align->[$i] =~ /^:/ ? int($pad/2) : $pad;
                print ' ' x (1+$before), ($r ? $v : paint('1;36',$v)), ' ' x (1+$pad-$before), '│';
            }
            print "\n";
        }
        rule('├','┼','┤',@widths) if !$r;
    }
    rule('╰','┴','╯',@widths);
}
my ($fence,$pending,@rows,@align);
sub flush_table {
    table(\@align,@rows) if @rows;
    @rows=();
    if (defined $pending) {print "$pending\n"; undef $pending}
}
while (<STDIN>) {
    chomp;
    s/[\x00-\x08\x0b-\x1f\x7f-\x9f]//g;
    if ($fence) {
        print paint('38;5;110',$_),"\n";
        undef $fence if /^\s*\Q$fence\E\s*$/;
        next;
    }
    if (/^ {0,3}(\x60{3,}|~{3,})/) {
        $fence=$1;
        flush_table();
        print paint('2;37',$_),"\n";
        next;
    }
    if (/^(#{1,6})\s+(.*)/) {
        my ($level,$title)=(length($1),"$1  $2");
        flush_table();
        print "\n",'  ' x ($level-1),paint("1;38;5;".$colors[$level-1],$title),"\n";
        next;
    }
    if (/\|/) {
        my @v = cells($_);
        if (@rows && @v<=@align) {push @rows,\@v; next}
        if (defined $pending && @v && !grep {!/^:?-{3,}:?$/} @v) {
            my @header=cells($pending);
            if (@header==@v) {
                @rows=(\@header); @align=@v; undef $pending; next;
            }
        }
        flush_table();
        $pending=$_;
        next;
    }
    flush_table();
    print "$_\n";
}
flush_table();
