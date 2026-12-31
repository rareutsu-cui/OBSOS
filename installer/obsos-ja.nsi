; OBSOS-ja のWindows用インストーラー(64ビット、管理者権限なし)
; makensis -DAPPDIR=<obsos.exeのあるフォルダー> -DVERSION=0.2.2-ja.0 -DICON=<ico> -DOUT=<出力先> installer/obsos-ja.nsi
Unicode true
Target amd64-unicode
SetCompressor /SOLID lzma
RequestExecutionLevel user
ManifestDPIAware true

!include MUI2.nsh
!include FileFunc.nsh
!define NAME "OBSOS-ja"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${NAME}"

Name "${NAME} ${VERSION}"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\${NAME}"
InstallDirRegKey HKCU "${UNKEY}" "InstallLocation"
!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_FINISHPAGE_RUN "$INSTDIR\obsos.exe"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Japanese"

Section "install"
  SetOutPath "$INSTDIR"
  ; 起動中は上書きできないので、先に確かめる
  ClearErrors
  IfFileExists "$INSTDIR\obsos.exe" 0 copy
  Delete "$INSTDIR\obsos.exe"
  IfErrors 0 copy
    MessageBox MB_OK|MB_ICONSTOP "OBSOS-ja が起動中です。閉じてから、もう一度実行してください。" /SD IDOK
    SetErrorLevel 3
    Quit
copy:
  File "${APPDIR}/*.*"
  IfErrors 0 +3
    SetErrorLevel 4
    Abort "ファイルをコピーできませんでした。"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  CreateShortCut "$SMPROGRAMS\${NAME}.lnk" "$INSTDIR\obsos.exe"
  WriteRegStr HKCU "${UNKEY}" "DisplayName" "${NAME}"
  WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNKEY}" "DisplayIcon" "$INSTDIR\obsos.exe"
  WriteRegStr HKCU "${UNKEY}" "Publisher" "rareutsu-cui"
  WriteRegStr HKCU "${UNKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${UNKEY}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD HKCU "${UNKEY}" "EstimatedSize" "$0"
SectionEnd

Section "Uninstall"
  ClearErrors
  Delete "$INSTDIR\obsos.exe"
  IfErrors 0 +4
    MessageBox MB_OK|MB_ICONSTOP "OBSOS-ja が起動中です。閉じてから、もう一度実行してください。" /SD IDOK
    SetErrorLevel 3
    Quit
  ; 自分が入れたファイルだけを消す。ブックマークや設定(.config\obsos)は残す
  Delete "$INSTDIR\*140*.dll"
  Delete "$INSTDIR\NOTICE.md"
  Delete "$INSTDIR\README-ja.txt"
  Delete "$INSTDIR\THIRD-PARTY-LICENSES.txt"
  Delete "$INSTDIR\LICENSE-MIT"
  Delete "$INSTDIR\LICENSE-APACHE"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${NAME}.lnk"
  DeleteRegKey HKCU "${UNKEY}"
SectionEnd
