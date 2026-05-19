const fs = require('fs');

const arPath = 'assets/language/ar.json';
const enPath = 'assets/language/en.json';

const en = JSON.parse(fs.readFileSync(enPath, 'utf8'));
const ar = JSON.parse(fs.readFileSync(arPath, 'utf8'));

const translationsForAr = {
  "enter_email_address": "أدخل عنوان البريد الإلكتروني",
  "search_food_or_restaurant": "ابحث عن الطعام أو المطاعم المفضلة لديك",
  "please_select_vehicle_for_the_deliveryman": "يرجى تحديد مركبة المندوب",
  "referral_discount": "خصم الإحالة",
  "popular_categories": "الفئات الشائعة",
  "no_category_available": "لا توجد فئات متاحة",
  "restaurants_near_you": "مطاعم قريبة منك",
  "stores_near_you": "متاجر قريبة منك",
  "open_at": "يفتح في",
  "newly_joined": "انضم حديثاً",
  "popular": "شائع",
  "and_create_account_successfully": "وإنشاء الحساب بنجاح",
  "guest_email": "بريد الزائر",
  "please_enter_your_email": "الرجاء إدخال بريدك الإلكتروني"
};

const translationsForEn = {
  "enter_your_email_address": "Enter your email address",
  "search_food_or_store": "Search for food or store here ..."
};

let arUpdated = false;
for(let key in en) {
  if(ar[key] === undefined) {
    if (translationsForAr[key]) {
      ar[key] = translationsForAr[key];
      arUpdated = true;
    }
  }
}

let enUpdated = false;
for(let key in ar) {
  if(en[key] === undefined) {
    if (translationsForEn[key]) {
      en[key] = translationsForEn[key];
      enUpdated = true;
    }
  }
}

if (arUpdated) fs.writeFileSync(arPath, JSON.stringify(ar, null, 2));
if (enUpdated) fs.writeFileSync(enPath, JSON.stringify(en, null, 2));

console.log('Update finished.');
