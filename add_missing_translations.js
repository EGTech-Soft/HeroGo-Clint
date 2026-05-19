const fs = require('fs');

const arPath = 'assets/language/ar.json';
const enPath = 'assets/language/en.json';

const en = JSON.parse(fs.readFileSync(enPath, 'utf8'));
const ar = JSON.parse(fs.readFileSync(arPath, 'utf8'));

const translationsForAr = {
  "ok": "موافق",
  "please_submit_a_valid_phone_number": "الرجاء إدخال رقم هاتف صحيح",
  "xxx-xxx-xxxxx": "xxx-xxx-xxxxx",
  "unit": "وحدة",
  "no_package_found": "لم يتم العثور على باقة",
  "order": "طلب",
  "minimun": "الحد الأدنى",
  "go": "إذهب",
  "Destination": "الوجهة",
  "no_delivery_man_data_found": "لا توجد بيانات للمندوب",
  "please_upload_lower_size_file": "الرجاء رفع ملف بحجم أقل",
  "please_enter_new_password": "الرجاء إدخال كلمة مرور جديدة",
  "please_enter_confirm_password": "الرجاء تأكيد كلمة المرور"
};

const translationsForEn = {
  "ok": "OK",
  "please_submit_a_valid_phone_number": "Please submit a valid phone number",
  "xxx-xxx-xxxxx": "xxx-xxx-xxxxx",
  "unit": "Unit",
  "no_package_found": "No package found",
  "order": "Order",
  "minimun": "Minimum",
  "go": "Go",
  "Destination": "Destination",
  "no_delivery_man_data_found": "No delivery man data found",
  "please_upload_lower_size_file": "Please upload a smaller file",
  "please_enter_new_password": "Please enter new password",
  "please_enter_confirm_password": "Please confirm password"
};

for (const key in translationsForAr) {
  ar[key] = translationsForAr[key];
}
for (const key in translationsForEn) {
  en[key] = translationsForEn[key];
}

fs.writeFileSync(arPath, JSON.stringify(ar, null, 2));
fs.writeFileSync(enPath, JSON.stringify(en, null, 2));

console.log('Update finished.');
