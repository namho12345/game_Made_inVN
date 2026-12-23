# Tao file giong cau ho bang giong doc Windows (SAPI) + hieu ung ffmpeg kieu "het xung tran".
# Chay:  powershell -ExecutionPolicy Bypass -File tools\make_voices.ps1
# Ket qua: audio\voice\en\<khoa>_<so>.wav  (danh sach cau phai khop VOICE_LINES_EN trong scripts\data.gd)
#
# Cach lam cho giong "het":
#  1. SSML: ca cau cao giong + to; tu cuoi keo dai va vut len ("Hold the waaalls!").
#  2. ffmpeg: day am luong roi soft-clip (khan, re nhu gao), tang dai 2-3 kHz, vang chien truong.
#  3. Trai linh / tiep vien: chong 3 giong lech cao do + lech thoi gian = ca doi cung ho.
param([string]$Lang = "en")
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Speech

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root "audio\voice\$Lang"
New-Item -ItemType Directory -Force $out | Out-Null
$tmp = Join-Path $env:TEMP "thanhluy_voice"
New-Item -ItemType Directory -Force $tmp | Out-Null

# Cau doc (ten "Van Phong" viet theo cach doc tieng Anh de TTS phat am gan dung)
$lines = [ordered]@{
    "archer_build"      = @("Crossbows strung!", "Bamboo post manned!")
    "archer_select"     = @("Awaiting your mark!", "Sharp eyes, steady hands!", "Point, and we loose!")
    "archer_upgrade"    = @("Heavier bolts!")
    "barracks_build"    = @("Spears, to your posts!", "Camp is raised!")
    "barracks_select"   = @("We hold this road!", "Spearmen standing by!", "None shall slip past!")
    "barracks_upgrade"  = @("New armor, new spirit!")
    "mage_build"        = @("The crystal awakens.", "Light has arrived.")
    "mage_select"       = @("Power of the sacred stone.", "The light shows the way.", "The crystal listens.")
    "mage_upgrade"      = @("The crystal burns brighter!")
    "artillery_build"   = @("Load the stone! Pull the rope!", "Catapult in position!")
    "artillery_select"  = @("Boulders ready!", "Show me where to strike!", "Ropes taut, awaiting orders!")
    "artillery_upgrade" = @("Bigger stones, harder hits!")
    "hero_select"       = @("Van Fong, at your command!", "My blade is drawn!", "The general is here!")
    "hero_move"         = @("Onward!", "Follow me!", "Understood!")
    "hero_respawn"      = @("I have returned!")
    "hero_levelup"      = @("I grow stronger!")
    "reinf"             = @("Militia, reporting in!")
    "wave"              = @("The enemy comes! Hold the walls!")
}

$male = "Microsoft David Desktop"
$female = "Microsoft Zira Desktop"

# Chuoi xu ly chung
$trim  = "silenceremove=start_periods=1:start_threshold=-45dB,highpass=f=110"
$shout = "volume=14dB,asoftclip=type=tanh,equalizer=f=2600:t=q:w=1.2:g=6,equalizer=f=220:t=q:w=1:g=3,lowpass=f=7500"
$hall  = "aecho=0.85:0.55:70|130|210:0.32|0.22|0.12"
$comp  = "acompressor=threshold=-22dB:ratio=6:attack=3:release=90:makeup=5,alimiter=limit=0.95"
$army  = "asplit=3[a][b][c];[b]asetrate=22050*0.92,aresample=22050,adelay=40[b2];[c]asetrate=22050*1.08,aresample=22050,adelay=75[c2];[a][b2][c2]amix=inputs=3:normalize=0"

# nhom -> giong, cao do SSML ca cau, toc do, keo dai tu cuoi, cao do tu cuoi, chuoi ffmpeg
$groups = @{
    "hero"      = @{ v = $male;   pitch = "+15%"; rate = "+5%";  tail = "-45%"; tpitch = "+35%"; fx = "$trim,asetrate=22050*0.93,aresample=22050,$shout,$hall,$comp" }
    "archer"    = @{ v = $male;   pitch = "+20%"; rate = "+15%"; tail = "-35%"; tpitch = "+30%"; fx = "$trim,asetrate=22050*1.03,aresample=22050,$shout,$comp" }
    "barracks"  = @{ v = $male;   pitch = "+15%"; rate = "+5%";  tail = "-45%"; tpitch = "+35%"; fx = "$trim,$army,$shout,$hall,$comp" }
    "artillery" = @{ v = $male;   pitch = "+5%";  rate = "+0%";  tail = "-40%"; tpitch = "+25%"; fx = "$trim,asetrate=22050*0.87,aresample=22050,$shout,$comp" }
    "mage"      = @{ v = $female; pitch = "-5%";  rate = "-10%"; tail = "-30%"; tpitch = "+10%"; fx = "$trim,aecho=0.8:0.75:90|180|300:0.4|0.28|0.16,flanger=delay=2:depth=2,$comp" }
    "reinf"     = @{ v = $male;   pitch = "+20%"; rate = "+10%"; tail = "-40%"; tpitch = "+35%"; fx = "$trim,$army,$shout,$comp" }
    "wave"      = @{ v = $male;   pitch = "+15%"; rate = "+0%";  tail = "-55%"; tpitch = "+40%"; fx = "$trim,asetrate=22050*0.92,aresample=22050,$shout,aecho=0.85:0.6:150|300|450:0.35|0.22|0.12,$comp" }
}

function Make-Ssml($text, $g) {
    $words = $text -split " "
    $head = ($words[0..($words.Count - 2)] -join " ")
    $last = $words[-1]
    if ($words.Count -eq 1) { $head = "" }
    return "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='en-US'>" +
        "<prosody pitch='$($g.pitch)' rate='$($g.rate)' volume='x-loud'>$head " +
        "<prosody rate='$($g.tail)' pitch='$($g.tpitch)'>$last</prosody></prosody></speak>"
}

$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
$fmt = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(22050,
    [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen, [System.Speech.AudioFormat.AudioChannel]::Mono)
$count = 0
foreach ($key in $lines.Keys) {
    $g = $groups[($key -split "_")[0]]
    for ($i = 0; $i -lt $lines[$key].Count; $i++) {
        $raw = Join-Path $tmp "$($key)_$i.wav"
        $synth.SelectVoice($g.v)
        $synth.Volume = 100
        $synth.SetOutputToWaveFile($raw, $fmt)
        $synth.SpeakSsml((Make-Ssml $lines[$key][$i] $g))
        $synth.SetOutputToNull()
        $dst = Join-Path $out "$($key)_$i.wav"
        & ffmpeg -y -loglevel error -i $raw -filter_complex $g.fx -ar 22050 -ac 1 -c:a pcm_s16le $dst
        if ($LASTEXITCODE -ne 0) { throw "ffmpeg loi voi $key $i" }
        $count++
    }
}
$synth.Dispose()
Remove-Item -Recurse -Force $tmp
Write-Output "Da tao $count file giong trong $out"
