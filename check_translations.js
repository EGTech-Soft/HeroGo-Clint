const fs = require('fs');
const en = JSON.parse(fs.readFileSync('assets/language/en.json', 'utf8'));
const ar = JSON.parse(fs.readFileSync('assets/language/ar.json', 'utf8'));
const missingInAr = {};
for(let key in en) {
  if(ar[key] === undefined) {
    missingInAr[key] = en[key];
  }
}
const missingInEn = {};
for(let key in ar) {
  if(en[key] === undefined) {
    missingInEn[key] = ar[key];
  }
}
console.log("Missing in AR:", JSON.stringify(missingInAr, null, 2));
console.log("Missing in EN:", JSON.stringify(missingInEn, null, 2));
