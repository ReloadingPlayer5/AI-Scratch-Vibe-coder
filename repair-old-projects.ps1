$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$downloads = Join-Path $env:USERPROFILE 'Downloads'
$outputDir = Join-Path $downloads 'Game.exe\Fixed Scratch Projects'
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
$created = [System.Collections.Generic.List[string]]::new()

foreach ($source in Get-ChildItem -LiteralPath $downloads -Filter '*.sb3' -File) {
    $inputZip = [System.IO.Compression.ZipFile]::OpenRead($source.FullName)
    try {
        $projectEntry = $inputZip.GetEntry('project.json')
        if (!$projectEntry) { continue }
        $reader = [System.IO.StreamReader]::new($projectEntry.Open())
        try { $project = ConvertFrom-Json -InputObject $reader.ReadToEnd() -AsHashtable }
        finally { $reader.Dispose() }
        if ($project.meta.agent -ne 'Bubble Scratch Studio') { continue }

        $assets = [System.Collections.Generic.Dictionary[string, byte[]]]::new([System.StringComparer]::Ordinal)
        foreach ($target in $project.targets) {
            foreach ($costume in $target.costumes) {
                $assetEntry = $inputZip.GetEntry([string]$costume.md5ext)
                if (!$assetEntry) { throw "Missing costume asset '$($costume.md5ext)' in $($source.Name)." }
                $assetStream = $assetEntry.Open()
                $memory = [System.IO.MemoryStream]::new()
                try { $assetStream.CopyTo($memory); $bytes = $memory.ToArray() }
                finally { $assetStream.Dispose(); $memory.Dispose() }
                $hash = [Convert]::ToHexString([System.Security.Cryptography.MD5]::HashData($bytes)).ToLowerInvariant()
                $extension = ([string]$costume.dataFormat).ToLowerInvariant()
                $costume.assetId = $hash
                $costume.md5ext = "$hash.$extension"
                $assets[$costume.md5ext] = $bytes
            }
            foreach ($block in $target.blocks.Values) {
                if ($block -is [System.Collections.IDictionary] -and !$block.topLevel) {
                    $block.Remove('x'); $block.Remove('y')
                }
            }
        }

        $destination = Join-Path $outputDir ($source.BaseName + ' (Fixed).sb3')
        $outputStream = [System.IO.File]::Create($destination)
        try {
            $outputZip = [System.IO.Compression.ZipArchive]::new($outputStream, [System.IO.Compression.ZipArchiveMode]::Create)
            try {
                $newProjectEntry = $outputZip.CreateEntry('project.json', [System.IO.Compression.CompressionLevel]::Optimal)
                $writer = [System.IO.StreamWriter]::new($newProjectEntry.Open(), [System.Text.UTF8Encoding]::new($false))
                try { $writer.Write((ConvertTo-Json -InputObject $project -Depth 100 -Compress)) }
                finally { $writer.Dispose() }
                foreach ($asset in $assets.GetEnumerator()) {
                    $newAssetEntry = $outputZip.CreateEntry($asset.Key, [System.IO.Compression.CompressionLevel]::Optimal)
                    $stream = $newAssetEntry.Open()
                    try { $stream.Write($asset.Value, 0, $asset.Value.Length) }
                    finally { $stream.Dispose() }
                }
            }
            finally { $outputZip.Dispose() }
        }
        finally { $outputStream.Dispose() }
        $checkZip = [System.IO.Compression.ZipFile]::OpenRead($destination)
        try {
            $checkEntry = $checkZip.GetEntry('project.json')
            $checkReader = [System.IO.StreamReader]::new($checkEntry.Open())
            try { $checkProject = ConvertFrom-Json -InputObject $checkReader.ReadToEnd() -AsHashtable }
            finally { $checkReader.Dispose() }
            foreach ($checkTarget in $checkProject.targets) {
                foreach ($checkBlock in $checkTarget.blocks.Values) {
                    if ($checkBlock -is [System.Collections.IDictionary] -and !$checkBlock.topLevel -and ($checkBlock.Contains('x') -or $checkBlock.Contains('y'))) {
                        throw "Validation failed: a nested block still has top-level coordinates in $($source.Name)."
                    }
                }
                foreach ($checkCostume in $checkTarget.costumes) {
                    $checkAsset = $checkZip.GetEntry($checkCostume.md5ext)
                    if (!$checkAsset) { throw "Validation failed: asset $($checkCostume.md5ext) is missing." }
                    $checkAssetStream = $checkAsset.Open()
                    try { $checkHash = [Convert]::ToHexString([System.Security.Cryptography.MD5]::HashData($checkAssetStream)).ToLowerInvariant() }
                    finally { $checkAssetStream.Dispose() }
                    if ($checkHash -ne $checkCostume.assetId -or $checkCostume.md5ext -ne "$checkHash.$($checkCostume.dataFormat)") {
                        throw "Validation failed: asset hash does not match in $($source.Name)."
                    }
                }
            }
        }
        finally { $checkZip.Dispose() }
        $created.Add($destination)
    }
    finally { $inputZip.Dispose() }
}

$created
