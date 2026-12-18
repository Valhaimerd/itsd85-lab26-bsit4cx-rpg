[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Smoke', 'Gameplay', 'Lan')]
    [string] $Suite,
    [string] $Godot = 'godot',
    [string] $Project = (Split-Path -Parent $PSScriptRoot),
    [switch] $SkipImport,
    [switch] $RenderedLan
)

$ErrorActionPreference = 'Stop'
$Godot = (Get-Command -Name $Godot -CommandType Application -ErrorAction Stop).Source
$Project = (Resolve-Path -LiteralPath $Project).Path
if (-not (Test-Path -LiteralPath (Join-Path $Project 'project.godot'))) {
    throw "Godot project.godot is missing from $Project"
}

$logRoot = Join-Path ([IO.Path]::GetTempPath()) ("dark-bebu-verify-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $logRoot | Out-Null
Write-Host "Verification logs: $logRoot"
$unexpected = 'SCRIPT ERROR:|Parse Error:|Assertion failed|^ERROR: (?![0-9]+ resources still in use at exit)'

function Start-Check([string] $Name, [string[]] $Arguments, [switch] $Rendered) {
    $basePath = Join-Path $logRoot $Name
    $displayArguments = if ($Rendered) { '--resolution', '960x540' } else { '--headless' }
    $process = Start-Process -FilePath $Godot -WorkingDirectory $Project -WindowStyle Hidden -PassThru -ArgumentList (
        @($displayArguments) + @('--path', ('"{0}"' -f $Project)) + $Arguments
    ) -RedirectStandardOutput "$basePath.out.log" -RedirectStandardError "$basePath.err.log"
    [pscustomobject]@{ Name = $Name; Process = $process; Log = $basePath }
}

function Confirm-Check($Check, [int] $Timeout, [string] $Marker) {
    if (-not $Check.Process.WaitForExit($Timeout * 1000)) {
        $Check.Process.Kill($true)
        throw "$($Check.Name) timed out. See $($Check.Log).*"
    }
    $lines = @(Get-Content -LiteralPath "$($Check.Log).out.log","$($Check.Log).err.log")
    $diagnostics = @($lines -match $unexpected)
    if ($Check.Process.ExitCode -ne 0 -or $diagnostics.Count -gt 0 -or -not ($lines -match $Marker)) {
        $diagnostics | Select-Object -First 8 | Write-Host
        throw "$($Check.Name) failed (exit $($Check.Process.ExitCode)). See $($Check.Log).*"
    }
    Write-Host "PASS $($Check.Name)"
}

function Invoke-Fixture([string] $Name, [string] $Marker, [int] $Timeout = 90) {
    Confirm-Check (Start-Check $Name @('--max-fps', '60', '--script', "res://tests/$Name.gd")) $Timeout $Marker
}

function Test-ContentCopy {
    $fixtureRoot = Join-Path $logRoot 'asset-copy'
    $selected = Join-Path $fixtureRoot 'selected/Kick.png'
    $retired = Join-Path $fixtureRoot 'retired/Kick.png'
    $resource = 'res://assets/ui/phase2/Archer/Kick.png'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $selected))
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $retired))
    Copy-Item -LiteralPath (Join-Path $Project $resource.Substring(6)) -Destination $selected
    [IO.File]::WriteAllText($retired, 'Retired revision fixture')
    $expected = (Get-FileHash -LiteralPath $selected).Hash
    $manifest = Join-Path $fixtureRoot 'manifest.json'
    @{ icons = @{ Kick = @{ path = $resource; workspace_source = $selected; sha256 = $expected } } } |
        ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifest
    $result = & "$PSScriptRoot/copy-content-asset.ps1" -Manifest $manifest -ResourcePath $resource -Project $fixtureRoot -Apply
    if ((Get-FileHash -LiteralPath $result.Destination).Hash -ne $expected) {
        throw 'The content copy did not use the registered revision.'
    }
    Write-Host 'PASS exact asset copy'
}

