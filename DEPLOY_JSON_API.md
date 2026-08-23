# คู่มือเปลี่ยนจาก gviz CSV → Apps Script JSON API

เป้าหมาย: ให้ dashboard ดึงข้อมูลผ่าน **Apps Script Web App (JSON)** แทนการอ่าน CSV ดิบ
เพื่อแก้ปัญหา KM cell ว่าง, name mapping, และเพิ่มความเร็ว

---

## ภาพรวม 4 เฟส

| เฟส | ใครทำ | เนื้อหา |
|-----|-------|---------|
| 0 | Claude | ปรับ `Code.gs` ให้ครบ (map ชื่อ + คืน field ตรงกับ app) |
| 1 | คุณ | Deploy Apps Script → ได้ URL endpoint |
| 2 | Claude | แก้ `index.html` ให้ยิง endpoint เดียว รับ JSON |
| 3 | ร่วมกัน | ทดสอบ + deploy ขึ้น GitHub Pages |

> เวลารวมโดยประมาณ: 15–20 นาที (เฟส 1 ที่คุณทำ ~5 นาที)

---

## เฟส 0 — เตรียม Code.gs (Claude ทำก่อน)

Claude จะปรับ `Code.gs` เพิ่ม:
- อ่าน tab `Runners` เพื่อ map ชื่อดิบ → ชื่อแสดง (ฝั่ง server)
- คืน field `daily`, `pct`, `passed`, `team` ให้ตรงกับที่ `index.html` ใช้
- รวมทุกอย่าง (All Summary + current month + name map) ใน response เดียว

**ผลลัพธ์:** ไฟล์ `Code.gs` พร้อม deploy — คุณแค่ copy ไปวาง

---

## เฟส 1 — Deploy Apps Script (คุณทำ)

### 1.1 เปิด Apps Script editor
1. เปิด Google Sheet "SSO Running Challenge"
2. เมนูบน → **Extensions** → **Apps Script**
3. จะเปิดแท็บใหม่ (editor)

### 1.2 วางโค้ด
1. ลบโค้ดเดิมในไฟล์ `Code.gs` ให้หมด (Ctrl+A → Delete)
2. Copy เนื้อหาจากไฟล์ `Code.gs` (เวอร์ชันที่ Claude ปรับให้) มาวาง
3. กดไอคอน 💾 **Save** (หรือ Ctrl+S)

### 1.3 ทดสอบก่อน deploy (แนะนำ)
1. เลือกฟังก์ชัน `doGet` จาก dropdown ด้านบน
2. กด **▶ Run**
3. ครั้งแรกจะขึ้น **"Authorization required"** → กด **Review permissions**
4. เลือกบัญชี Google ของคุณ
5. ถ้าเจอ **"Google hasn't verified this app"** → กด **Advanced** → **Go to (project name) (unsafe)**
   > ปลอดภัย เพราะเป็นโค้ดของคุณเอง เข้าถึงแค่ Sheet ตัวเอง
6. กด **Allow**
7. ดูที่ **Execution log** ด้านล่าง — ถ้าไม่มี error สีแดง = ผ่าน

### 1.4 Deploy เป็น Web App
1. มุมขวาบน → **Deploy** → **New deployment**
2. กดไอคอน ⚙️ ข้าง "Select type" → เลือก **Web app**
3. ตั้งค่า:
   - **Description:** `SSO Running API v1` (ตั้งอะไรก็ได้)
   - **Execute as:** **Me (your@email)** ← สำคัญ
   - **Who has access:** **Anyone** ← สำคัญ (ให้ dashboard เรียกได้)
4. กด **Deploy**
5. กด **Authorize access** ถ้าถูกถาม (ทำเหมือน 1.3)
6. จะได้ **Web app URL** หน้าตาแบบนี้:
   ```
   https://script.google.com/macros/s/AKfycb.....xyz/exec
   ```
7. **กด Copy แล้วส่ง URL นี้ให้ Claude** ← นี่คือสิ่งที่ต้องส่งกลับมา

### 1.5 ตรวจสอบ URL ทำงาน (ทางเลือก)
- เอา URL ที่ copy ไปเปิดใน browser
- ควรเห็น JSON ดิบ เช่น `{"updated":"2026-...","runners":[...],...}`
- ถ้าเห็น = ใช้ได้ ✅

---

## เฟส 2 — แก้ index.html (Claude ทำ)

เมื่อได้ URL จากคุณ Claude จะ:
1. ใส่ URL endpoint แทน `GVIZ` constant
2. เขียน `fetchData()` ใหม่ให้ยิง endpoint เดียว รับ JSON ตรงๆ
3. ลบโค้ด parse CSV (`parseCSV`, `parseAllSummary`, `parseMonthSheet`, `fetchSheet`) — ~150 บรรทัด
4. ลบ logic sentinel `0.001` และ name-guessing (ไม่ต้องใช้แล้ว)

---

## เฟส 3 — ทดสอบ + Deploy (ร่วมกัน)

1. Claude เปิด dashboard เวอร์ชันใหม่ ทดสอบว่า:
   - ข้อมูลตรงกับ Google Sheet ทุกตัว
   - KM รายวันครบ (ไม่มีวันหาย)
   - ชื่อแสดงถูกต้องทุกคน
   - Badge "ไม่วิ่ง 4 วัน" ยังทำงาน
2. Claude deploy `index.html` ขึ้น GitHub Pages
3. คุณ refresh เว็บจริงตรวจสอบอีกครั้ง

---

## แผนสำรอง (Rollback)

ถ้ามีปัญหา สามารถย้อนกลับได้ทันที:
- `index.html` เวอร์ชัน CSV เดิมยังอยู่ใน git history (commit ก่อนหน้า)
- Claude เก็บ backup `.bak` ไว้ทุกครั้งที่แก้
- tab `Runners` และ gviz CSV ยังใช้ได้ ไม่ได้ลบอะไร

---

## หมายเหตุสำคัญ

- **แก้ Code.gs ทีหลัง** ต้อง re-deploy: Deploy → **Manage deployments** → กด ✏️ แก้ → **Version: New version** → Deploy (URL เดิมไม่เปลี่ยน)
- **อย่าสร้าง New deployment ใหม่** ทุกครั้งที่แก้ เพราะจะได้ URL ใหม่ ต้องมาแก้ index.html อีก
- Endpoint URL ไม่ลับ (ใครมีก็เรียกดูได้) แต่ Sheet เปิด public อยู่แล้ว ระดับความปลอดภัยเท่าเดิม
