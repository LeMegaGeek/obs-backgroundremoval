@REM SPDX-FileCopyrightText: 2026 Kaito Udagawa <umireon@kaito.tokyo>
@REM
@REM SPDX-License-Identifier: Apache-2.0

@echo off

if not exist "buildspec.props" (
    echo ERROR: buildspec.props not found. The working directory MUST be the root of the project.
    exit /b 1
)

setlocal enabledelayedexpansion

set "ROOT_DIR=%CD%"
set "PLUGIN_BUILD_DIR=%CD%"

REM Load buildspec.props

for /f "usebackq tokens=1,2 delims== eol=#" %%i in ("buildspec.props") do (
    set "%%i=%%j"
)

REM Ensure vcpkg and its toolchains

if not defined VCPKG_ROOT (
    set "VCPKG_ROOT=%PLUGIN_BUILD_DIR%\vcpkg"
)

if /i "%VCPKG_ROOT%" == "%PLUGIN_BUILD_DIR%\vcpkg" if not exist "%VCPKG_ROOT%" (
    git clone --filter blob:none --branch "%vcpkg_default_git_tag%" https://github.com/microsoft/vcpkg.git "%VCPKG_ROOT%" || (echo ERROR: vcpkg git clone failed. & endlocal & exit /b 1)
)

if /i "%VCPKG_ROOT%" == "%PLUGIN_BUILD_DIR%\vcpkg" (
    for /f "delims=" %%i in ('git -C "%PLUGIN_BUILD_DIR%\vcpkg" rev-parse HEAD') do (
        if not "%%i" == "%vcpkg_default_git_commit%" (
            echo ERROR: vcpkg commit hash mismatch. & endlocal & exit /b 1
        )
    )
)

if /i "%VCPKG_ROOT%" == "%PLUGIN_BUILD_DIR%\vcpkg" if not exist "%VCPKG_ROOT%\vcpkg.exe" (
    call "%VCPKG_ROOT%\bootstrap-vcpkg.bat" || (echo ERROR: vcpkg bootstrap failed. & endlocal & exit /b 1)
)

"%VCPKG_ROOT%\vcpkg.exe" fetch cmake  || (echo ERROR: vcpkg fetch cmake failed. & endlocal & exit /b 1)
"%VCPKG_ROOT%\vcpkg.exe" fetch ninja  || (echo ERROR: vcpkg fetch ninja failed. & endlocal & exit /b 1)
"%VCPKG_ROOT%\vcpkg.exe" fetch powershell-core  || (echo ERROR: vcpkg fetch powershell-core failed. & endlocal & exit /b 1)
"%VCPKG_ROOT%\vcpkg.exe" fetch vswhere  || (echo ERROR: vcpkg fetch vswhere failed. & endlocal & exit /b 1)

for /f "delims=" %%i in ('"%VCPKG_ROOT%\vcpkg.exe" fetch powershell-core') do set "PWSH_EXE=%%i"

REM Set up OBS tree and dependencies

if not exist "%PLUGIN_BUILD_DIR%\.deps\obs-deps" (
    "%PWSH_EXE%" -NoProfile -Command "Import-Module ./scripts/BuildOBS.psm1; Get-ObsPrebuilt -RootDir '%ROOT_DIR%' -PluginBuildDir '%PLUGIN_BUILD_DIR%'" || (echo ERROR: Get-ObsPrebuilt failed. & endlocal & exit /b 1)
)

if not exist "%PLUGIN_BUILD_DIR%\.deps\obs-deps-qt6" (
    "%PWSH_EXE%" -NoProfile -Command "Import-Module ./scripts/BuildOBS.psm1; Get-ObsQt6 -RootDir '%ROOT_DIR%' -PluginBuildDir '%PLUGIN_BUILD_DIR%'" || (echo ERROR: Get-ObsQt6 failed. & endlocal & exit /b 1)
)

if not exist "%PLUGIN_BUILD_DIR%\obs-studio" (
    git clone --filter blob:none --branch "%obs_studio_git_tag%" https://github.com/obsproject/obs-studio.git "%PLUGIN_BUILD_DIR%\obs-studio" || (echo ERROR: obs-studio git clone failed. & endlocal & exit /b 1)
)

git -C "%PLUGIN_BUILD_DIR%\obs-studio" fetch origin "%obs_studio_git_tag%" || (echo ERROR: obs-studio git fetch failed. & endlocal & exit /b 1)
git -C "%PLUGIN_BUILD_DIR%\obs-studio" checkout --force FETCH_HEAD || (echo ERROR: obs-studio git checkout failed. & endlocal & exit /b 1)
git -C "%PLUGIN_BUILD_DIR%\obs-studio" clean -fdx || (echo ERROR: obs-studio git clean failed. & endlocal & exit /b 1)
git -C "%PLUGIN_BUILD_DIR%\obs-studio" submodule update --init --recursive --filter=blob:none || (echo ERROR: obs-studio git submodule update failed. & endlocal & exit /b 1)

for /f "delims=" %%i in ('git -C "%PLUGIN_BUILD_DIR%\obs-studio" rev-parse HEAD') do (
    if not "%%i" == "%obs_studio_git_commit%" (
        echo ERROR: obs-studio commit hash mismatch. & endlocal & exit /b 1
    )
)

REM Set up ONNX Runtime tree

if not exist "%PLUGIN_BUILD_DIR%\onnxruntime" (
    git clone --filter blob:none --branch "%onnxruntime_git_tag%" https://github.com/microsoft/onnxruntime.git "%PLUGIN_BUILD_DIR%\onnxruntime" || (echo ERROR: onnxruntime git clone failed. & endlocal & exit /b 1)
)

git -C "%PLUGIN_BUILD_DIR%\onnxruntime" fetch origin "%onnxruntime_git_tag%"  || (echo ERROR: onnxruntime git fetch failed. & endlocal & exit /b 1)
git -C "%PLUGIN_BUILD_DIR%\onnxruntime" checkout --force FETCH_HEAD || (echo ERROR: onnxruntime git checkout failed. & endlocal & exit /b 1)
git -C "%PLUGIN_BUILD_DIR%\onnxruntime" clean -fdx  || (echo ERROR: onnxruntime git clean failed. & endlocal & exit /b 1)
git -C "%PLUGIN_BUILD_DIR%\onnxruntime" submodule update --init --recursive --filter=blob:none || (echo ERROR: onnxruntime git submodule update failed. & endlocal & exit /b 1)

for /f "delims=" %%i in ('git -C "%PLUGIN_BUILD_DIR%\onnxruntime" rev-parse HEAD') do (
    if not "%%i" == "%onnxruntime_git_commit%" (
        echo ERROR: onnxruntime commit hash mismatch. & endlocal & exit /b 1
    )
)

"%PWSH_EXE%" -NoProfile -Command "Import-Module ./scripts/BuildOnnxRuntime.psm1; Update-OrtTreeWithPatches -RootDir '%ROOT_DIR%' -PluginBuildDir '%PLUGIN_BUILD_DIR%'" || (echo ERROR: Update-OrtTreeWithPatches failed. & endlocal & exit /b 1)

REM Set up python

if not exist "%PLUGIN_BUILD_DIR%\.venv" (
    python -m venv "%PLUGIN_BUILD_DIR%/.venv" || (echo ERROR: python venv creation failed. & endlocal & exit /b 1)
)

"%PLUGIN_BUILD_DIR%/.venv/Scripts/pip.exe" install -r "%ROOT_DIR%\requirements-build.txt" || (echo ERROR: pip install failed. & endlocal & exit /b 1)

endlocal
