$ErrorActionPreference = 'Stop'
$port = 8765
$webRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$projRoot = Split-Path -Parent $webRoot
$dlDir = Join-Path $projRoot 'downloads'
New-Item -ItemType Directory -Force -Path $dlDir | Out-Null

$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("http://127.0.0.1:$port/")
$l.Start()
Write-Host "openhrv server: http://127.0.0.1:$port/"
Write-Host "Downloads: $dlDir"

function Send-Json($ctx, $obj, [int]$code = 200) {
  $json = $obj | ConvertTo-Json -Compress -Depth 6
  $b = [Text.Encoding]::UTF8.GetBytes($json)
  $ctx.Response.StatusCode = $code
  $ctx.Response.ContentType = 'application/json; charset=utf-8'
  $ctx.Response.ContentLength64 = $b.Length
  $ctx.Response.OutputStream.Write($b, 0, $b.Length)
}

function Send-Bytes($ctx, [byte[]]$b, $mime) {
  $ctx.Response.StatusCode = 200
  $ctx.Response.ContentType = $mime
  $ctx.Response.ContentLength64 = $b.Length
  $ctx.Response.OutputStream.Write($b, 0, $b.Length)
}

while ($l.IsListening) {
  $ctx = $null
  try {
    $ctx = $l.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response
    $path = $req.Url.LocalPath
    $method = $req.HttpMethod.ToUpperInvariant()

    if ($method -eq 'POST' -and $path -eq '/api/save') {
      $ms = New-Object IO.MemoryStream
      $buf = New-Object byte[] 65536
      $total = 0
      while (($n = $req.InputStream.Read($buf, 0, $buf.Length)) -gt 0) {
        $total += $n
        if ($total -gt 52428800) { throw 'payload too large (>50MB)' }
        $ms.Write($buf, 0, $n)
      }
      $body = [Text.Encoding]::UTF8.GetString($ms.ToArray()) | ConvertFrom-Json
      $name = [IO.Path]::GetFileName([string]$body.name)
      if ($name -notmatch '^[A-Za-z0-9._\-]{1,120}$') { throw 'invalid filename' }
      if ($name -eq '.' -or $name -eq '..') { throw 'invalid filename' }
      $bytes = [Convert]::FromBase64String([string]$body.data)
      $out = Join-Path $dlDir $name
      [IO.File]::WriteAllBytes($out, $bytes)
      Send-Json $ctx @{ ok = $true; name = $name; size = $bytes.Length; path = $out }
      Write-Host "SAVED $name ($($bytes.Length) bytes)"
    }
    elseif ($method -eq 'GET' -and $path -eq '/api/downloads') {
      $items = @(Get-ChildItem -LiteralPath $dlDir -File | Sort-Object LastWriteTime -Descending |
        ForEach-Object { @{ name = $_.Name; size = $_.Length; mtime = $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') } })
      Send-Json $ctx @{ ok = $true; dir = $dlDir; files = $items }
    }
    elseif ($method -eq 'GET' -and $path -eq '/api/open-downloads') {
      Start-Process explorer.exe -ArgumentList "`"$dlDir`""
      Send-Json $ctx @{ ok = $true; dir = $dlDir }
    }
    else {
      if ($path -eq '/') { $path = '/index.html' }
      $rel = $path.TrimStart('/')
      $rel = [Uri]::UnescapeDataString($rel)
      $f = [IO.Path]::GetFullPath((Join-Path $webRoot $rel))
      if (-not $f.StartsWith($webRoot, [StringComparison]::OrdinalIgnoreCase)) {
        $res.StatusCode = 403
      }
      elseif (Test-Path -LiteralPath $f -PathType Leaf) {
        $ext = [IO.Path]::GetExtension($f).ToLowerInvariant()
        $mime = switch ($ext) {
          '.html' { 'text/html; charset=utf-8' }
          '.js'   { 'application/javascript; charset=utf-8' }
          '.css'  { 'text/css; charset=utf-8' }
          '.csv'  { 'text/csv; charset=utf-8' }
          '.json' { 'application/json; charset=utf-8' }
          default { 'application/octet-stream' }
        }
        Send-Bytes $ctx ([IO.File]::ReadAllBytes($f)) $mime
      }
      else {
        $res.StatusCode = 404
      }
    }
  }
  catch {
    if ($ctx -and $ctx.Response -and -not $ctx.Response.OutputStream.CanWrite) { continue }
    try {
      $msg = $_.Exception.Message
      Send-Json $ctx @{ ok = $false; error = $msg } 500
    } catch {}
  }
  finally {
    if ($ctx) { try { $ctx.Response.Close() } catch {} }
  }
}
