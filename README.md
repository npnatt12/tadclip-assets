# CraftCut (ตัดต่อคลิป)

ตัดต่อคลิปพูดหน้ากล้องให้เป็นรีลแนวตั้งด้วย AI บนคอมของคุณเอง เลือกเทคที่ดีที่สุด ตัดช่วงเงียบ ซับไทย ตัวหนังสือเคลื่อนไหว
เสียงประกอบ เพลง ภาพประกอบ และแบรนด์ของคุณ

**ใช้ได้เมื่อมีรหัส CraftCut** ซื้อได้กับคลาส CraftCut × ClubGig (สอบถามทาง LINE ของ ClubGig) ได้รหัสทาง LINE หลังชำระเงิน

## ติดตั้ง (มีรหัสแล้ว)
**CraftCut รุ่นนี้ขายสำหรับ Mac · Windows พักไว้ก่อนจนกว่าจะมีตัวติดตั้งที่เซ็นดิจิทัล**

**Mac** (ชิป Apple M1 ขึ้นไป macOS 14 ขึ้นไป · ทดสอบแล้วบน macOS 26 ชิป Apple (29 พ.ย.) · macOS 14 และ 15 ยังไม่ได้ทดสอบ · Mac ชิป Intel ใช้ไม่ได้): เปิด Terminal แล้ววาง
```
curl -fsSL https://raw.githubusercontent.com/npnatt12/tadclip-assets/main/install.sh | bash
```
เมื่อขึ้นว่า "วางรหัส CraftCut" ให้วางรหัสที่ได้ทาง LINE แล้วกด Enter · ต้องมี AI แบบเสียเงินอย่างใดอย่างหนึ่ง (สมัครเอง): Claude Pro ขึ้นไป, ChatGPT Plus (Codex) หรือ Google AI Pro (Gemini)

## ในนี้มีอะไร
- `install.sh` (และ `install.ps1` สำหรับผู้ที่ซื้อ Windows ไปแล้ว): บรรทัดติดตั้ง ตรวจรหัสแล้วดาวน์โหลด CraftCut (ไฟล์ในหน้า Releases เข้ารหัสไว้ เปิดได้ด้วยรหัสเท่านั้น)
- `release.json`: ข้อมูลรุ่นล่าสุด (ไม่มีความลับ)
- Releases `music-v1`: เพลงประกอบ 23 เพลง โดย Kevin MacLeod ผ่าน FreePD เป็น CC0 (สาธารณสมบัติ) ดู CREDITS.txt

## สำหรับผู้ที่ซื้อ Windows ไปแล้ว · Existing Windows buyers
ซื้อ Windows ไปแล้ว ใช้ต่อได้ตามปกติ ตัวติดตั้งไม่เปลี่ยน ผู้ซื้อใหม่ยังไม่ขาย Windows ตอนนี้
**Windows 10/11 แบบ 64 บิต** (ทดลอง): เปิด PowerShell แล้ววาง
```
irm https://raw.githubusercontent.com/npnatt12/tadclip-assets/main/install.ps1 | iex
```
