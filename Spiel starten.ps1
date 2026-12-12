$ErrorActionPreference = 'Stop'
$pagePath = Join-Path $PSScriptRoot 'index.html'
$url = 'http://127.0.0.1:8766/'
if (-not (Test-Path -LiteralPath $pagePath)) { throw "index.html fehlt: $pagePath" }
function Open-GamePage {
    $edgePath = Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'
    if (Test-Path -LiteralPath $edgePath) { Start-Process -FilePath $edgePath -ArgumentList @('--new-window', $url) }
    else { Start-Process -FilePath $url }
}
try {
    $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 1
    if ($r.StatusCode -eq 200) { Open-GamePage; exit 0 }
} catch {}
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 8766)
$listener.Start()
Open-GamePage
$htmlBytes = [System.IO.File]::ReadAllBytes($pagePath)
while ($listener.Server.IsBound) {
    $client = $listener.AcceptTcpClient()
    try {
        $stream = $client.GetStream()
        $reader = [System.IO.StreamReader]::new($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
        $requestLine = $reader.ReadLine()
        while (($line = $reader.ReadLine()) -ne $null -and $line.Length -gt 0) {}
        $header = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nCache-Control: no-store`r`nConnection: close`r`nContent-Length: $($htmlBytes.Length)`r`n`r`n")
        $stream.Write($header, 0, $header.Length)
        $stream.Write($htmlBytes, 0, $htmlBytes.Length)
        $stream.Flush()
        $reader.Dispose()
    } catch {} finally { $client.Close() }
}
