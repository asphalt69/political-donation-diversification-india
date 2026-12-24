param([Parameter(Mandatory=$true)][string]$Zip)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$z=[IO.Compression.ZipFile]::OpenRead($Zip)
$r=[IO.StreamReader]::new(($z.Entries|Where Name -like 'matched*').Open())
$raw=$r.ReadToEnd()|ConvertFrom-Csv;$r.Dispose();$z.Dispose()
$d=@(foreach($x in $raw){if($x.organisation_or_individual -eq 'Organisation' -and $x.status -eq 'Paid' -and $x.standardised_purchaser_name -and $x.standardised_political_party_name -and $x.date_of_purchase -match '^\d{2}-\d{2}-\d{4}$' -and $x.amount -match '^\d+(\.\d+)?$'){[pscustomobject]@{donor=$x.standardised_purchaser_name;party=$x.standardised_political_party_name;date=[datetime]::ParseExact($x.date_of_purchase,'dd-MM-yyyy',[Globalization.CultureInfo]::InvariantCulture);amount=[double]$x.amount;state=$x.issue_branch_state}}})
function Portfolio($tx){
 $total=($tx|Measure amount -Sum).Sum
 $by=@{};foreach($g in ($tx|Group party)){$by[$g.Name]=($g.Group|Measure amount -Sum).Sum}
 $hhi=0;foreach($n in $by.Values){$hhi+=[math]::Pow($n/$total,2)}
 [pscustomobject]@{total=$total;parties=$by.Count;hhi=$hhi;effective_parties=1/$hhi;by=$by;bjp_inc=([int]($by.ContainsKey('Bharatiya Janata Party')-and $by.ContainsKey('Indian National Congress')))}
}
function PRow($g,$yr){
 $p=Portfolio $g.Group
 [pscustomobject]@{donor=$g.Group[0].donor;year=$yr;total_inr=$p.total;parties=$p.parties;hhi=$p.hhi;effective_parties=$p.effective_parties;bjp_and_inc=$p.bjp_inc;top_share=($p.by.Values|Measure -Maximum).Maximum/$p.total;bonds=$g.Count}
}
$lifetime=@($d|Group donor|%{PRow $_ 'all'})
$annual=@($d|Group donor,{$_.date.Year}|%{PRow $_ $_.Group[0].date.Year})
$lifetime|Export-Csv data\bonds\donor_lifetime.csv
$annual|Export-Csv data\bonds\donor_year.csv
function Summ($p,$label){
 $multi=@($p|Where parties -gt 1);$both=@($p|Where bjp_and_inc -eq 1)
 [pscustomobject]@{period=$label;donors=$p.Count;multi_party_donors=$multi.Count;multi_party_pct=100*$multi.Count/$p.Count;multi_party_spending_pct=100*($multi|Measure total_inr -Sum).Sum/($p|Measure total_inr -Sum).Sum;donors_bjp_and_inc=$both.Count;average_hhi=($p|Measure hhi -Average).Average;amount_inr=($p|Measure total_inr -Sum).Sum}
}
$summ=@(Summ $lifetime 'all';$annual|Group year|%{Summ $_.Group $_.Name})
$summ|Export-Csv data\bonds\hedging_summary.csv
$min=($d|Sort date|Select -First 1).date;$max=($d|Sort date|Select -Last 1).date
$e=Import-Csv data\elections\state_elections_2019_2024.csv|Where classification -eq party_turnover
$party=@{'BJP'='Bharatiya Janata Party';'INC'='Indian National Congress';'TDP'='Telugu Desam Party';'YSRCP'='YSR Congress Party';'SDF'='Sikkim Democratic Front';'SKM'='Sikkim Krantikari Morcha';'JMM'='Jharkhand Mukti Morcha';'DMK'='Dravida Munnetra Kazhagam';'AIADMK'='All India Anna Dravida Munnetra Kazhagam';'AAP'='Aam Aadmi Party';'MNF'='Mizo National Front';'ZPM'='Zoram Peoples Movement';'BRS'='Bharat Rashtra Samithi';'BJD'='Biju Janata Dal'}
$rows=[Collections.Generic.List[object]]::new();$audit=[Collections.Generic.List[object]]::new()
foreach($ev in $e){foreach($months in 6,12){
 $date=[datetime]::ParseExact($ev.result_month+'-01','yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture);$preStart=$date.AddMonths(-$months);$postStart=$date.AddMonths(1);$postEnd=$postStart.AddMonths($months)
 $old=$party[$ev.cm_party_before];$new=$party[$ev.cm_party_after]
 if($preStart -lt $min -or $postEnd.AddDays(-1) -gt $max){$audit.Add([pscustomobject]@{state=$ev.state;result_month=$ev.result_month;window=$months;status='excluded_boundary';pre_donors=0;post_donors=0;matched=0;old_party=$old;new_party=$new});continue}
 $pre=@($d|Where {$_.date -ge $preStart -and $_.date -lt $date -and $_.state -eq $ev.state})
 $post=@($d|Where {$_.date -ge $postStart -and $_.date -lt $postEnd -and $_.state -eq $ev.state})
 $pg=@{};foreach($g in ($pre|Group donor)){$pg[$g.Name]=$g.Group}
 $qg=@{};foreach($g in ($post|Group donor)){$qg[$g.Name]=$g.Group}
 $match=@($pg.Keys|Where {$qg.ContainsKey($_)})
 $audit.Add([pscustomobject]@{state=$ev.state;result_month=$ev.result_month;window=$months;status='covered';pre_donors=$pg.Count;post_donors=$qg.Count;matched=$match.Count;old_party=$old;new_party=$new})
 foreach($name in $match){$p=Portfolio $pg[$name];$q=Portfolio $qg[$name]
 $oldpre=if($p.by.ContainsKey($old)){$p.by[$old]/$p.total}else{0};$oldpost=if($q.by.ContainsKey($old)){$q.by[$old]/$q.total}else{0}
 $newpre=if($p.by.ContainsKey($new)){$p.by[$new]/$p.total}else{0};$newpost=if($q.by.ContainsKey($new)){$q.by[$new]/$q.total}else{0}
 $rows.Add([pscustomobject]@{state=$ev.state;result_month=$ev.result_month;window=$months;donor=$name;old_party=$old;new_party=$new;pre_spend=$p.total;post_spend=$q.total;old_pre_share=$oldpre;old_post_share=$oldpost;new_pre_share=$newpre;new_post_share=$newpost;new_share_change_pp=100*($newpost-$newpre);old_share_change_pp=100*($oldpost-$oldpre);hhi_pre=$p.hhi;hhi_post=$q.hhi;hhi_change=$q.hhi-$p.hhi;pre_both=[int]($oldpre -gt 0 -and $newpre -gt 0);post_both=[int]($oldpost -gt 0 -and $newpost -gt 0)})
 }
}}
$audit|Export-Csv data\bonds\event_coverage.csv
$rows|Export-Csv data\bonds\event_matched_donors.csv
$es=@($rows|Group state,result_month,window|%{$g=$_.Group;[pscustomobject]@{state=$g[0].state;result_month=$g[0].result_month;window=$g[0].window;matched=$g.Count;incoming_pre_pct=100*($g|Measure new_pre_share -Average).Average;incoming_post_pct=100*($g|Measure new_post_share -Average).Average;incoming_change_pp=($g|Measure new_share_change_pp -Average).Average;outgoing_change_pp=($g|Measure old_share_change_pp -Average).Average;hhi_change=($g|Measure hhi_change -Average).Average;pre_both=($g|Measure pre_both -Sum).Sum;post_both=($g|Measure post_both -Sum).Sum}})
$es|Export-Csv data\bonds\event_summary.csv
"Coverage $min to $max; transactions $($d.Count)"
$summ|Format-Table
$audit|Format-Table
$es|Format-Table

