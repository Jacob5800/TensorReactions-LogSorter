[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$LogsRoot = $(if ($env:TENSORREACTIONS_LOGS) { $env:TENSORREACTIONS_LOGS } else { Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Bots\FFXIVMinion64\LuaMods\TensorReactions\Logs' })
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$logsRoot = $LogsRoot
$logPath = Join-Path $PSScriptRoot 'tensorreaction-log-sorter.log'
$knownCategories = @('Alliance Raids', 'Normal Raids', 'Masked Carnivale', 'Deep Dungeons', 'Dungeons', 'Trials', 'Criterions', 'Extreme', 'Non-Duties', 'Other Duties', 'Savage', 'Ultimate', 'Unreal', 'Treasure Maps', 'Variant', 'Field Duties', 'Beastmaster', 'Guildhest', 'PvP')

function Write-LogOrganizerLog {
    param([string]$Message)
    $line = '[{0}] {1}{2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message, [Environment]::NewLine
    [System.IO.File]::AppendAllText($logPath, $line, [System.Text.UTF8Encoding]::new($false))
}

if (-not (Test-Path -LiteralPath $logsRoot -PathType Container)) {
    Write-LogOrganizerLog ('ERROR: TensorReactions Logs folder not found: {0}' -f $logsRoot)
    exit 2
}

# Learn the territory-ID-to-folder mapping from the already organized AnyoneCore logs.
$knownRoutes = @{}
$ambiguousIds = @{}
foreach ($category in $knownCategories) {
    $categoryPath = Join-Path $logsRoot $category
    if (-not (Test-Path -LiteralPath $categoryPath -PathType Container)) { continue }

    foreach ($organizedFile in (Get-ChildItem -LiteralPath $categoryPath -File -Recurse -Filter '*.lua' -ErrorAction SilentlyContinue)) {
        $relative = $organizedFile.FullName.Substring($logsRoot.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar))
        $parts = $relative.Split([char[]]@([IO.Path]::DirectorySeparatorChar))
        if ($parts.Length -lt 4) { continue }

        $reader = $null
        try {
            $reader = [IO.StreamReader]::new($organizedFile.FullName)
            $metadata = $null
            for ($lineIndex = 0; $lineIndex -lt 12 -and -not $reader.EndOfStream; $lineIndex++) {
                $line = $reader.ReadLine()
                if ($line -match '\[AnyoneCore\] Pull metadata:') { $metadata = $line; break }
            }
        }
        catch { continue }
        finally { if ($null -ne $reader) { $reader.Dispose() } }

        if ($metadata -and $metadata -match 'mapID=(\d+) \| dutyName=([^|]+) \| dutyType=([^|]+)') {
            $mapId = $Matches[1]
            $dutyFolder = $parts[1]
            if ($parts[0] -eq 'PvP') {
                if ($parts.Length -lt 5) { continue }
                $dutyFolder = Join-Path $parts[1] $parts[2]
            }
            $route = [pscustomobject]@{ Category = $parts[0]; DutyFolder = $dutyFolder }
            if ($ambiguousIds.ContainsKey($mapId)) { continue }
            if ($knownRoutes.ContainsKey($mapId)) {
                $existing = $knownRoutes[$mapId]
                if ($existing.Category -ne $route.Category -or $existing.DutyFolder -ne $route.DutyFolder) {
                    [void]$knownRoutes.Remove($mapId)
                    $ambiguousIds[$mapId] = $true
                }
            }
            else { $knownRoutes[$mapId] = $route }
        }
    }
}

$routeCache = @{}
foreach ($mapId in $knownRoutes.Keys) { $routeCache[$mapId] = $knownRoutes[$mapId] }
foreach ($mapId in $ambiguousIds.Keys) { $routeCache[$mapId] = $null }

# Confirmed route overrides for root debug logs whose files do not embed pull metadata.
$manualRoutes = @{
    '796' = [pscustomobject]@{ Category = 'Masked Carnivale'; DutyFolder = 'Masked Carnivale' }
    # Extreme trial routes approved 2026-11-29.
    '295' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Bowl of Embers (Extreme)' }
    '296' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Navel (Extreme)' }
    '297' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Howling Eye (Extreme)' }
    '348' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrel''s Ballad Ultima''s Bane' }
    '359' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Whorleater (Extreme)' }
    '364' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Thornmarch (Extreme)' }
    '375' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Striking Tree (Extreme)' }
    '378' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Akh Afah Amphitheatre (Extreme)' }
    '446' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Thok ast Thok (Extreme)' }
    '447' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Limitless Blue (Extreme)' }
    '524' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Containment Bay S1T7 (Extreme)' }
    '566' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrel''s Ballad Nidhogg''s Rage' }
    '577' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Containment Bay P1T6 (Extreme)' }
    '638' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Containment Bay Z1T9 (Extreme)' }
    '677' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Pool of Tribute (Extreme)' }
    '720' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Emanation (Extreme)' }
    '730' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrel''s Ballad Shinryu''s Domain' }
    '758' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Jade Stoa (Extreme)' }
    '762' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Great Hunt (Extreme)' }
    '779' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrel''s Ballad Tsukuyomi''s Pain' }
    '811' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Hells'' Kier (Extreme)' }
    '825' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Wreath of Snakes (Extreme)' }
    '912' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Cinder Drift (Extreme)' }
    '913' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Memoria Misera (Extreme)' }
    '923' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Seat of Sacrifice (Extreme)' }
    '935' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Castrum Marinum (Extreme)' }
    '951' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Cloud Deck (Extreme)' }
    '993' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrel''s Ballad Zodiark''s Fall' }
    '996' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrel''s Ballad Hydaelyn''s Call' }
    '998' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrel''s Ballad Endsinger''s Aria' }
    '1072' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Storm''s Crown (Extreme)' }
    '1096' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Mount Ordeals (Extreme)' }
    '1141' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Voidcast Dais (Extreme)' }
    '1169' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Abyssal Fracture (Extreme)' }
    '1196' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Worqor Lar Dor (Extreme)' }
    '1201' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Everkeep (Extreme)' }
    '1243' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrel''s Ballad Sphene''s Burden' }
    '1271' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'Recollection (Extreme)' }
    '1306' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Windward Wilds (Extreme)' }
    '1362' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Unmaking (Extreme)' }
    # Duty catalog routes approved 2026-11-29.
    '193' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Final Coil of Bahamut - Turn 1' }
    '194' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Final Coil of Bahamut - Turn 2' }
    '195' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Final Coil of Bahamut - Turn 3' }
    '196' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Final Coil of Bahamut - Turn 4' }
    '241' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Binding Coil of Bahamut - Turn 1' }
    '242' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Binding Coil of Bahamut - Turn 2' }
    '243' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Binding Coil of Bahamut - Turn 3' }
    '244' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Binding Coil of Bahamut - Turn 4' }
    '245' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Binding Coil of Bahamut - Turn 5' }
    '355' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Second Coil of Bahamut - Turn 1' }
    '356' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Second Coil of Bahamut - Turn 2' }
    '357' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Second Coil of Bahamut - Turn 3' }
    '358' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'the Second Coil of Bahamut - Turn 4' }
    '443' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Cuff of the Father' }
    '444' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Arm of the Father' }
    '445' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Burden of the Father' }
    '520' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Fist of the Son' }
    '521' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Cuff of the Son' }
    '522' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Arm of the Son' }
    '523' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Burden of the Son' }
    '580' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Eyes of the Creator' }
    '581' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Breath of the Creator' }
    '582' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Heart of the Creator' }
    '583' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alexander - The Soul of the Creator' }
    '691' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Deltascape V1.0' }
    '692' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Deltascape V2.0' }
    '693' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Deltascape V3.0' }
    '694' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Deltascape V4.0' }
    '729' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Rival Wings\Astragalos' }
    '732' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'the Forbidden Land, Eureka Anemos' }
    '733' = [pscustomobject]@{ Category = 'Ultimate'; DutyFolder = 'the Unending Coil of Bahamut (Ultimate)' }
    '748' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Sigmascape V1.0' }
    '749' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Sigmascape V2.0' }
    '750' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Sigmascape V3.0' }
    '751' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Sigmascape V4.0' }
    '763' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'the Forbidden Land, Eureka Pagos' }
    '777' = [pscustomobject]@{ Category = 'Ultimate'; DutyFolder = 'the Weapon''s Refrain (Ultimate)' }
    '791' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Rival Wings\Hidden Gorge' }
    '798' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alphascape V1.0' }
    '799' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alphascape V2.0' }
    '800' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alphascape V3.0' }
    '801' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Alphascape V4.0' }
    '849' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Gate Resurrection' }
    '850' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Gate Descent' }
    '851' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Gate Inundation' }
    '852' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Gate Sepulture' }
    '887' = [pscustomobject]@{ Category = 'Ultimate'; DutyFolder = 'the Epic of Alexander (Ultimate)' }
    '902' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Verse Fulmination' }
    '903' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Verse Furor' }
    '904' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Verse Iconoclasm' }
    '905' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Verse Refulgence' }
    '920' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'the Bozjan Southern Front' }
    '942' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Promise Umbra' }
    '943' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Promise Litany' }
    '944' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Promise Anamorphosis' }
    '945' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Eden''s Promise Eternity' }
    '975' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'Zadnor' }
    '1002' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Asphodelos The First Circle' }
    '1004' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Asphodelos The Second Circle' }
    '1006' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Asphodelos The Third Circle' }
    '1008' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Asphodelos The Fourth Circle' }
    '1081' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Abyssos The Fifth Circle' }
    '1083' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Abyssos The Sixth Circle' }
    '1085' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Abyssos The Seventh Circle' }
    '1087' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Abyssos The Eighth Circle' }
    '1147' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Anabaseios The Ninth Circle' }
    '1149' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Anabaseios The Tenth Circle' }
    '1151' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Anabaseios The Eleventh Circle' }
    '1153' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'Anabaseios The Twelfth Circle' }
    '1156' = [pscustomobject]@{ Category = 'Criterions'; DutyFolder = 'Another Mount Rokkon (Savage)' }
    '1179' = [pscustomobject]@{ Category = 'Criterions'; DutyFolder = 'Another Aloalo Island' }
    '1180' = [pscustomobject]@{ Category = 'Criterions'; DutyFolder = 'Another Aloalo Island (Savage)' }
    '1225' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Light-heavyweight M1' }
    '1227' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Light-heavyweight M2' }
    '1229' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Light-heavyweight M3' }
    '1231' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Light-heavyweight M4' }
    '1238' = [pscustomobject]@{ Category = 'Ultimate'; DutyFolder = 'Futures Rewritten (Ultimate)' }
    '1256' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Cruiserweight M1' }
    '1258' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Cruiserweight M2' }
    '1260' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Cruiserweight M3' }
    '1262' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Cruiserweight M4' }
    '1320' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Heavyweight M1' }
    '1322' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Heavyweight M2' }
    '1324' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Heavyweight M3' }
    '1326' = [pscustomobject]@{ Category = 'Normal Raids'; DutyFolder = 'AAC Heavyweight M4' }
    '1340' = [pscustomobject]@{ Category = 'Beastmaster'; DutyFolder = 'Second Board of the Unbroken' }
    '1341' = [pscustomobject]@{ Category = 'Beastmaster'; DutyFolder = 'Third Board of the Unbroken' }
    '1342' = [pscustomobject]@{ Category = 'Beastmaster'; DutyFolder = 'First Master''s Board' }
    '1343' = [pscustomobject]@{ Category = 'Beastmaster'; DutyFolder = 'Second Master''s Board' }
    '1363' = [pscustomobject]@{ Category = 'Ultimate'; DutyFolder = 'Dancing Mad (Ultimate)' }
    '191' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Pulling Poison Posies' }
    '215' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Basic Training Enemy Strongholds' }
    '216' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Hero on the Half Shell' }
    '219' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Flicking Sticks and Taking Names' }
    '221' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'More than a Feeler' }
    '222' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Annoy the Void' }
    '223' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Shadow and Claw' }
    '298' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Long Live the Queen' }
    '299' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Ward Up' }
    '300' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Solemn Trinity' }
    '380' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'the Second Coil of Bahamut (Savage) - Turn 1' }
    '381' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'the Second Coil of Bahamut (Savage) - Turn 2' }
    '382' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'the Second Coil of Bahamut (Savage) - Turn 3' }
    '383' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'the Second Coil of Bahamut (Savage) - Turn 4' }
    '449' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Fist of the Father (Savage)' }
    '450' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Cuff of the Father (Savage)' }
    '451' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Arm of the Father (Savage)' }
    '452' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Burden of the Father (Savage)' }
    '529' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Fist of the Son (Savage)' }
    '530' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Cuff of the Son (Savage)' }
    '531' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Arm of the Son (Savage)' }
    '532' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Burden of the Son (Savage)' }
    '584' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Eyes of the Creator (Savage)' }
    '585' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Breath of the Creator (Savage)' }
    '586' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Heart of the Creator (Savage)' }
    '587' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alexander - The Soul of the Creator (Savage)' }
    '695' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Deltascape V1.0 (Savage)' }
    '696' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Deltascape V2.0 (Savage)' }
    '697' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Deltascape V3.0 (Savage)' }
    '698' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Deltascape V4.0 (Savage)' }
    '752' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Sigmascape V1.0 (Savage)' }
    '753' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Sigmascape V2.0 (Savage)' }
    '754' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Sigmascape V3.0 (Savage)' }
    '755' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Sigmascape V4.0 (Savage)' }
    '802' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alphascape V1.0 (Savage)' }
    '803' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alphascape V2.0 (Savage)' }
    '804' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alphascape V3.0 (Savage)' }
    '805' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Alphascape V4.0 (Savage)' }
    '853' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Gate Resurrection (Savage)' }
    '854' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Gate Descent (Savage)' }
    '855' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Gate Inundation (Savage)' }
    '856' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Gate Sepulture (Savage)' }
    '906' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Verse Fulmination (Savage)' }
    '907' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Verse Furor (Savage)' }
    '908' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Verse Iconoclasm (Savage)' }
    '909' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Verse Refulgence (Savage)' }
    '937' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Delubrum Reginae (Savage)' }
    '946' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Promise Umbra (Savage)' }
    '947' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Promise Litany (Savage)' }
    '948' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Promise Anamorphosis (Savage)' }
    '949' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Eden''s Promise Eternity (Savage)' }
    '1003' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Asphodelos The First Circle (Savage)' }
    '1005' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Asphodelos The Second Circle (Savage)' }
    '1007' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Asphodelos The Third Circle (Savage)' }
    '1009' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Asphodelos The Fourth Circle (Savage)' }
    '1082' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Abyssos The Fifth Circle (Savage)' }
    '1084' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Abyssos The Sixth Circle (Savage)' }
    '1086' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Abyssos The Seventh Circle (Savage)' }
    '1088' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Abyssos The Eighth Circle (Savage)' }
    '1148' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Anabaseios The Ninth Circle (Savage)' }
    '1150' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Anabaseios The Tenth Circle (Savage)' }
    '1152' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Anabaseios The Eleventh Circle (Savage)' }
    '1154' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'Anabaseios The Twelfth Circle (Savage)' }
    '1226' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Light-heavyweight M1 (Savage)' }
    '1228' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Light-heavyweight M2 (Savage)' }
    '1230' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Light-heavyweight M3 (Savage)' }
    '1232' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Light-heavyweight M4 (Savage)' }
    '1257' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Cruiserweight M1 (Savage)' }
    '1259' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Cruiserweight M2 (Savage)' }
    '1261' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Cruiserweight M3 (Savage)' }
    '1263' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Cruiserweight M4 (Savage)' }
    '1321' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Heavyweight M1 (Savage)' }
    '1323' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Heavyweight M2 (Savage)' }
    '1325' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Heavyweight M3 (Savage)' }
    '1327' = [pscustomobject]@{ Category = 'Savage'; DutyFolder = 'AAC Heavyweight M4 (Savage)' }
    '558' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'the Aquapolis' }
    '712' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'the Lost Canals of Uznair' }
    '725' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'the Hidden Canals of Uznair' }
    '794' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'the Shifting Altars of Uznair' }
    '879' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'The Dungeons of Lyhe Ghiah' }
    '924' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'the Shifting Oubliettes of Lyhe Ghiah' }
    '1000' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'the Excitatron 6000' }
    '1123' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'the Shifting Gymnasion Agonon' }
    '1137' = [pscustomobject]@{ Category = 'Variant'; DutyFolder = 'Mount Rokkon' }
    '1315' = [pscustomobject]@{ Category = 'Variant'; DutyFolder = 'The Merchants Tale' }
    '151' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the World of Darkness' }
    '174' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Labyrinth of the Ancients' }
    '508' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Void Ark' }
    '556' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Weeping City of Mhach' }
    '565' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 41-50)' }
    '593' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 51-60)' }
    '594' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 61-70)' }
    '595' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 71-80)' }
    '596' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 81-90)' }
    '597' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 91-100)' }
    '598' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 101-110)' }
    '599' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 111-120)' }
    '600' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 121-130)' }
    '601' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 131-140)' }
    '602' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 141-150)' }
    '603' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 151-160)' }
    '604' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 161-170)' }
    '605' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 171-180)' }
    '606' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 181-190)' }
    '607' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 191-200)' }
    '627' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'Dun Scaith' }
    '734' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Royal City of Rabanastre' }
    '770' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '771' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '772' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '773' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '774' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '775' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '776' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Ridorana Lighthouse' }
    '780' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High (entrance)' }
    '782' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '783' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '784' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '785' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Heaven-on-High' }
    '826' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Orbonne Monastery' }
    '882' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Copied Factory' }
    '917' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Puppets'' Bunker' }
    '966' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Tower at Paradigm''s Breach' }
    '1054' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'Aglaia' }
    '1099' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1100' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1101' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1102' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1103' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1104' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1105' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1106' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1107' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1108' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos' }
    '1118' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'Euphrosyne' }
    '1124' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Eureka Orthos (entrance)' }
    '1178' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'Thaleia' }
    '1241' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'the Cloud of Darkness (Chaotic)' }
    '1311' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Final Verse (Quantum)' }
    '1333' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Final Verse' }
    '376' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Frontline\the Borderland Ruins (Secure)' }
    '1273' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Frontline\the Borderland Ruins (Secure)' }
    '431' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Frontline\Seal Rock (Seize)' }
    '554' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Frontline\the Fields of Glory (Shatter)' }
    '888' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Frontline\Onsal Hakair (Danshig Naadam)' }
    '1313' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Frontline\Worqor Chirteh (Triumph)' }
    '1032' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Palaistra' }
    '1058' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Palaistra' }
    '1033' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Volcanic Heart' }
    '1059' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Volcanic Heart' }
    '1034' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\Cloud Nine' }
    '1060' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\Cloud Nine' }
    '1116' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Clockwork Castletown' }
    '1117' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Clockwork Castletown' }
    '1138' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Red Sands' }
    '1139' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Red Sands' }
    '1293' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Bayside Battleground' }
    '1294' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\The Bayside Battleground' }
    '1357' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\Archeia Harmonias' }
    '1358' = [pscustomobject]@{ Category = 'PvP'; DutyFolder = 'Crystalline Conflict\Archeia Harmonias' }
    '132' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'New Gridania' }
    '133' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Old Gridania' }
    '134' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Middle La Noscea' }
    '138' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Western La Noscea' }
    '139' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Upper La Noscea' }
    '145' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Eastern Thanalan' }
    '148' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Central Shroud' }
    '152' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'East Shroud' }
    '154' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'North Shroud' }
    '155' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Coerthas Central Highlands' }
    '339' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Mist' }
    '214' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Basic Training Enemy Parties' }
    '1265' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Lower Jeuno' }
    '1055' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Unnamed Island' }
    '1122' = [pscustomobject]@{ Category = 'Ultimate'; DutyFolder = 'the Omega Protocol (Ultimate)' }
    '177' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Mizzenmast Inn' }
    '1185' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Tuliyollal' }
    '1186' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Solution Nine' }
    '220' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'All''s Well that Ends in the Well' }
    '192' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Stinging Back' }
    '190' = [pscustomobject]@{ Category = 'Guildhest'; DutyFolder = 'Under the Armor' }
    '795' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'the Forbidden Land Eureka Pyros' }
    '827' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'the Forbidden Land Eureka Hydatos' }
    '579' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Triple Triad Battlehall' }
    '181' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Limsa Lominsa' }
    '282' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private Cottage - Mist' }
    '342' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private Cottage - The Lavender Beds' }
    '344' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private Mansion - The Lavender Beds' }
    '345' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private Cottage - The Goblet' }
    '346' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private House - The Goblet' }
    '423' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Company Workshop - Mist' }
    '424' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Company Workshop - The Goblet' }
    '425' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Company Workshop - The Lavender Beds' }
    '641' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Shirogane' }
    '649' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private Cottage - Shirogane' }
    '653' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Company Workshop - Shirogane' }
    '979' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Empyreum' }
    '980' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private Cottage - Empyreum' }
    '984' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Company Workshop - Empyreum' }
    '1251' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Unnamed Territory - Map 1251' }
    '819' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Crystarium' }
    '982' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private Mansion - Empyreum' }
    '1197' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Blunderville Square' }
    '1319' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Auxesia' }
    '1359' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Gold Saucer' }
    '1360' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Keybound Square' }
    '833' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Howling Eye' }
    '834' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Messenger of the Winds' }
    '1165' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Blunderville' }
    '178' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Hourglass' }
    '250' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = "Wolves' Den Pier" }
    '963' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Radz-at-Han' }
    '817' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = "The Rak'tika Greatwood" }
    '961' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Elpis' }
    '1187' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Urqopacha' }
    '1188' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = "Kozama'uka" }
    '1190' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Shaaloani' }
    '1192' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Living Memory' }
    '1209' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'Cenote Ja Ja Gural' }
    '1279' = [pscustomobject]@{ Category = 'Treasure Maps'; DutyFolder = 'Vault Oneiron' }
    '1369' = [pscustomobject]@{ Category = 'Other Duties'; DutyFolder = 'The Dire Deepcroft' }
    '1280' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (entrance)' }
    '1249' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Unnamed Housing Interior - Map 1249' }
    '1376' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Unnamed Housing Interior - Map 1376' }
    '1155' = [pscustomobject]@{ Category = 'Criterions'; DutyFolder = 'Another Mount Rokkon' }
    '1316' = [pscustomobject]@{ Category = 'Variant'; DutyFolder = 'The Merchants Tale (Advanced)' }
    '1248' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'Jeuno The First Walk' }
    '1304' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'San dOria The Second Walk' }
    '372' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'Syrcus Tower' }
    '1368' = [pscustomobject]@{ Category = 'Alliance Raids'; DutyFolder = 'Windurst The Third Walk' }
    '1296' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrels Ballad Necrons Embrace' }
    '885' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrels Ballad Hadess Elegy' }
    '448' = [pscustomobject]@{ Category = 'Extreme'; DutyFolder = 'the Minstrels Ballad Thordans Reign' }
    '1317' = [pscustomobject]@{ Category = 'Criterions'; DutyFolder = 'Another Merchants Tale' }
    '1278' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Phantom Village' }
    '128' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Limsa Lominsa Upper Decks' }
    '129' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Limsa Lominsa Lower Decks' }
    '340' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Lavender Beds' }
    '341' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Goblet' }
    '1346' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'the Occult Crescent - North Horn' }
    '1252' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'the Occult Crescent - South Horn' }
    '561' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 1-10)' }
    '562' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 11-20)' }
    '563' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 21-30)' }
    '564' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Floors 31-40)' }
    '570' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'the Palace of the Dead (Event Area)' }
    '1076' = [pscustomobject]@{ Category = 'Criterions'; DutyFolder = "Another Sil'dihn Subterrane (Savage)" }
    '1281' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 110)' }
    '1282' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 1120)' }
    '1283' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 2130)' }
    '1284' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 3140)' }
    '1285' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 4150)' }
    '1286' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 5160)' }
    '1287' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 6170)' }
    '1288' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 7180)' }
    '1289' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 8190)' }
    '1290' = [pscustomobject]@{ Category = 'Deep Dungeons'; DutyFolder = 'Pilgrims Traverse (Stones 91100)' }
    '552' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Final Exercise' }
    '1069' = [pscustomobject]@{ Category = 'Variant'; DutyFolder = "The Sil'dihn Subterrane" }
    '1075' = [pscustomobject]@{ Category = 'Criterions'; DutyFolder = "Another Sil'dihn Subterrane" }
    '1038' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Copperbell Mines' }
    '1245' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Halatali' }
    '1039' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Thousand Maws of Toto-Rak' }
    '1040' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Haukke Manor' }
    '1267' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Sunken Temple of Qarn' }
    '1041' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = "Brayflox's Longstop" }
    '1303' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = "Cutter's Cry" }
    '1339' = [pscustomobject]@{ Category = 'Beastmaster'; DutyFolder = 'First Board of the Unbroken' }
    '761' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Great Hunt' }
    '1330' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Dzemael Darkhold' }
    '1331' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Aurum Vale' }
    '147'  = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Northern Thanalan' }
    '180'  = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Outer La Noscea' }
    '1042' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Stone Vigil' }
    '746' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'The Jade Stoa' }
    '968'  = [pscustomobject]@{ Category = 'Ultimate'; DutyFolder = "Dragonsong's Reprise (Ultimate)" }
    '1176' = [pscustomobject]@{ Category = 'Variant'; DutyFolder = 'Aloalo Island' }
    '612'  = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Fringes' }
    '831'  = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Four-player Mahjong (Quick Match, Kuitan Enabled)' }
    '821' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Dohn Mheg' }
    '822' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Mt Gulg' }
    '823' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Qitana Ravel' }
    '836' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Malikah''s Well' }
    '837' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Holminster Switch' }
    '952' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Tower of Zot' }
    '969' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Tower of Babil' }
    '970' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Vanaspati' }
    '974' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Ktisis Hyperboreia' }
    '978' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Aitiascope' }
    '1036' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Sastasha' }
    '1037' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Tam-Tara Deepcroft' }
    '1064' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Sohm Al' }
    '1065' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Aery' }
    '1066' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Vault' }
    '1109' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Great Gubal Library' }
    '1142' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Sirensong Sea' }
    '1143' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Bardam''s Mettle' }
    '1144' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Doma Castle' }
    '1145' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Castrum Abania' }
    '1167' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Ihuykatumu' }
    '1193' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Worqor Zormor' }
    '1194' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Skydeep Cenote' }
    '1198' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Vanguard' }
    '1208' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Origenics' }
    '1366' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Dusk Vigil' }
    '1367' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Shisui of the Violet Tides' }
    '159' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Wanderer''s Palace' }
    '160' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Pharos Sirius' }
    '167' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Amdapor Keep' }
    '171' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Dzemael Darkhold' }
    '172' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Aurum Vale' }
    '188' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Wanderer''s Palace (Hard)' }
    '189' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Amdapor Keep (Hard)' }
    '349' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Copperbell Mines (Hard)' }
    '350' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Haukke Manor (Hard)' }
    '360' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Halatali (Hard)' }
    '361' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Hullbreaker Isle' }
    '362' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Brayflox''s Longstop (Hard)' }
    '363' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Lost City of Amdapor' }
    '365' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Stone Vigil (Hard)' }
    '367' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Sunken Temple of Qarn (Hard)' }
    '373' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Tam-Tara Deepcroft (Hard)' }
    '387' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Sastasha (Hard)' }
    '420' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Neverreap' }
    '430' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Fractal Continuum' }
    '510' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Pharos Sirius (Hard)' }
    '511' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Saint Mocianne''s Arboretum' }
    '519' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Lost City of Amdapor (Hard)' }
    '557' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Hullbreaker Isle (Hard)' }
    '578' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Great Gubal Library (Hard)' }
    '617' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Sohm Al (Hard)' }
    '662' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Kugane Castle' }
    '663' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Temple of the Fist' }
    '742' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Hells'' Lid' }
    '743' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Fractal Continuum (Hard)' }
    '768' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Swallow''s Compass' }
    '788' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Saint Mocianne''s Arboretum (Hard)' }
    '838' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Amaurot' }
    '840' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Twinning' }
    '841' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Akadaemia Anyder' }
    '884' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Grand Cosmos' }
    '898' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Anamnesis Anyder' }
    '916' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Heroes'' Gauntlet' }
    '933' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Matoya''s Relict' }
    '938' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Paglth''an' }
    '973' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Dead Ends' }
    '976' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Smileton' }
    '986' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Stigma Dreamscape' }
    '1043' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Castrum Meridianum' }
    '1044' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Praetorium' }
    '1050' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Alzadaal''s Legacy' }
    '1062' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Snowcloak' }
    '1063' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Keeper of the Lake' }
    '1070' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Fell Court of Troia' }
    '1097' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Lapis Manalis' }
    '1110' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Aetherochemical Research Facility' }
    '1111' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Antitower' }
    '1112' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Sohr Khai' }
    '1113' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Xelphatol' }
    '1114' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Baelsar''s Wall' }
    '1126' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Aetherfont' }
    '1146' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Ala Mhigo' }
    '1164' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Lunar Subterrane' }
    '1172' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Drowned City of Skalla' }
    '1173' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Burn' }
    '1174' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Ghimlyt Dark' }
    '1199' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Alexandria' }
    '1203' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Tender Valley' }
    '1204' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'The Strayborough Deadwalk' }
    '1242' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Yuweyawata Field Station' }
    '1266' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Underkeep' }
    '1292' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Meso Terminal' }
    '1314' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'Mistwake' }
    '1345' = [pscustomobject]@{ Category = 'Dungeons'; DutyFolder = 'the Clyteum' }
    '1045' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Bowl of Embers' }
    '1046' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Navel' }
    '1047' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'The Howling Eye' }
    '292' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Bowl of Embers (Hard)' }
    '293' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Navel (Hard)' }
    '294' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Howling Eye (Hard)' }
    '1067' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Thornmarch (Hard)' }
    '509' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'The Gilded Araya' }
    '281' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Whorleater (Hard)' }
    '368' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'A Relic Reborn the Chimera' }
    '369' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'A Relic Reborn the Hydra' }
    '366' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Battle on the Big Bridge' }
    '374' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Striking Tree (Hard)' }
    '377' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Akh Afah Amphitheatre (Hard)' }
    '142' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Dragon''s Neck' }
    '394' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Urth''s Fount' }
    '426' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Chrysalis' }
    '396' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Battle in the Big Keep' }
    '432' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Thok ast Thok (Hard)' }
    '436' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Limitless Blue (Hard)' }
    '437' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Singularity Reactor' }
    '517' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Containment Bay S1T7' }
    '559' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Final Steps of Faith' }
    '576' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Containment Bay P1T6' }
    '637' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Containment Bay Z1T9' }
    '679' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Royal Menagerie' }
    '674' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Pool of Tribute' }
    '719' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Emanation' }
    '778' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Castrum Fluminis' }
    '806' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Kugane Ohashi' }
    '810' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Hells'' Kier' }
    '824' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Wreath of Snakes' }
    '845' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Dancing Plague' }
    '846' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Crown of the Immaculate' }
    '847' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Dying Gasp' }
    '897' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Cinder Drift' }
    '922' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Seat of Sacrifice' }
    '934' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Castrum Marinum' }
    '950' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Cloud Deck' }
    '995' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Mothercrystal' }
    '997' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Final Day' }
    '992' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Dark Inside' }
    '1048' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Porta Decumana' }
    '1195' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Worqor Lar Dor' }
    '1071' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Storm''s Crown' }
    '1095' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Mount Ordeals' }
    '1136' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Gilded Araya' }
    '1140' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Voidcast Dais' }
    '1168' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Abyssal Fracture' }
    '1202' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Interphos' }
    '1200' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Everkeep' }
    '1270' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Recollection' }
    '1300' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Windward Wilds' }
    '1295' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Ageless Necropolis' }
    '1307' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'Hell on Rails' }
    '1361' = [pscustomobject]@{ Category = 'Trials'; DutyFolder = 'the Unmaking' }
    '936' = [pscustomobject]@{ Category = 'Field Duties'; DutyFolder = 'Delubrum Reginae' }
    '442' = [pscustomobject]@{ Category = 'Other Duties'; DutyFolder = 'Alexander - The Fist of the Father' }
    '628' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Kugane' }
    '130' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Ul''dah - Steps of Nald' }
    '131' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Ul''dah - Steps of Thal' }
    '179' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Roost' }
    '759' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'The Doman Enclave' }
    '915' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Gangos' }
    '478' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Idyllshire' }
    '635' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Rhalgr''s Reach' }
    '146' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Southern Thanalan' }
    '153' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'South Shroud' }
    '820' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Eulmore' }
    '959' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Mare Lamentorum' }
    '1291' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Phaenna' }
    '1310' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Oizys' }
    '386' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Private Chambers - The Goblet' }
    '814' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Kholusia' }
    '962' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Old Sharlayan' }
    '1191' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Heritage Found' }
    '1250' = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = 'Unnamed Housing Interior - Map 1250' }
}
foreach ($mapId in $manualRoutes.Keys) { $routeCache[$mapId] = $manualRoutes[$mapId] }

