# Windows counterpart of scripts/patch-xqilla.sh.
# C++20 requires the document-order comparator to be const.
param([Parameter(Mandatory)][string] $SourceDir)

$ErrorActionPreference = 'Stop'

$file = Join-Path $SourceDir 'include\xqilla\ast\XQDocumentOrder.hpp'
$old  = 'bool operator()(const Node::Ptr &first, const Node::Ptr &second)'
$new  = $old + ' const'

if (-not (Test-Path -LiteralPath $file)) { throw "Not found: $file" }

$text = Get-Content -LiteralPath $file -Raw

if ($text.Contains($new)) {
    Write-Host 'XQilla comparator already patched'
    return
}
if (-not $text.Contains($old)) {
    throw "Comparator not found in $file - the source may have changed"
}

Write-Host 'Patching XQilla comparator'
# Anchor on the line break so only the definition, not a longer line, matches.
$text = $text.Replace("$old`r`n", "$new`r`n").Replace("$old`n", "$new`n")
Set-Content -LiteralPath $file -Value $text -NoNewline
