# Read XNB's LZX frames with tModLoader's own FNA content decoder.
# No mod assembly is loaded. Input is a single font and output is binary.
$ErrorActionPreference = 'Stop'
$library = $env:RIFT_FNA
if (!$library) {
    $library = Join-Path ${env:ProgramFiles(x86)} 'Steam/steamapps/common/tModLoader/Libraries/FNA/1.0.0/FNA.dll'
}
$fna = [Reflection.Assembly]::LoadFrom((Get-Item -LiteralPath $library).FullName)
$type = $fna.GetType('Microsoft.Xna.Framework.Content.LzxDecoder', $true)
$decoder = [Activator]::CreateInstance($type, [Reflection.BindingFlags]'Instance,Public,NonPublic', $null, [object[]]@(16), $null)
$decode = $type.GetMethod('Decompress', [Reflection.BindingFlags]'Instance,Public,NonPublic')
$stream = [IO.MemoryStream]::new()
[Console]::OpenStandardInput().CopyTo($stream)
$stream.Position = 0
$reader = [IO.BinaryReader]::new($stream)
$magic = $reader.ReadBytes(6)
if ([Text.Encoding]::ASCII.GetString($magic,0,4) -ne 'XNBw' -or $magic[5] -ne 128) {throw 'Expected Windows XNB / LZX'}
if ($reader.ReadInt32() -ne $stream.Length) {throw 'Incorrect XNB size'}
$length = $reader.ReadInt32()
$output = [IO.MemoryStream]::new()
while ($output.Length -lt $length) {
    $unpacked = 32768
    $high = $reader.ReadByte()
    if ($high -eq 255) {
        $unpacked = 256 * $reader.ReadByte() + $reader.ReadByte()
        $high = $reader.ReadByte()
    }
    $packed = 256 * $high + $reader.ReadByte()
    $next = $stream.Position + $packed
    if (!$unpacked -or !$packed -or $next -gt $stream.Length) {throw 'Truncated XNB frame'}
    $result = $decode.Invoke($decoder, [object[]]@($stream,[int]$packed,$output,[int]$unpacked))
    if ($result -ne 0) {throw "Font decompression failed ($result)"}
    $stream.Position = $next
}
if ($output.Length -ne $length) {throw 'Wrong font payload length'}
$output.WriteTo([Console]::OpenStandardOutput())
