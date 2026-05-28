# SPDX-FileCopyrightText: 2026 Kaito Udagawa <umireon@kaito.tokyo>
#
# SPDX-License-Identifier: Apache-2.0

# file: scripts/BuildOBS.psm1
# description: Helper module to build the OBS library.
# author: Kaito Udagawa <umireon@kaito.tokyo>
# version: 1.0.0
# date: 2026-05-28

#$ErrorActionPreference = 'Stop'; Set-StrictMode -Version Latest; $PSNativeCommandUseErrorActionPreference = $true

function Get-ObsPrebuilt {
    [CmdletBinding()]
    param(
        [string]$RootDir,
        [string]$PluginBuildDir
    )
    process {
        $buildspec = Get-Content (Join-Path $RootDir "buildspec.props") -ErrorAction Stop | ConvertFrom-StringData
        $depsDir = New-Item -ItemType Directory -Path (Join-Path $PluginBuildDir ".deps") -Force -ErrorAction Stop
        if ($IsWindows) {
            $outfile = Join-Path $depsDir (Split-Path $buildspec.prebuilt_windows_x64_url -Leaf)
            Invoke-WebRequest -Uri $buildspec.prebuilt_windows_x64_url -OutFile $outfile -ProgressAction SilentlyContinue -ErrorAction Stop
            Expand-Archive -Path $outfile -DestinationPath (Join-Path $depsDir "obs-deps") -Force -ErrorAction Stop
        }
        elseif ($IsMacOS) {
            $outfile = Join-Path $depsDir (Split-Path $buildspec.prebuilt_macos_url -Leaf)
            Invoke-WebRequest -Uri $buildspec.prebuilt_macos_url -OutFile $outfile -ProgressAction SilentlyContinue  -ErrorAction Stop
            $ourDir = New-Item -ItemType Directory -Path (Join-Path $depsDir "obs-deps") -Force -ErrorAction Stop
            tar -C "$ourDir" -xf "$outfile"
        }
        else {
            throw "Unsupported platform"
        }
    }
}

function Get-ObsQt6 {
    [CmdletBinding()]
    param(
        [string]$RootDir,
        [string]$PluginBuildDir
    )
    process {
        $buildspec = Get-Content (Join-Path $RootDir "buildspec.props") -ErrorAction Stop | ConvertFrom-StringData
        $depsDir = New-Item -ItemType Directory -Path (Join-Path $PluginBuildDir ".deps") -Force -ErrorAction Stop
        if ($IsWindows) {
            $outfile = Join-Path $depsDir (Split-Path $buildspec.qt6_windows_x64_url -Leaf)
            Invoke-WebRequest -Uri $buildspec.qt6_windows_x64_url -OutFile $outfile -ProgressAction SilentlyContinue -ErrorAction Stop
            $fileHash = Get-FileHash -Path $outfile -Algorithm SHA256 -ErrorAction Stop
            if ($fileHash.Hash.ToLower() -ne $buildspec.qt6_windows_x64_sha256.ToLower()) {
                throw "Checksum verification failed for $outfile"
            }
            Expand-Archive -Path $outfile -DestinationPath (Join-Path $depsDir "obs-deps-qt6") -Force -ErrorAction Stop
        }
        elseif ($IsMacOS) {
            $outfile = Join-Path $depsDir (Split-Path $buildspec.qt6_macos_url -Leaf)
            Invoke-WebRequest -Uri $buildspec.qt6_macos_url -OutFile $outfile -ProgressAction SilentlyContinue -ErrorAction Stop
            $fileHash = Get-FileHash -Path $outfile -Algorithm SHA256 -ErrorAction Stop
            if ($fileHash.Hash.ToLower() -ne $buildspec.qt6_macos_sha256.ToLower()) {
                throw "Checksum verification failed for $outfile"
            }
            $outfile = Join-Path $depsDir (Split-Path $buildspec.qt6_macos_url -Leaf)
            Invoke-WebRequest -Uri $buildspec.qt6_macos_url -OutFile $outfile -ProgressAction SilentlyContinue  -ErrorAction Stop
            tar -C "$((Join-Path $depsDir "obs-deps-qt6").FullName)" -xf "$outfile"
        }
        else {
            throw "Unsupported platform"
        }
    }
}