switch ($Suite) {
    'Smoke' {
        if (-not $SkipImport) {
            Confirm-Check (Start-Check 'import' @('--import')) 300 '^Godot Engine'
        }
        Confirm-Check (Start-Check 'main' @('--quit-after', '60')) 30 '^Godot Engine'
        Invoke-Fixture 'stage1_class_initialization_test' '^STAGE1_CLASS_INITIALIZATION_OK$'
        Invoke-Fixture 'content_catalog_validation' '^CONTENT_CATALOG_OK$'
        Invoke-Fixture 'character_selection_responsive_test' '^CHARACTER_SELECTION_RESPONSIVE_OK$'
        Invoke-Fixture 'character_selection_popup_test' '^CHARACTER_SELECTION_POPUP_OK$'
        Invoke-Fixture 'skill_cancel_hover' '^SKILL_CANCEL_HOVER failures: 0$'
        Invoke-Fixture 'biome_descriptor_routing' '^BIOME_DESCRIPTOR_ROUTING_OK$'
        Test-ContentCopy
    }
    'Gameplay' {
        Invoke-Fixture 'stage1_class_combat_test' '^STAGE1_CLASS_COMBAT_OK$'
        Invoke-Fixture 'stage1_character_balance' '^STAGE1_CHARACTER_BALANCE_OK$'
        Invoke-Fixture 'fire_mage_scene_parity' '^FIRE_MAGE_SCENE_PARITY_OK$'
        Invoke-Fixture 'rogue_phase2_targeting' '^ROGUE_PHASE2_TARGETING failures: 0$'
        Invoke-Fixture 'dodge_windows' '^DODGE_WINDOWS_OK$'
        Invoke-Fixture 'dodge_contacts' '^DODGE_CONTACTS_OK$'
        Invoke-Fixture 'dodge_projectiles' '^DODGE_PROJECTILES_OK$'
        Invoke-Fixture 'class_qa_terrain_parity' '^CLASS_QA_TERRAIN_PARITY_OK$'
        Invoke-Fixture 'stage1_monster_skill_contacts' '^STAGE1_MONSTER_SKILL_CONTACTS shots=\d+ failures=0$'
        Invoke-Fixture 'frost_frozen_visual_lifecycle' '^FROST_FROZEN_LIFECYCLE failures: 0$'
        Invoke-Fixture 'frost_staff_formation_attachment' '^FROST_STAFF_FORMATION failures: 0$'
        Invoke-Fixture 'frost_blizzard_loop_alignment' '^FROST_BLIZZARD_LOOP_ALIGNMENT failures: 0$'
        Invoke-Fixture 'frost_blizzard_landing' '^FROST_BLIZZARD_LANDING failures: 0$'
        Invoke-Fixture 'stage1_leshen_skill_hurtboxes' '^STAGE1_LESHEN_SKILL_HURTBOXES failures: 0$'
        Invoke-Fixture 'stage1_difficulty_profiles' '^STAGE1_DIFFICULTY_PROFILES_AND_UNLOCKS_OK$'
        Invoke-Fixture 'forest_monster_perception' '^FOREST_MONSTER_PERCEPTION_OK$'
        Invoke-Fixture 'projectile_perception_stage' '^PROJECTILE_PERCEPTION_OK$'
        Invoke-Fixture 'stage1_slope_combat_test' '^STAGE1_SLOPE_COMBAT_OK$'
        Invoke-Fixture 'stage1_slope_roam_test' '^STAGE1_SLOPE_ROAM_OK$'
        Invoke-Fixture 'stage1_wave_audio_test' '^STAGE1_WAVE_AUDIO_HEAL_OK$'
        Invoke-Fixture 'stage1_wave_enemy_bar' '^STAGE1_WAVE_ENEMY_BAR_OK$'
        Invoke-Fixture 'monster_arena_map_switch' '^ARENA_MAP_SWITCH_ALL_MONSTERS_OK$'
        Invoke-Fixture 'leshen_control_arena' '^LESHEN_ARENA_TIER_0_OK; measured jump apex '
        Invoke-Fixture 'set1_monster_stage_parity' '^SET1_MONSTER_STAGE_PARITY_OK$'
        Invoke-Fixture 'firewall_enemy_collision' '^FIREWALL_REMOVAL_OK$'
        Invoke-Fixture 'stage1_solo_entry_cadence' '^STAGE1_SOLO_ENTRY_CADENCE_RETRY_OK$'
    }
    'Lan' {
        Invoke-Fixture 'lan_session_test' '^LAN_SESSION_OK$'
        Invoke-Fixture 'lan_selection_flow_test' '^LAN_SELECTION_FLOW_OK$'
        Invoke-Fixture 'lan_match_authority_test' '^LAN_MATCH_AUTHORITY failures: 0$'
        Invoke-Fixture 'dodge_party' '^DODGE_PARTY_OK$'
        Invoke-Fixture 'lan_party_rules_test' '^PASS: Party input, chat input isolation, healing, revive, safe departure, and Scenario values\.$'
        Invoke-Fixture 'lan_actor_pose_buffer_test' '^LAN_ACTOR_POSE_BUFFER_OK$'
        Invoke-Fixture 'lan_match_presentation_test' '^LAN_MATCH_PRESENTATION_OK$'
        $reservation = [Net.Sockets.UdpClient]::new(0)
        try {
            $port = $reservation.Client.LocalEndPoint.Port
        } finally {
            $reservation.Dispose()
        }
        $fixture = @('--max-fps', '60', '--script', 'res://tests/lan_loading_readiness_test.gd', '--', "port=$port")
        $hostCheck = Start-Check 'lan-host' ($fixture + 'host') -Rendered:$RenderedLan
        $guestCheck = $null
        try {
            $deadline = [DateTime]::UtcNow.AddSeconds(10)
            do {
                $ready = Select-String -LiteralPath "$($hostCheck.Log).out.log" -SimpleMatch "LAN_HOST_LISTENING $port" -Quiet
                if ($ready -or $hostCheck.Process.HasExited) { break }
                Start-Sleep -Milliseconds 200
            } while ([DateTime]::UtcNow -lt $deadline)
            if (-not $ready) { throw "LAN host did not bind its test port. See $($hostCheck.Log).*" }
            $guestCheck = Start-Check 'lan-guest' ($fixture + 'guest') -Rendered:$RenderedLan
            Confirm-Check $hostCheck 190 '^LAN_LOADING_READINESS_OK host$'
            Confirm-Check $guestCheck 30 '^LAN_LOADING_READINESS_OK guest$'
        } finally {
            foreach ($check in @($hostCheck, $guestCheck)) {
                if ($null -ne $check -and -not $check.Process.HasExited) { $check.Process.Kill($true) }
            }
        }
    }
}
