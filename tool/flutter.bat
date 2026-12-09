@echo off
setlocal
set "ROOT=%~dp0.."
set "PUB_CACHE=%ROOT%\.toolchains\pub-cache"
set "ANDROID_SDK_ROOT=%ROOT%\.toolchains\android-sdk"
set "ANDROID_HOME=%ANDROID_SDK_ROOT%"

for /d %%D in ("%ROOT%\.toolchains\jdk17\*") do set "JAVA_HOME=%%D"
if defined JAVA_HOME set "PATH=%JAVA_HOME%\bin;%ANDROID_SDK_ROOT%\platform-tools;%PATH%"

set "HARMONY_TOOLS=%ROOT%\.toolchains\harmony\command-line-tools"
if exist "%HARMONY_TOOLS%" (
  set "TOOL_HOME=%HARMONY_TOOLS%"
  set "DEVECO_SDK_HOME=%HARMONY_TOOLS%\sdk"
  set "HOS_SDK_HOME=%DEVECO_SDK_HOME%"
  set "DEVECO_NODE_HOME=%HARMONY_TOOLS%\tool\node"
  set "NODE_HOME=%DEVECO_NODE_HOME%"
  set "PATH=%DEVECO_NODE_HOME%;%HARMONY_TOOLS%\bin;%PATH%"
)

set "FLUTTER=%ROOT%\.toolchains\flutter\bin\flutter.bat"
if /i "%~1"=="oh" (
  python "%ROOT%\tool\prepare_harmony_native.py"
  if errorlevel 1 exit /b 1
  set "FLUTTER=%ROOT%\.toolchains\flutter-oh\bin\flutter.bat"
  shift
)

call "%FLUTTER%" %*
exit /b %ERRORLEVEL%
