# Re-shoots media/cratedig.png on generated demo sounds with neutral names, so the screenshot
# shows no real sample pack's product names.
# It points Cratedig at the demo folder for the shot and puts your own Cratedig settings back afterwards.
# Run from the website folder with every Cratedig window closed:  .\scripts\cratedig-demo.ps1
$ErrorActionPreference = 'Stop'
if (Get-Process Cratedig -ErrorAction SilentlyContinue) { throw 'Close Cratedig first: it shares its settings with this script.' }

$demo = Join-Path $env:TEMP 'cratedig-demo'
if (Test-Path $demo) { Remove-Item $demo -Recurse -Force }

# name -> seconds, ffmpeg aevalsrc expression. Loops are 4 bars at the tempo in their name.
function Bars([double]$bpm) { 16 * 60 / $bpm }
$noise = '(2*random(0)-1)'
$sounds = [ordered]@{
    'Demo Drums\Kick_Punchy_01.wav'                    = 0.6, 'sin(2*PI*(45+160*exp(-t*28))*t)*exp(-t*7)'
    'Demo Drums\Kick_Sub_02.wav'                       = 0.9, 'sin(2*PI*(40+90*exp(-t*20))*t)*exp(-t*4)'
    'Demo Drums\Snare_Crack_01.wav'                    = 0.4, "(0.6*$noise+0.5*sin(2*PI*190*t))*exp(-t*14)"
    'Demo Drums\Clap_Wide_01.wav'                      = 0.4, "$noise*(exp(-t*40)+0.8*exp(-abs(t-0.03)*60)+0.6*exp(-max(t-0.06,0)*12))*0.6"
    'Demo Drums\Hat_Closed_01.wav'                     = 0.15, "$noise*exp(-t*45)*0.7"
    'Demo Drums\Hat_Open_01.wav'                       = 0.5, "$noise*exp(-t*7)*0.6"
    'Demo Drums\Drum_Loop_Breakbeat_96bpm.wav'         = (Bars 96), "sin(2*PI*55*t)*exp(-mod(t,1.25)*9)+0.5*$noise*exp(-mod(t+0.625,1.25)*16)+0.25*$noise*exp(-mod(t,0.3125)*40)"
    'Demo Drums\Drum_Top_Loop_128bpm.wav'              = (Bars 128), "0.5*$noise*exp(-mod(t+0.234,0.469)*20)+0.3*$noise*exp(-mod(t,0.117)*50)"
    'Demo Drums\Perc_Shaker_Loop_120bpm.wav'           = (Bars 120), "0.4*$noise*exp(-mod(t,0.125)*30)*(0.6+0.4*sin(2*PI*2*t))"
    'Demo Keys and Bass\808_Long_F.wav'                = 1.8, 'sin(2*PI*43.65*t+3*exp(-t*20))*exp(-t*1.6)'
    'Demo Keys and Bass\Bass_Loop_Rolling_124bpm_Fmin.wav' = (Bars 124), 'sin(2*PI*(87.3+16*gte(mod(t,1.935),0.968))*t)*exp(-mod(t,0.242)*6)*0.8'
    'Demo Keys and Bass\Piano_Chords_Loop_90bpm_Amin.wav'  = (Bars 90), '(sin(2*PI*220*t)+sin(2*PI*261.6*t)+sin(2*PI*329.6*t))*exp(-mod(t,1.333)*2.5)*0.3'
    'Demo Keys and Bass\Keys_Rhodes_Loop_100bpm_Dmin.wav'  = (Bars 100), '(sin(2*PI*293.7*t)+sin(2*PI*349.2*t)+sin(2*PI*440*t))*exp(-mod(t,0.6)*4)*0.3*(0.8+0.2*sin(2*PI*5*t))'
    'Demo Keys and Bass\Synth_Lead_Loop_128bpm_Gmin.wav'   = (Bars 128), 'sin(2*PI*392*t+2*sin(2*PI*784*t))*exp(-mod(t,0.234)*8)*0.5'
    'Demo Keys and Bass\Synth_Pad_Eb.wav'              = 3.0, '(sin(2*PI*311.1*t)+sin(2*PI*392*t)+sin(2*PI*466.2*t))*min(t*2,1)*exp(-t*0.5)*0.3'
    'Demo Keys and Bass\Guitar_Strum_Loop_110bpm_Emin.wav' = (Bars 110), '(sin(2*PI*164.8*t)+0.7*sin(2*PI*246.9*t)+0.5*sin(2*PI*329.6*t))*exp(-mod(t,0.545)*5)*0.35'
    'Demo Vocals and FX\Vocal_Chop_Loop_124bpm_Cmin.wav'   = (Bars 124), 'sin(2*PI*(261.6+30*gte(mod(t,0.968),0.484))*t+0.8*sin(2*PI*5*t))*gte(mod(t,0.242),0.06)*exp(-mod(t,0.242)*5)*0.6'
    'Demo Vocals and FX\Vocal_Hey_One_Shot.wav'        = 0.5, 'sin(2*PI*(330-80*t)*t+sin(2*PI*660*t))*min(t*40,1)*exp(-t*6)*0.7'
    'Demo Vocals and FX\FX_Riser_128bpm.wav'           = (Bars 128), "($noise*0.4+0.4*sin(2*PI*(200+400*t/7.5)*t))*t/7.5"
    'Demo Vocals and FX\FX_Impact_01.wav'              = 2.0, "(sin(2*PI*50*t)+0.5*$noise)*exp(-t*2.5)*0.8"
}
foreach ($name in $sounds.Keys) {
    $seconds, $expr = $sounds[$name]
    $path = Join-Path $demo $name
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    & ffmpeg -y -loglevel error -f lavfi -i "aevalsrc='$expr':s=44100:d=$seconds" -ac 2 -c:a pcm_s16le $path
    if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed on $name" }
}

$settings = Join-Path $env:APPDATA 'Cratedig'
$backup = Join-Path $env:TEMP 'cratedig-settings-backup'
if (Test-Path $backup) { Remove-Item $backup -Recurse -Force }
if (Test-Path $settings) { Copy-Item $settings $backup -Recurse }
try {
    New-Item -ItemType Directory -Force $settings | Out-Null
    Remove-Item (Join-Path $settings 'index.txt') -ErrorAction SilentlyContinue
    $json = @{ folders = @($demo); favorites = @() } | ConvertTo-Json
    [IO.File]::WriteAllText((Join-Path $settings 'settings.json'), $json)   # UTF-8 without a BOM
    & (Join-Path $PSScriptRoot 'capture.ps1') -Only cratedig
}
finally {
    Remove-Item $settings -Recurse -Force
    if (Test-Path $backup) { Move-Item $backup $settings }
}