foreach ($route in $manualRoutes.Values) {
    if ($route.Category -notin @('Deep Dungeons', 'Dungeons', 'Trials', 'Extreme', 'Criterions', 'Alliance Raids', 'Treasure Maps', 'PvP', 'Variant', 'Savage', 'Guildhest')) { continue }
    # An event instance can share a trial's display name (for example territory 833).
    # Leave its existing mixed-name archive alone rather than classify it by name.
    if ($route.Category -eq 'Trials' -and @($manualRoutes.Values | Where-Object {
        $_.Category -in @('Other Duties', 'Non-Duties') -and $_.DutyFolder -eq $route.DutyFolder
    }).Count -gt 0) { continue }
    $legacyDutyFolder = if ($route.Category -eq 'PvP') { Split-Path -Leaf $route.DutyFolder } else { $route.DutyFolder }
    $legacyCategory = 'Other Duties'
    if ($route.Category -eq 'Variant' -and $route.DutyFolder -eq 'The Merchants Tale (Advanced)' -and
        (Test-Path -LiteralPath (Join-Path $logsRoot 'Criterions\The Merchants Tale (Advanced)') -PathType Container)) {
        $legacyCategory = 'Criterions'
    }
    $oldFolder = Join-Path (Join-Path $logsRoot $legacyCategory) $legacyDutyFolder
    $newFolder = Join-Path (Join-Path $logsRoot $route.Category) $route.DutyFolder
    if (-not (Test-Path -LiteralPath $oldFolder -PathType Container)) { continue }
    foreach ($existingFile in (Get-ChildItem -LiteralPath $oldFolder -File -Recurse)) {
        $relative = $existingFile.FullName.Substring($oldFolder.Length).TrimStart('\')
        $destination = Join-Path $newFolder $relative
        $resolvedSource = [IO.Path]::GetFullPath($existingFile.FullName)
        if (-not $resolvedSource.StartsWith($logsRoot + '\', [StringComparison]::OrdinalIgnoreCase)) { throw 'Source outside Logs root' }
        $resolvedDestination = [IO.Path]::GetFullPath($destination)
        if (-not $resolvedDestination.StartsWith($logsRoot + '\', [StringComparison]::OrdinalIgnoreCase)) { throw 'Destination outside Logs root' }
        if (Test-Path -LiteralPath $destination) {
            $parent = [IO.Path]::GetDirectoryName($destination)
            $base = [IO.Path]::GetFileNameWithoutExtension($destination)
            $ext = [IO.Path]::GetExtension($destination)
            $suffix = 1
            do { $destination = Join-Path $parent ("$base (reclassified $suffix)$ext"); $suffix++ } while (Test-Path -LiteralPath $destination)
        }
        if ($PSCmdlet.ShouldProcess($existingFile.FullName, ('Reclassify to ' + $destination))) {
            try {
                New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($destination)) -Force | Out-Null
                Move-Item -LiteralPath $existingFile.FullName -Destination $destination -ErrorAction Stop
                Write-LogOrganizerLog ('Reclassified {0} -> {1}' -f $existingFile.FullName, $destination)
            } catch { Write-LogOrganizerLog ('Deferred reclassification: ' + $_.Exception.Message) }
        }
    }
}

$script:mapNames = $null
function Get-DutyRoute {
    param([string]$MapId, [string]$CurrentFile)

    if ($routeCache.ContainsKey($MapId)) { return $routeCache[$MapId] }

    # For new territory IDs, use the duty metadata already embedded in the debug log.
    $candidates = @()
    if (Test-Path -LiteralPath $CurrentFile -PathType Leaf) {
        $candidates += Get-Item -LiteralPath $CurrentFile
    }
    $expectedNamePattern = '^\d{8}-\d{4}-' + [regex]::Escape($MapId) + '-\d+(?: \(\d+\))?$'
    $otherCandidates = Get-ChildItem -LiteralPath $logsRoot -File -Filter ('*-{0}-*.txt' -f $MapId) -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -ne $CurrentFile -and $_.BaseName -match $expectedNamePattern } |
        Sort-Object Length -Descending |
        Select-Object -First 2
    $candidates += $otherCandidates

    foreach ($candidate in $candidates) {
        $hit = Select-String -LiteralPath $candidate.FullName -SimpleMatch -Pattern ('mapID={0} | dutyName=' -f $MapId) -List -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if (-not $hit) { continue }

        $line = $hit.Line
        if ($line -notmatch 'mapID=(\d+) \| dutyName=([^|]+) \| dutyType=([^|]+)') { continue }
        $metadataMapId = $Matches[1]
        $dutyName = $Matches[2].Trim()
        $dutyType = $Matches[3].Trim()
        if ($metadataMapId -ne $MapId -or [string]::IsNullOrWhiteSpace($dutyName)) { continue }

        $category = $null
        switch ($dutyType.ToLowerInvariant()) {
            'ultimate' { $category = 'Ultimate' }
            'savage' { $category = 'Savage' }
            'extreme' { $category = 'Extreme' }
            'unreal' { $category = 'Unreal' }
            'non-duty' { $category = 'Non-Duties' }
            'dungeon' { $category = 'Dungeons' }
            'other' { $category = 'Other Duties' }
            'minstrel' { $category = 'Other Duties' }
        }
        if ($null -eq $category) { continue }

        $dutyFolder = [regex]::Replace($dutyName, '[<>:"/\\|?*]', ' ')
        $dutyFolder = [regex]::Replace($dutyFolder, '\s+', ' ').Trim().TrimEnd([char[]]@(' ', '.'))
        if ([string]::IsNullOrWhiteSpace($dutyFolder)) { continue }
        $route = [pscustomobject]@{ Category = $category; DutyFolder = $dutyFolder }
        $routeCache[$MapId] = $route
        return $route
    }

    # User (04-12-2026): logs without duty metadata are non-duties; name them from map-names.tsv
    # (exported from Minion GetMapName), or "Unnamed Territory - Map N" when the ID is not in it.
    if ($null -eq $script:mapNames) {
        $script:mapNames = @{}
        $namesFile = Join-Path $PSScriptRoot 'map-names.tsv'
        if (Test-Path -LiteralPath $namesFile) {
            foreach ($row in [IO.File]::ReadAllLines($namesFile, [Text.Encoding]::UTF8)) {
                $parts = $row.Split("`t", 2)
                if ($parts.Count -eq 2 -and $parts[0] -match '^\d+$') { $script:mapNames[$parts[0]] = $parts[1] }
            }
        }
    }
    $name = $script:mapNames[$MapId]
    $folder = if ([string]::IsNullOrWhiteSpace($name)) { 'Unnamed Territory - Map ' + $MapId } else { $name }
    $folder = [regex]::Replace($folder, '[<>:"/\\|?*]', ' ')
    $folder = [regex]::Replace($folder, '\s+', ' ').Trim().TrimEnd([char[]]@(' ', '.'))
    $route = [pscustomobject]@{ Category = 'Non-Duties'; DutyFolder = $folder }
    Write-LogOrganizerLog ('Auto-routed map ID {0} without duty metadata to Non-Duties\{1}' -f $MapId, $folder)
    $routeCache[$MapId] = $route
    return $route
}

$movedCount = 0
$previewCount = 0
$lockedCount = 0
$unparsedCount = 0
$unknownIds = @{}
$files = Get-ChildItem -LiteralPath $logsRoot -File -Filter '*.txt' -Force -ErrorAction Stop
# Include all raw debug logs; user requested the entire archive on 29-10-2026.
$rawRoot = Join-Path $logsRoot 'raw'
if (Test-Path -LiteralPath $rawRoot -PathType Container) {
    $files = @($files) + @(Get-ChildItem -LiteralPath $rawRoot -File -Filter '*.txt' | Where-Object {
        $_.BaseName -match '^\d{8}-\d{4}-\d+-\d+(?: \(\d+\))?$'
    })
}


foreach ($file in $files) {
    if ($file.BaseName -notmatch '^(\d{8}-\d{4})-(\d+)-(\d+)(?: \(\d+\))?$') {
        $unparsedCount++
        continue
    }
    $timestampToken = $Matches[1]
    $mapId = $Matches[2]

    $lockProbe = $null
    try {
        $lockProbe = [IO.File]::Open($file.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
        $lockProbe.Dispose()
        $lockProbe = $null
    }
    catch [IO.IOException] {
        $lockedCount++
        continue
    }
    finally { if ($null -ne $lockProbe) { $lockProbe.Dispose() } }

    # User-approved archive for logs recorded before a map was available.
    if ($mapId -eq '0') {
        $unknownFolder = Join-Path $logsRoot 'raw\Unknown Map'
        $unknownDestination = Join-Path $unknownFolder $file.Name
        $index = 1
        while (Test-Path -LiteralPath $unknownDestination) {
            $unknownDestination = Join-Path $unknownFolder ('{0} ({1}){2}' -f $file.BaseName, $index, $file.Extension)
            $index++
        }
        $resolvedSource = [IO.Path]::GetFullPath($file.FullName)
        $resolvedDestination = [IO.Path]::GetFullPath($unknownDestination)
        if (-not $resolvedSource.StartsWith($logsRoot + '\', [StringComparison]::OrdinalIgnoreCase) -or
            -not $resolvedDestination.StartsWith($logsRoot + '\', [StringComparison]::OrdinalIgnoreCase)) { throw 'Unknown-map move outside Logs root' }
        if ($PSCmdlet.ShouldProcess($file.FullName, ('Archive unknown map to ' + $unknownDestination))) {
            New-Item -ItemType Directory -Path $unknownFolder -Force | Out-Null
            Move-Item -LiteralPath $file.FullName -Destination $unknownDestination -ErrorAction Stop
            Write-LogOrganizerLog ('Archived unknown map {0} -> {1}' -f $file.Name, $unknownDestination)
            $movedCount++
        } elseif ($WhatIfPreference) { $previewCount++ }
        continue
    }

    $route = Get-DutyRoute -MapId $mapId -CurrentFile $file.FullName
    if ($null -eq $route) {
        if (-not $unknownIds.ContainsKey($mapId)) {
            $unknownIds[$mapId] = $true
            Write-LogOrganizerLog ('Skipped logs with unmapped duty ID {0}; left them in the Logs root.' -f $mapId)
        }
        continue
    }

    try {
        $recordedAt = [DateTime]::ParseExact($timestampToken, 'yyyyMMdd-HHmm', [Globalization.CultureInfo]::InvariantCulture)
    }
    catch {
        $unparsedCount++
        continue
    }
    $dateFolder = $recordedAt.ToString('dd-MM-yyyy', [Globalization.CultureInfo]::InvariantCulture)
    $categoryFolder = Join-Path $logsRoot $route.Category
    $dutyPath = if ($route.Category -eq 'Masked Carnivale') { $categoryFolder } else { Join-Path $categoryFolder $route.DutyFolder }
    $destinationFolder = Join-Path $dutyPath $dateFolder
    $friendlyDate = $recordedAt.ToString('dd-MM-yyyy', [Globalization.CultureInfo]::InvariantCulture)
    $friendlyTime = $recordedAt.ToString('HH.mm', [Globalization.CultureInfo]::InvariantCulture)
    $newName = '{0} - {1} - {2}{3}' -f $friendlyDate, (Split-Path -Leaf $route.DutyFolder), $friendlyTime, $file.Extension
    $destination = Join-Path $destinationFolder $newName

    if (Test-Path -LiteralPath $destination) {
        $baseName = [IO.Path]::GetFileNameWithoutExtension($newName)
        $extension = [IO.Path]::GetExtension($newName)
        $index = 1
        do {
            $destination = Join-Path $destinationFolder ('{0} ({1}){2}' -f $baseName, $index, $extension)
            $index++
        } while (Test-Path -LiteralPath $destination)
    }

    if ($PSCmdlet.ShouldProcess($file.FullName, ('Move to {0}' -f $destination))) {
        try {
            if (-not (Test-Path -LiteralPath $destinationFolder -PathType Container)) {
                New-Item -ItemType Directory -Path $destinationFolder -Force | Out-Null
            }
            Move-Item -LiteralPath $file.FullName -Destination $destination -ErrorAction Stop
            Write-LogOrganizerLog ('Moved {0} -> {1}' -f $file.Name, $destination)
            $movedCount++
        }
        catch {
            Write-LogOrganizerLog ('ERROR moving {0}: {1}' -f $file.Name, $_.Exception.Message)
        }
    }
    elseif ($WhatIfPreference) { $previewCount++ }
}

"Summary: moved=$movedCount; preview=$previewCount; locked=$lockedCount; unparsed=$unparsedCount; unmappedIds=$($unknownIds.Count)"

# Post-sort cleanup: only identical numbered siblings, never merely similar names.
$duplicateCount = 0
$duplicatePreviewCount = 0
$duplicateBytes = 0L
$duplicateGroups = Get-ChildItem -LiteralPath $logsRoot -File -Recurse -Filter '*.txt' |
    Where-Object { $_.Length -gt 0 } |
    Group-Object { $_.DirectoryName + '|' + [regex]::Replace($_.BaseName, '(?: \((?:\d+|reclassified \d+)\))+$', '') }
foreach ($group in $duplicateGroups) {
    if ($group.Count -lt 2) { continue }
    $keepers = @{}
    foreach ($file in ($group.Group | Sort-Object @{ Expression = { if ($_.BaseName -match ' \((?:\d+|reclassified \d+)\)$') { 1 } else { 0 } } }, Name)) {
        $stream = $null
        $keeperStream = $null
        $sha = $null
        try {
            $full = [IO.Path]::GetFullPath($file.FullName)
            if (-not $full.StartsWith($logsRoot.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { throw 'Duplicate candidate outside Logs root' }
            # Allow deletion while holding a handle that denies readers/writers.
            # Active logs cannot pass this exclusive probe.
            $stream = [IO.File]::Open($full, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Delete)
            $sha = [Security.Cryptography.SHA256]::Create()
            $digest = [BitConverter]::ToString($sha.ComputeHash($stream))
            $key = '{0}:{1}' -f $stream.Length, $digest
            if (-not $keepers.ContainsKey($key)) {
                $keepers[$key] = $full
                continue
            }
            $keeper = $keepers[$key]
            $keeperStream = [IO.File]::Open($keeper, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
            # Rehash the retained file while locked to prevent stale comparisons.
            if ($keeperStream.Length -ne $stream.Length -or [BitConverter]::ToString($sha.ComputeHash($keeperStream)) -ne $digest) { continue }
            if ($PSCmdlet.ShouldProcess($full, ('Remove identical duplicate; retain ' + $keeper))) {
                $length = $stream.Length
                [IO.File]::Delete($full)
                $duplicateCount++
                $duplicateBytes += $length
                Write-LogOrganizerLog ('Removed identical duplicate {0}; retained {1}; SHA256={2}' -f $full, $keeper, $digest)
            } elseif ($WhatIfPreference) { $duplicatePreviewCount++ }
        } catch {
            Write-LogOrganizerLog ('Deferred duplicate check {0}: {1}' -f $file.FullName, $_.Exception.Message)
        } finally {
            if ($null -ne $keeperStream) { $keeperStream.Dispose() }
            if ($null -ne $stream) { $stream.Dispose() }
            if ($null -ne $sha) { $sha.Dispose() }
        }
    }
}
Write-LogOrganizerLog ('Duplicate cleanup: removed={0}; preview={1}; bytes={2}' -f $duplicateCount, $duplicatePreviewCount, $duplicateBytes)
"Duplicate cleanup: removed=$duplicateCount; preview=$duplicatePreviewCount; bytes=$duplicateBytes"

# Post-sort retention applies only to Guildhest, Non-Duties, PvP and Unreal log files (PvP and Unreal added 04-12-2026, user request).
$retentionCutoff = [DateTime]::UtcNow.AddDays(-30)
foreach ($category in @('Guildhest', 'Non-Duties', 'PvP', 'Unreal', 'Trials')) {
    $categoryRoot = [IO.Path]::GetFullPath((Join-Path $logsRoot $category))
    if (-not (Test-Path -LiteralPath $categoryRoot -PathType Container)) { continue }
    $rootItem = Get-Item -LiteralPath $categoryRoot -Force
    if ($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }

    $pending = [System.Collections.Generic.Stack[string]]::new()
    $pending.Push($categoryRoot)
    $removed = 0
    $preview = 0
    $deferred = 0
    while ($pending.Count -gt 0) {
        $directory = $pending.Pop()
        foreach ($item in (Get-ChildItem -LiteralPath $directory -Force -ErrorAction SilentlyContinue)) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($item.PSIsContainer) {
                $pending.Push($item.FullName)
                continue
            }
            if ($item.Extension -notin @('.txt', '.lua') -or $item.LastWriteTimeUtc -ge $retentionCutoff) { continue }

            $full = [IO.Path]::GetFullPath($item.FullName)
            if (-not $full.StartsWith($categoryRoot + '\', [StringComparison]::OrdinalIgnoreCase)) { throw 'Retention candidate outside category root' }
            $stream = $null
            try {
                # Deny readers and writers while checking age and removing the file.
                $stream = [IO.File]::Open($full, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Delete)
                if ([IO.File]::GetLastWriteTimeUtc($full) -ge $retentionCutoff) { continue }
                if ($PSCmdlet.ShouldProcess($full, 'Remove log older than 30 days')) {
                    [IO.File]::Delete($full)
                    $removed++
                } elseif ($WhatIfPreference) { $preview++ }
            } catch {
                $deferred++
                Write-LogOrganizerLog ('Deferred retention for {0}: {1}' -f $full, $_.Exception.Message)
            } finally {
                if ($null -ne $stream) { $stream.Dispose() }
            }
        }
    }
    $summary = '30-day retention ({0}): removed={1}; preview={2}; deferred={3}' -f $category, $removed, $preview, $deferred
    Write-LogOrganizerLog $summary
    $summary
}
