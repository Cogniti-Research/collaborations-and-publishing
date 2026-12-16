<#
.SYNOPSIS
Brings the contents cards in index.md into line with the published document.

.DESCRIPTION
Reads the section (##) and topic (###) headings in the document, then updates index.md:
- adds a card for each new topic, linking to it, with the first short line under its heading as a subtitle,
- adds a single card for a section with no topics, linking to the section itself,
- removes cards for topics that are no longer in the document,
- puts sections and cards in the same order as the document.

Everything already in index.md is kept as written: the front matter, section names and descriptions, and
the wording of existing cards. Tidy a new card's wording in index.md once and later runs leave it alone.

Card links use the anchors that assets/js/site.js gives each heading on the document page (its text made
into a slug, e.g. #research-pitches). ConvertTo-Slug and the de-duplication must stay in step with it.

Runs from the pre-commit hook in scripts/hooks, and works in Windows PowerShell 5.1 and PowerShell 7.
#>
param(
    [string]$DocumentPath = (Join-Path $PSScriptRoot "../content/Cogniti SoTL Collaboration Opportunities 2027.md"),
    [string]$IndexPath = (Join-Path $PSScriptRoot "../index.md")
)

$ErrorActionPreference = "Stop"

# .NET file calls resolve relative paths against the process directory, so pass them full paths.
$DocumentPath = (Resolve-Path -LiteralPath $DocumentPath).Path
$IndexPath = (Resolve-Path -LiteralPath $IndexPath).Path

# The document's permalink, relative to the home page.
$DocumentUrl = "opportunities/"

# A line under a heading longer than this is body text, too long for a card's subtitle.
$MaxSubtitleLength = 100

function Read-TextLines([string]$path) {
    # ReadAllText reads UTF-8 with or without a BOM; Get-Content in PowerShell 5.1 would assume ANSI.
    $text = [System.IO.File]::ReadAllText($path)
    return , ($text -replace "`r`n", "`n" -split "`n")
}

# Matches what a browser shows for a heading: link text without its URL, no escapes or emphasis markers.
function ConvertTo-PlainText([string]$markdown) {
    $text = $markdown -replace '\[([^\]]*)\]\([^)]*\)', '$1'
    $text = $text -replace '\\(.)', '$1'
    $text = $text -replace '\*', ''
    $text = $text -replace '(?<![A-Za-z0-9])_|_(?![A-Za-z0-9])', ''
    return $text.Trim()
}

# Same steps as slugify in assets/js/site.js.
function ConvertTo-Slug([string]$text) {
    $slug = $text.ToLowerInvariant().Normalize([System.Text.NormalizationForm]::FormKD)
    $slug = $slug -creplace '[^a-z0-9_\s-]', ''
    return ($slug.Trim() -creplace '[\s_]+', '-')
}

# The first line under a heading, as plain text, when it is short enough for a card's subtitle.
function Get-Subtitle($lines, [int]$headingIndex) {
    for ($position = $headingIndex + 1; $position -lt $lines.Count; $position++) {
        $line = $lines[$position].Trim()
        if (-not $line) {
            continue
        }
        if ($line -match '^(#|[-*|>]\s|\d+\.\s)') {
            return ""
        }
        $plain = ConvertTo-PlainText $line
        if ($plain.Length -le $MaxSubtitleLength) {
            return $plain
        }
        return ""
    }
    return ""
}

function New-Card([string]$title, [string]$anchor, [string]$subtitle) {
    $linkText = $title -replace '([\[\]])', '\$1'
    $lines = @("- [" + $linkText + "](" + $DocumentUrl + "#" + $anchor + ")")
    if ($subtitle) {
        $lines += "  " + $subtitle
    }
    return , $lines
}

# Sections and topics in document order, with the same de-duplicated anchors the document page uses.
function Read-Document([string]$path) {
    $lines = Read-TextLines $path
    $sections = New-Object System.Collections.ArrayList
    $usedAnchors = @{}
    $section = $null

    $start = 0
    if ($lines.Count -gt 0 -and $lines[0] -eq "---") {
        for ($start = 1; $start -lt $lines.Count; $start++) {
            if ($lines[$start] -eq "---") {
                $start++
                break
            }
        }
    }

    for ($position = $start; $position -lt $lines.Count; $position++) {
        $heading = [regex]::Match($lines[$position], '^(?<level>#{2,3})\s+(?<text>.+?)\s*$')
        if (-not $heading.Success) {
            continue
        }
        $plain = ConvertTo-PlainText $heading.Groups["text"].Value
        $baseAnchor = ConvertTo-Slug $plain
        $anchor = $baseAnchor
        for ($suffix = 2; $usedAnchors.ContainsKey($anchor); $suffix++) {
            $anchor = $baseAnchor + "-" + $suffix
        }
        $usedAnchors[$anchor] = $true
        $entry = [pscustomobject]@{ Heading = $plain; Anchor = $anchor; Subtitle = (Get-Subtitle $lines $position) }

        if ($heading.Groups["level"].Value -eq "##") {
            $section = [pscustomobject]@{ Name = $plain; Self = $entry; Topics = (New-Object System.Collections.ArrayList) }
            [void]$sections.Add($section)
        }
        elseif ($section) {
            [void]$section.Topics.Add($entry)
        }
    }
    return , $sections
}

# Splits index.md into front matter, the text before the first section, and sections with their cards.
function Read-Index([string]$path) {
    $lines = Read-TextLines $path
    $index = [pscustomobject]@{
        FrontMatter = (New-Object System.Collections.ArrayList)
        Intro = (New-Object System.Collections.ArrayList)
        Sections = (New-Object System.Collections.ArrayList)
    }

    $position = 0
    if ($lines.Count -gt 0 -and $lines[0] -eq "---") {
        [void]$index.FrontMatter.Add($lines[0])
        for ($position = 1; $position -lt $lines.Count; $position++) {
            [void]$index.FrontMatter.Add($lines[$position])
            if ($lines[$position] -eq "---") {
                $position++
                break
            }
        }
    }

    $section = $null
    $card = $null
    for (; $position -lt $lines.Count; $position++) {
        $line = $lines[$position]
        $sectionHeading = [regex]::Match($line, '^##\s+(?<name>.+?)\s*$')
        $cardLink = [regex]::Match($line, '^[-*]\s+\[.*\]\(' + [regex]::Escape($DocumentUrl) + '#(?<anchor>[^)\s]+)\)')

        if ($sectionHeading.Success) {
            $section = [pscustomobject]@{
                Name = $sectionHeading.Groups["name"].Value
                Description = (New-Object System.Collections.ArrayList)
                Cards = [ordered]@{}
            }
            [void]$index.Sections.Add($section)
            $card = $null
        }
        elseif ($section -and $cardLink.Success) {
            $card = New-Object System.Collections.ArrayList
            [void]$card.Add($line)
            $section.Cards[$cardLink.Groups["anchor"].Value] = $card
        }
        elseif ($card -and $line -match '^\s+\S') {
            [void]$card.Add($line)
        }
        else {
            $card = $null
            if ($section) {
                [void]$section.Description.Add($line)
            }
            else {
                [void]$index.Intro.Add($line)
            }
        }
    }
    return $index
}

function Get-TrimmedBlock($lines) {
    $block = @($lines)
    $first = 0
    $last = $block.Count - 1
    while ($first -le $last -and -not $block[$first].Trim()) {
        $first++
    }
    while ($last -ge $first -and -not $block[$last].Trim()) {
        $last--
    }
    if ($first -gt $last) {
        return , @()
    }
    return , $block[$first..$last]
}

# The topics a section's cards link to: its ### topics, or the section itself when it has none.
function Get-CardEntries($section) {
    if ($section.Topics.Count -gt 0) {
        return , @($section.Topics)
    }
    return , @($section.Self)
}

# The index section that already holds most of this section's cards, else one with the same name.
function Find-IndexSection($section, $indexSections, $claimed) {
    $entries = Get-CardEntries $section
    $best = $null
    $bestCount = 0
    foreach ($indexSection in $indexSections) {
        if ($claimed.Contains($indexSection)) {
            continue
        }
        $count = @($entries | Where-Object { $indexSection.Cards.Contains($_.Anchor) }).Count
        if ($count -gt $bestCount) {
            $best = $indexSection
            $bestCount = $count
        }
    }
    if ($best) {
        return $best
    }
    foreach ($indexSection in $indexSections) {
        if (-not $claimed.Contains($indexSection) -and (ConvertTo-Slug $indexSection.Name) -eq (ConvertTo-Slug $section.Name)) {
            return $indexSection
        }
    }
    return $null
}

$sections = Read-Document $DocumentPath
$index = Read-Index $IndexPath

$existingCards = @{}
foreach ($indexSection in $index.Sections) {
    foreach ($anchor in $indexSection.Cards.Keys) {
        $existingCards[$anchor] = $indexSection.Cards[$anchor]
    }
}

$output = New-Object System.Collections.ArrayList
if ($index.FrontMatter.Count -gt 0) {
    $output.AddRange(@($index.FrontMatter))
    [void]$output.Add("")
}
$intro = Get-TrimmedBlock $index.Intro
if ($intro.Count -gt 0) {
    $output.AddRange($intro)
    [void]$output.Add("")
}

$claimed = New-Object System.Collections.ArrayList
$added = 0
foreach ($section in $sections) {
    $indexSection = Find-IndexSection $section $index.Sections $claimed
    $name = $section.Name
    $description = @()
    if ($indexSection) {
        [void]$claimed.Add($indexSection)
        $name = $indexSection.Name
        $description = Get-TrimmedBlock $indexSection.Description
    }

    [void]$output.Add("## " + $name)
    [void]$output.Add("")
    if ($description.Count -gt 0) {
        $output.AddRange($description)
        [void]$output.Add("")
    }
    foreach ($entry in (Get-CardEntries $section)) {
        if ($existingCards.ContainsKey($entry.Anchor)) {
            $output.AddRange(@($existingCards[$entry.Anchor]))
        }
        else {
            $output.AddRange((New-Card $entry.Heading $entry.Anchor $entry.Subtitle))
            $added++
        }
    }
    [void]$output.Add("")
}

$original = [System.IO.File]::ReadAllText($IndexPath)
$newline = "`n"
if ($original.Contains("`r`n")) {
    $newline = "`r`n"
}
$updated = (($output -join "`n").TrimEnd() + "`n") -replace "`n", $newline

if ($updated -ne $original) {
    [System.IO.File]::WriteAllText($IndexPath, $updated, (New-Object System.Text.UTF8Encoding $false))
    Write-Host "index.md updated ($added new card(s))."
}
