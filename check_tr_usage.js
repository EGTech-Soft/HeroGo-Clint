const fs = require('fs');
const path = require('path');

const arPath = 'assets/language/ar.json';
const enPath = 'assets/language/en.json';

const en = JSON.parse(fs.readFileSync(enPath, 'utf8'));
const ar = JSON.parse(fs.readFileSync(arPath, 'utf8'));

function walkSync(dir, filelist = []) {
  fs.readdirSync(dir).forEach(file => {
    const dirFile = path.join(dir, file);
    try {
      filelist = fs.statSync(dirFile).isDirectory()
        ? walkSync(dirFile, filelist)
        : filelist.concat(dirFile);
    } catch(err) {
      if(err.code === 'ENOENT' || err.code === 'EACCES') return;
    }
  });
  return filelist;
}

const dartFiles = walkSync('lib').filter(f => f.endsWith('.dart'));

const regexTr = /'([^'\\]*(?:\\.[^'\\]*)*)'\.tr/g;
const regexTrMap = {};

dartFiles.forEach(file => {
  const content = fs.readFileSync(file, 'utf8');
  let match;
  while ((match = regexTr.exec(content)) !== null) {
    const key = match[1];
    regexTrMap[key] = true;
  }
});

let missing = [];
for (let key in regexTrMap) {
  if (en[key] === undefined) {
    missing.push(key);
  }
}

console.log("Missing keys from code in en.json:");
console.log(JSON.stringify(missing, null, 2));
