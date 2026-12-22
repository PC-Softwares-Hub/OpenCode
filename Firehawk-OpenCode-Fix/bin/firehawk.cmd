@echo off
setlocal
set "SCRIPT=%~dp0firehawk-core.ps1"
set "MANIFEST=%~dp0..\firehawk.sha256"
set "SIG=%MANIFEST%.sig"
set "OPENCODE_FIREHAWK_MANIFEST=%MANIFEST%"
set "OPENCODE_FIREHAWK_SEAL=7f0737191a3f669e3377cefc2757d2f2e245cd1bffe8d54668283b31a0db3e60"
set "FH_PUBKEY_B64=PFJTQUtleVZhbHVlPjxNb2R1bHVzPnlBdlNoY1c3UjFyZFljYjFRN3V5RnNBWkVxcHViZzRyMmtGRVJTLytadDYzcTJlN3ZYT2ZhSHFTVnlwcGVGMDB2Y2lsQ2d1ZUMzYUZaM0hYME1xN3h1RjNaakNMMjVpcG5nbjM3U2M1WHRJRkIxM0s3cTNRNEJRdTdRbmQ4OE44WUJPbmZnaVlxdjFwRU1DRFJiV21iMmFpNGlPaHdPNkxsWDJGM1hUYmRnVzJGWSsrUm9TK3lUY1d3Z0hNeTZlV2tsaG1OUXgvelpJZlkxMUVhbTVvWVdsNDJrV2tta2o1aUszNXRBajY4eVd6WlJGM21jbUpFbndndzh3bzdmWU51RkRwbW1aMENjNk1FM1RJYWxVNmMzbHdLR3VIRG5oWEYyeDJSSGd0RDdwUk4zVTNIOUlUb0RFTVNhNU4xc01SZDY5aXJ2eldtZG1qZzQyeGxkdzA2UkptdFJ1YjlBMUh2d2N6SDVrV3NkdWxqNlNsZmxEMEVGL1NQRnhZbmdwdmJIUTl3NXBxejVLNFZaOWpQY2dZZFNpN2JWTW8rcVI4YWE5UTdBbnhpb0lrZ0RENzYrS0RBZ1BqaFRDbGFCZkIrd01WdGV4amU0VHh5aE8xSDRURHB0Q3VyeWg1YUV1R2t1TUYzZHJxTFJZc2ROSU5tYW51Wm1PelRRZjBlMXdZL2h0c2Q2NFZKYlJrRE1CQWg3aHJ5ZnRCa3JIa3pRaklickZmWmtVK1F4dXN1WkNEZDBmMDVBNnZJRDJyMXQxdVBWdTVleVRDV0FFZk1FcnFBdWxySXV1Tmo2VkN3RVhkUkVERWhIcGpKTHJWcTFEbDh4OUNaeHlFY3VGWUd6cytXVHIzTlNOM0VFYzFac2Y3L2pzTEg5QXpNMG1LcWdaaldMc0k2ZzlFS01VPTwvTW9kdWx1cz48RXhwb25lbnQ+QVFBQjwvRXhwb25lbnQ+PC9SU0FLZXlWYWx1ZT4="
if not exist "%SCRIPT%" goto broken
where pwsh >nul 2>nul
if not errorlevel 1 goto use_pwsh
rem -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
exit /b %ERRORLEVEL%

:use_pwsh
pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
exit /b %ERRORLEVEL%

:broken
echo.
echo   [x] Firehawk integrity check failed: files were changed, damaged, or not signed.
echo   Restore a clean copy. Refusing to run.
echo.
exit /b 1
