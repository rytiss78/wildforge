@echo off

rem Push Wildforge to GitHub: status -> commit (optional) -> push.

rem Usage:

rem   push-to-github.cmd "message"   Stage tracked changes, commit, and push

rem   push-to-github.cmd              Push the current branch as-is

rem Untracked files are never staged automatically (scratch, build output).

setlocal

rem Find git: PATH first, then the standard install location.

set "GIT=git"

where git >nul 2>nul || set "GIT=C:\Program Files\Git\bin\git.exe"



echo.

for /f "delims=" %%B in ('%GIT% branch --show-current') do set "BRANCH=%%B"

echo Wildforge - branch: %BRANCH%

echo.

echo Working tree:

%GIT% status --short --branch

echo.



set "MSG=%~1"

if "%MSG%"=="" (

  set /p "MSG=Commit message ^(leave blank to push without committing^): "

)



if not "%MSG%"=="" (

  echo.

  echo Staging tracked changes and committing "%MSG%"...

  %GIT% add -u

  %GIT% commit -m "%MSG%" || (

    echo.

    echo Commit failed. Untracked files were left alone.

    endlocal

    pause

    exit /b 1

  )

)



echo.

echo Pushing %BRANCH% to origin...

%GIT% push origin %BRANCH%



if %ERRORLEVEL% equ 0 (

  echo.

  echo Pushed. GitHub runs the checks workflow on every push.

) else (

  echo.

  echo Push failed - check the error above.

)

endlocal

pause

