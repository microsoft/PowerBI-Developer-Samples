$scriptPath = Join-Path (Split-Path $PSScriptRoot -Parent) 'copyWorkspace.ps1'
$tokens = $null
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($scriptPath, [ref]$tokens, [ref]$parseErrors)
if ($parseErrors.Count) {
    throw "Failed to parse copyWorkspace.ps1: $parseErrors"
}

$assignments = $ast.FindAll({
    param($node)
    $node -is [System.Management.Automation.Language.AssignmentStatementAst]
}, $true)
$nameAssignment = $assignments | Where-Object { $_.Left.Extent.Text -eq '$report_name' } | Select-Object -First 1
$pathAssignment = $assignments | Where-Object { $_.Left.Extent.Text -eq '$temp_path' }
$importAssignment = $assignments | Where-Object { $_.Right.Extent.Text -like '*datasetDisplayName=*' }
if (-not $nameAssignment -or @($pathAssignment).Count -ne 1 -or @($importAssignment).Count -ne 1) {
    throw 'Could not identify the report export and import assignments'
}

$temp_path_root = Join-Path $PSScriptRoot 'pbi-copy-workspace-temp-storage'
$target_group_path = 'myorg/groups/target'
$paths = @{}
$names = @('../outside', '..\outside', '/absolute/report', 'C:\outside\report', 'same', 'same', '报告')
foreach ($name in $names) {
    $report = [pscustomobject]@{ name = $name }
    . ([scriptblock]::Create($nameAssignment.Extent.Text))
    . ([scriptblock]::Create($pathAssignment.Extent.Text))
    . ([scriptblock]::Create($importAssignment.Extent.Text))

    if ([System.IO.Path]::GetDirectoryName($temp_path) -ne $temp_path_root -or
        [System.IO.Path]::GetFileName($temp_path) -notmatch '^[0-9a-fA-F-]{36}\.pbix$') {
        throw "Unsafe export path for report '$name': $temp_path"
    }
    if ($paths.ContainsKey($temp_path)) {
        throw "Export path was reused: $temp_path"
    }
    $paths[$temp_path] = $true
    if ($report_name -cne $name -or $uri -cne "https://api.powerbi.com/v1.0/$target_group_path/imports/?datasetDisplayName=$name.pbix&nameConflict=Abort") {
        throw "Import display name changed for report '$name'"
    }
}

Write-Host 'Report export path tests passed.'
