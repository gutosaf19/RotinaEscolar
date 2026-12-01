@echo off
rem Gera o APK de release do Rotina Escolar Inteligente.
rem Execute com duplo clique, DENTRO da pasta C:\flutter_projetos\RotinaEscolar
cd /d "%~dp0"
echo.
echo === 1/3 Baixando dependencias (flutter pub get) ===
call flutter pub get || goto erro
echo.
echo === 2/3 Analisando o codigo (flutter analyze) ===
call flutter analyze
echo (Avisos "info" nao impedem a geracao do APK.)
echo.
echo === 3/3 Gerando o APK de release ===
call flutter build apk --release --no-tree-shake-icons --build-number=2 || goto erro
echo.
echo APK gerado em:
echo %~dp0build\app\outputs\flutter-apk\app-release.apk
explorer "%~dp0build\app\outputs\flutter-apk"
pause
exit /b 0
:erro
echo.
echo *** Ocorreu um erro. Copie a mensagem acima e envie para ajuda. ***
pause
exit /b 1
