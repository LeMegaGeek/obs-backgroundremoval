# SPDX-FileCopyrightText: 2026 Kaito Udagawa <umireon@kaito.tokyo>
#
# SPDX-License-Identifier: Apache-2.0

# file: scripts/BuildOnnxRuntime.psm1
# description: Helper module to build the ONNX Runtime.
# author: Kaito Udagawa <umireon@kaito.tokyo>
# version: 1.0.0
# date: 2026-05-30

function Update-OrtTreeWithPatches {
    [CmdletBinding()]
    param(
        [string]$RootDir,
        [string]$PluginBuildDir
    )
    process {
        $buildspec = Get-Content (Join-Path $RootDir 'buildspec.props') -ErrorAction Stop | ConvertFrom-StringData
        if ($buildspec.onnxruntime_git_tag -eq 'v1.23.2') {
            $patchesDir = Join-Path $RootDir 'scripts/ort_patches/v1.23.2'
            $patches = (Get-ChildItem -Path $patchesDir -Filter '*.patch' -File -ErrorAction Stop | Sort-Object).FullName
            git -C (Join-Path $PluginBuildDir 'onnxruntime') apply $patches
        }
    }
}
