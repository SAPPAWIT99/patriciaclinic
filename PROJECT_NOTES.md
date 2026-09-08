# Patricia Clinic Project Notes

คู่มือนี้มีไว้ให้เปิดโปรเจกต์จากคอมอีกเครื่องแล้วทำงานต่อได้ง่าย โดยเฉพาะเวลาเปิด Codex ที่คอมทำงานแล้วไม่มีแชทเดิม

## ภาพรวมโปรเจกต์

โปรเจกต์นี้คือเว็บระบบหลังบ้านของ Patricia Clinic สำหรับจัดการงานคลินิก เช่น Dashboard, ลูกค้า CRM, คอร์ส, ใบเสร็จ, รายการค้างชำระ, รายรับ-รายจ่าย, วิเคราะห์การขาย, เวชระเบียน, นัดหมาย, คลังยา และรายงานประจำวัน

ระบบเป็นเว็บแบบ static app ใช้ไฟล์หลักไม่กี่ไฟล์ และ deploy ผ่าน GitHub ไป Vercel

## ไฟล์สำคัญ

- `index.html` โครง HTML หลักของเว็บ
- `app.js` logic หลักทั้งหมดของระบบ เช่น state, dashboard, CRM, คอร์ส, ใบเสร็จ, export, Supabase sync
- `styles.css` หน้าตาและ responsive layout
- `outputs/app.js` สำเนาของ `app.js` สำหรับ build/output ที่ใช้ทดสอบและ deploy ในบาง flow
- `outputs/styles.css` สำเนาของ `styles.css`
- `assets/` รูปและ asset เช่น logo/รูปคลินิก
- `supabase-schema.sql` schema สำหรับ Supabase
- `vercel.json` config deploy บน Vercel

สำคัญ: หลังแก้ `app.js` หรือ `styles.css` ให้ sync ไปที่ `outputs/app.js` และ `outputs/styles.css` ด้วยเสมอ

## Login

ข้อมูล login ที่ใช้ในระบบตอนนี้อยู่ใน `app.js`

- username: `patriciaclinic`
- password: `p5559`

## การเก็บข้อมูล

ระบบใช้ state หลักชื่อ `patriciaclinic-state-v1`

ข้อมูลจะถูกเก็บสองชั้น:

- `localStorage` ใน browser เพื่อให้ใช้งานเร็ว
- `Supabase` ผ่าน `supabaseConfig` ใน `app.js` เพื่อ sync ข้อมูลข้ามเครื่อง

ถ้าจะใช้งานจากคอมที่ทำงาน ข้อมูลจริงควรอยู่บน Supabase ไม่ใช่อยู่แค่ใน browser เครื่องเดียว

## วิธีเปิดจากคอมอีกเครื่อง

ครั้งแรกให้ clone จาก GitHub:

```bash
git clone https://github.com/SAPPAWIT99/patriciaclinic.git
cd patriciaclinic
```

ก่อนเริ่มแก้ทุกครั้ง:

```bash
git pull
```

หลังแก้เสร็จและตรวจแล้ว:

```bash
git status
git add app.js styles.css outputs/app.js outputs/styles.css
git commit -m "Short clear message"
git push
```

Vercel จะ deploy อัตโนมัติจาก GitHub หลัง push เข้า `main`

## วิธีทดสอบเร็ว

ตรวจ JavaScript syntax:

```bash
node --check app.js
node --check outputs/app.js
```

ถ้าแก้ CSS อย่างเดียว ไม่ต้อง run node check แต่ควร sync `styles.css` ไป `outputs/styles.css`

## จุดสำคัญที่เคยแก้

- ปรับเมนูและลำดับเมนูให้ตรงกับงานคลินิก
- เพิ่ม/ปรับหน้า Dashboard พร้อมข้อความวิ่ง
- เพิ่มปฏิทินเดือนปัจจุบันใน Dashboard และใส่โน้ตรายวันได้
- เพิ่มโหมดนักพัฒนาซ่อนสำหรับแก้ข้อความวิ่ง กด `Ctrl + Alt + D` บน Dashboard
- เพิ่มการค้นหาชื่อใกล้เคียงตอนเพิ่มลูกค้า เพื่อป้องกันชื่อซ้ำ
- เพิ่มการตรวจชื่อซ้ำจากหลายแหล่ง เช่น ลูกค้า ใบเสร็จ คอร์ส นัดหมาย เวชระเบียน รายรับ DF หมอ ค่าเข็ม ติดตาม และ Agent
- เพิ่มชื่อเล่นในข้อมูลลูกค้า
- ปรับ modal ให้แคบลงและเหมาะกับเนื้อหา
- เพิ่มฟีเจอร์ปรับปรุงคอร์สลูกค้า กรณีข้อมูลคอร์สจากเว็บเก่ามาไม่ครบ
- เพิ่มรายการของแถมและมูลค่าของแถมในคอร์ส
- ซื้อคอร์สสามารถแก้ราคาพิเศษ/โปรเร่งด่วนได้
- ประวัติการซื้อแสดงราคา
- ลบประวัติการซื้อแล้วลบออกจากรายงานประจำวันที่เกี่ยวข้องด้วย
- ใบเสร็จมีข้อความ `งดคืนเงินมัดจำทุกกรณี`
- รายการค้างชำระดูได้ อัปเดตยอดชำระได้ และมี filter รายสัปดาห์/รายเดือน
- เคลียร์ยอดค้างคือการลดยอดทิ้ง ไม่บันทึกรายรับ ไม่ออกใบเสร็จ และไม่เก็บประวัติการเคลียร์
- รายรับ-รายจ่ายทำแทน Excel หลายชีต
- Export รายรับ-รายจ่ายออกเป็น workbook หลายชีตในไฟล์เดียว
- หน้า `สรุปยอดขายประจำเดือน` ทำให้ยอดขายเข้า column พนักงาน และชื่อพนักงานแก้ได้จากหัวตาราง
- ตารางที่เป็นสูตรคำนวณมี highlight

## ข้อควรระวัง

- อย่าแก้เฉพาะ `outputs/app.js` หรือ `outputs/styles.css` โดยไม่แก้ไฟล์หลัก เพราะจะหลุดตอนแก้ครั้งต่อไป
- อย่าใส่ข้อมูลลูกค้าจริงลง GitHub ถ้าไม่จำเป็น โดยเฉพาะถ้า repo ไม่ใช่ private
- ก่อน push ต้อง `git pull` ก่อนเสมอถ้าแก้จากหลายคอม
- หลีกเลี่ยงการใช้ `git reset --hard` เพราะอาจลบงานที่ยังไม่ได้ commit
- ถ้ามีข้อมูลใน Supabase กับ localStorage ไม่ตรงกัน ให้ตรวจ timestamp/สถานะ sync ก่อนล้างข้อมูล
- ถ้า deploy แล้วเว็บยังไม่เปลี่ยน ให้รอ Vercel build สักครู่ หรือ hard refresh browser

## วิธีให้ Codex เครื่องอื่นทำงานต่อ

เปิดโปรเจกต์นี้ใน Codex แล้วส่งข้อความ:

```text
อ่าน PROJECT_NOTES.md ก่อน แล้วช่วยแก้โปรเจกต์ Patricia Clinic ต่อจากงานเดิม
```

ถ้าต้องอัปงาน:

```text
ตรวจ syntax แล้วอัป GitHub/Vercel
```

