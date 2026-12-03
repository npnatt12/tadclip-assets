# CraftCut is Mac-only since 30 Nov 2026: there is no Windows version, and this file installs nothing.
# It stays because a release ships five files (tools/release/release.sh) and an older Windows copy of the app runs this
# line when its update button is pressed: it gets a clear reason instead of a broken install.
# The release builder checks this placeholder is here and fills it in: https://script.google.com/macros/s/AKfycbxXamYyB1J4OK5soi3HYRau9bkKvSpzZuVZzevri_w09xKLPhL6OgvE4uG8lznqbOi4/exec
& {
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Write-Host ''
Write-Host ([char]0x2717 + ' CraftCut รุ่นนี้ใช้ได้บน Mac เท่านั้น ยังไม่มีรุ่น Windows · CraftCut is Mac-only now: there is no Windows version.')
Write-Host 'เครื่องนี้ไม่ถูกเปลี่ยนแปลง CraftCut ที่ติดตั้งไว้แล้วยังใช้ได้ต่อ สอบถามทีมทาง LINE · Nothing on this PC was changed. A copy already installed keeps working.'
$global:LASTEXITCODE = 1
}
