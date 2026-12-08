:: Pin "icu_versions" in a fbintl.conf to the ICU version deployed in %FB_BIN_DIR%.
::
:: Usage: set_icu_versions.bat <path to fbintl.conf>
::
:: Only acts when the build uses a system ICU (WITH_SYSTEM_ICU) and an ICU library
:: was deployed into %FB_BIN_DIR% (see FBBUILD_SYSTEM_BIN_DIR in make_boot.bat).
::
:: Why: on Windows "icu_versions = default" resolves to the first ICU found by the
:: conversion lookup. Without the bundled (favorite) ICU this is the unversioned
:: icuuc.dll shipped with Windows in System32, whose versioned module (for example
:: icuuc72.dll) does not exist, so UNICODE collations cannot be loaded. Also, ICU
:: builds with a minor version other than 0 (for example 79.1 from vcpkg) are not
:: matched by the version search. Naming the exact deployed version avoids both.

@echo off
@setlocal

if "%~1"=="" goto :EOF
if not exist "%~1" goto :EOF

:: Is a system ICU used? Same source of truth as make_all.bat uses for boost.
findstr /C:"<FbIcuIncludeDir>" "%FB_TEMP_DIR%\FirebirdSystemLibs.props" >nul 2>&1
if errorlevel 1 goto :EOF

set ICU_DLL=
for %%f in ("%FB_BIN_DIR%\icuuc*.dll") do set ICU_DLL=%%~ff
if not defined ICU_DLL (
	echo    No ICU library deployed in %FB_BIN_DIR%, leaving icu_versions in %~nx1 unchanged.
	goto :EOF
)

set ICU_VER=
for /f "usebackq delims=" %%v in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$v = (Get-Item -LiteralPath '%ICU_DLL%').VersionInfo; '{0}.{1}' -f $v.FileMajorPart, $v.FileMinorPart"`) do set ICU_VER=%%v
if not defined ICU_VER (
	echo    Could not determine the version of %ICU_DLL%, leaving icu_versions in %~nx1 unchanged.
	goto :EOF
)

echo    Setting icu_versions = %ICU_VER% in %~1
powershell -NoProfile -ExecutionPolicy Bypass -Command "$f = '%~f1'; $t = [IO.File]::ReadAllText($f); [IO.File]::WriteAllText($f, ($t -replace 'icu_versions(\s*)=(\s*)default', 'icu_versions${1}=${2}%ICU_VER%'))"

@endlocal
@goto :EOF
