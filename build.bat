@echo off
setlocal
pushd "%~dp0"
set "DOTNET_CLI_HOME=%CD%\.godot\dotnet-home"
set "APPDATA=%CD%\.godot\dotnet-home"
set "NUGET_PACKAGES=%CD%\.godot\packages"
set "DOTNET_CLI_TELEMETRY_OPTOUT=1"
set "DOTNET_NOLOGO=1"
dotnet build ChimneyCity.csproj --configfile NuGet.Config --nologo --verbosity quiet -p:UseSharedCompilation=false
set "result=%errorlevel%"
popd
exit /b %result%
