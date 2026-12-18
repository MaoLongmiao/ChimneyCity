@echo off
cd /d "%~dp0"
git branch --show-current | findstr /x main >nul || goto fail
git status --short
choice /m "Commit and push all listed changes to origin/main"
if errorlevel 2 exit /b
git add -A || goto fail
git diff --cached --quiet
if errorlevel 1 (
  git commit -m "Update ChimneyCity" || goto fail
)
git push -u origin main || goto fail
echo Upload complete.
pause
exit /b 0
:fail
echo Upload failed. Check the message above.
pause
exit /b 1
