param(
    [Parameter(Mandatory = $true)]
    [string] $Zip
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$root = Split-Path $PSScriptRoot -Parent
$output = Join-Path $root 'data/bonds'
New-Item -ItemType Directory -Force $output | Out-Null

# Extract the matched transaction table from the downloaded archive.
$archive = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $Zip).Path)
$entry = $archive.Entries | Where-Object Name -like 'matched*csv' | Select-Object -First 1
if (-not $entry) { throw 'Matched bond CSV not found in the archive.' }
$reader = [IO.StreamReader]::new($entry.Open())
$raw = $reader.ReadToEnd() | ConvertFrom-Csv
$reader.Dispose()
$archive.Dispose()

# Retain paid bonds that can be matched to an organizational donor and party.
$transactions = foreach ($row in $raw) {
    if ($row.organisation_or_individual -ne 'Organisation' -or
        $row.status -ne 'Paid' -or
        -not $row.standardised_purchaser_name -or
        -not $row.standardised_political_party_name -or
        $row.date_of_purchase -notmatch '^\d{2}-\d{2}-\d{4}$' -or
        $row.amount -notmatch '^\d+(\.\d+)?$') { continue }

    [pscustomobject]@{
        donor = $row.standardised_purchaser_name
        party = $row.standardised_political_party_name
        date = [datetime]::ParseExact($row.date_of_purchase, 'dd-MM-yyyy',
            [Globalization.CultureInfo]::InvariantCulture)
        amount = [double]$row.amount
    }
}

function Get-Portfolio($group, $year) {
    $spending = ($group.Group | Measure-Object amount -Sum).Sum
    $recipients = @($group.Group | Group-Object party)
    $shares = foreach ($recipient in $recipients) {
        ($recipient.Group | Measure-Object amount -Sum).Sum / $spending
    }
    $hhi = ($shares | ForEach-Object { $_ * $_ } | Measure-Object -Sum).Sum
    $parties = $group.Group.party

    [pscustomobject]@{
        donor = $group.Group[0].donor
        year = $year
        total_inr = $spending
        parties = $recipients.Count
        hhi = $hhi
        effective_parties = 1 / $hhi
        bjp_and_inc = [int]($parties -contains 'Bharatiya Janata Party' -and
            $parties -contains 'Indian National Congress')
        top_share = ($shares | Measure-Object -Maximum).Maximum
        bonds = $group.Count
    }
}

$donors = @($transactions | Group-Object donor | ForEach-Object { Get-Portfolio $_ 'all' })
$donorYears = @($transactions | Group-Object donor, {$_.date.Year} |
    ForEach-Object { Get-Portfolio $_ $_.Group[0].date.Year })
$donors | Export-Csv "$output/donor_lifetime.csv"
$donorYears | Export-Csv "$output/donor_year.csv"

function Summarize-Portfolio($portfolios, $period) {
    $diversified = @($portfolios | Where-Object parties -gt 1)
    $total = ($portfolios | Measure-Object total_inr -Sum).Sum
    [pscustomobject]@{
        period = $period
        donors = $portfolios.Count
        multi_party_donors = $diversified.Count
        multi_party_pct = 100 * $diversified.Count / $portfolios.Count
        multi_party_spending_pct = 100 * ($diversified | Measure-Object total_inr -Sum).Sum / $total
        donors_bjp_and_inc = ($portfolios | Measure-Object bjp_and_inc -Sum).Sum
        average_hhi = ($portfolios | Measure-Object hhi -Average).Average
        amount_inr = $total
    }
}

$summaries = @(
    Summarize-Portfolio $donors 'all'
    $donorYears | Group-Object year | ForEach-Object { Summarize-Portfolio $_.Group $_.Name }
)
$summaries | Export-Csv "$output/hedging_summary.csv"

# Figure 1: divide the sample into equal-sized spending quartiles.
$ranked = @($donors | Sort-Object total_inr)
$quartiles = for ($q = 0; $q -lt 4; $q++) {
    $start = [math]::Floor($ranked.Count * $q / 4)
    $end = [math]::Floor($ranked.Count * ($q + 1) / 4) - 1
    $group = @($ranked[$start..$end])
    $multi = @($group | Where-Object parties -gt 1)
    [pscustomobject]@{
        quartile = $q + 1
        donors = $group.Count
        min_spend_inr = $group[0].total_inr
        max_spend_inr = $group[-1].total_inr
        multi_donors = $multi.Count
        multi_pct = 100 * $multi.Count / $group.Count
        mean_hhi = ($group | Measure-Object hhi -Average).Average
    }
}
$quartiles | Export-Csv "$output/spending_quartiles.csv"

# Figure 2: distinguish contemporaneous contributions from long-run switching.
$windows = foreach ($unit in 'day', 'month', 'year') {
    $groups = switch ($unit) {
        'day' { @($transactions | Group-Object donor, {$_.date.ToString('yyyy-MM-dd')}) }
        'month' { @($transactions | Group-Object donor, {$_.date.ToString('yyyy-MM')}) }
        'year' { @($transactions | Group-Object donor, {$_.date.Year}) }
    }
    $multi = @($groups | Where-Object { @($_.Group.party | Sort-Object -Unique).Count -gt 1 })
    $both = @($groups | Where-Object {
        $_.Group.party -contains 'Bharatiya Janata Party' -and
        $_.Group.party -contains 'Indian National Congress'
    })
    [pscustomobject]@{
        granularity = $unit
        donor_periods = $groups.Count
        multi_party_periods = $multi.Count
        multi_party_unique_donors = @($multi | ForEach-Object {$_.Group[0].donor} | Sort-Object -Unique).Count
        both_bjp_inc_periods = $both.Count
        both_bjp_inc_unique_donors = @($both | ForEach-Object {$_.Group[0].donor} | Sort-Object -Unique).Count
    }
}
$windows | Export-Csv "$output/same_period_hedging.csv"

# Figure 4: bond count is a mechanical constraint on diversification.
$bins = $donors | Group-Object {
    if ($_.bonds -eq 1) { '1' }
    elseif ($_.bonds -le 5) { '2-5' }
    elseif ($_.bonds -le 20) { '6-20' }
    elseif ($_.bonds -le 100) { '21-100' }
    else { '101+' }
} | ForEach-Object {
    $multi = @($_.Group | Where-Object parties -gt 1)
    [pscustomobject]@{
        bond_count_bin = $_.Name
        donors = $_.Count
        multi = $multi.Count
        multi_pct = 100 * $multi.Count / $_.Count
    }
}
$bins | Export-Csv "$output/bond_count_hedging.csv"

Write-Host "Organizational donors: $($donors.Count)"
Write-Host "Paid matched bond transactions: $($transactions.Count)"
$summaries | Format-Table
