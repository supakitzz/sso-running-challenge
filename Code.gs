// ═══════════════════════════════════════════════════════════════
//  SSO Running Challenge — Google Apps Script JSON API  (v2)
//  Paste in: Extensions → Apps Script → Code.gs
//  Deploy → New deployment → Web app → Execute as: Me, Access: Anyone
//
//  Returns clean JSON matching the shape index.html expects — so the
//  dashboard can drop ALL its CSV parsing / name-guessing / sentinel code.
//
//  KEY WIN: getDisplayValues() reads cells exactly as shown on screen —
//  properly formatted (%, time) AND without the gviz-CSV "empty KM cell"
//  export bug, so no 0.001 sentinel is needed.
// ═══════════════════════════════════════════════════════════════

const SPREADSHEET_ID = '1q6-j_DQGN1zdtv8WA0OZYvJfkTN3_eUFc8fiTm9mae4';

const MONTH_TAB_NAMES = {
  0:'Jan', 1:'Feb', 2:'Mar', 3:'Apr', 4:'May', 5:'Jun',
  6:'July', 7:'Aug', 8:'Sep', 9:'Oct', 10:'Nov', 11:'Dec'
};
const MONTH_NAMES = ['Jan','Feb','Mar','Apr','May','Jun','July','Aug','Sep','Oct','Nov','Dec'];

// ── ENTRY POINT ──────────────────────────────────────────────
function doGet(e) {
  try {
    const ss  = SpreadsheetApp.openById(SPREADSHEET_ID);
    const now = new Date();
    const nameMap = readRunnersMap(ss);
    const payload = {
      updated:      now.toISOString(),
      runners:      readAllSummary(ss, nameMap),
      currentMonth: readCurrentMonth(ss, now, nameMap),
      allTabs:      ss.getSheets().map(s => s.getName())
    };
    return respond(payload);
  } catch (err) {
    return respond({ error: err.toString(), stack: err.stack });
  }
}

function respond(data) {
  return ContentService
    .createTextOutput(JSON.stringify(data))
    .setMimeType(ContentService.MimeType.JSON);
}

// ── VALUE HELPERS (getValues gives numbers/Dates, not strings) ──
function str(v){ return (v === null || v === undefined) ? '' : String(v).trim(); }
function num(v){
  if (typeof v === 'number') return v;
  const n = parseFloat(str(v).replace(/,/g,'').replace('%',''));
  return isNaN(n) ? 0 : n;
}
function cleanName(raw){
  return str(raw).replace(/\s*Strava\s*/gi,'').replace(/@\S+/g,'').trim();
}

// ── RUNNERS NAME MAP (tab "Runners": A=raw, B=display) ──────────
function readRunnersMap(ss){
  const map = {};
  const sheet = ss.getSheetByName('Runners');
  if (!sheet) return map;
  const raw = sheet.getDataRange().getDisplayValues();
  for (const row of raw){
    const rawName = str(row[0]), disp = str(row[1]);
    if (!rawName || !disp || /^raw|^name|^runner/i.test(rawName)) continue;
    map[rawName.toLowerCase()]            = disp;   // full raw
    map[cleanName(rawName).toLowerCase()] = disp;   // cleaned
    map[rawName.split(/[@\s]/)[0].toLowerCase()] = disp; // email prefix
  }
  return map;
}

function resolveName(rawRunner, nameMap){
  const rl = str(rawRunner).toLowerCase();
  if (nameMap[rl]) return nameMap[rl];
  const rp = rl.split(/[@\s]/)[0];
  if (nameMap[rp]) return nameMap[rp];
  for (const k in nameMap){ if (k && (k === rp || rl.indexOf(k) === 0)) return nameMap[k]; }
  return cleanName(rawRunner);
}

// ── ALL SUMMARY ───────────────────────────────────────────────
//  Column→month map uses the same fixed positions the dashboard proved
//  reliable (2024-2025) + dynamic detection for 2026+.
//  Months that All Summary does not have yet come from the monthly tabs
//  (Oct2026, Nov2026, ...), so a new month appears without editing All Summary.
function readAllSummary(ss, nameMap){
  const sheet = ss.getSheetByName('All Summary');
  if (!sheet) return [];
  const rows = sheet.getDataRange().getDisplayValues();

  // header row containing "Name"
  let hIdx = 0;
  for (let i=0;i<Math.min(6,rows.length);i++){
    if (rows[i].some(c => str(c) === 'Name')) { hIdx = i; break; }
  }
  const hdr = rows[hIdx];
  const nameCol = hdr.findIndex(c => str(c) === 'Name');
  if (nameCol < 0) return [];

  // Fixed column map (2024 + 2025)
  const colMap = {};
  ['S01','S02','S03','Sep24','Oct24','Nov24','Dec24'].forEach((m,i)=>colMap[i+2]=m);
  ['Jan25','Feb25','Mar25','Apr25','May25','Jun25','Jul25','Aug25','Sep25','Oct25','Nov25','Dec25']
    .forEach((m,i)=>colMap[i+10]=m);

  const dataRows = rows.slice(hIdx+1).filter(r => str(r[nameCol]) && str(r[nameCol]) !== 'Name');

  // Total column = last col where some runner has value > 500
  let totalCol = -1;
  for (let c=(rows[0]||[]).length-1;c>nameCol;c--){
    if (dataRows.some(r => num(r[c]) > 500)) { totalCol = c; break; }
  }

  // Dynamic 2026+ months starting col 23
  let mo=0, yr=26;
  for (let c=23;c<(totalCol>0?totalCol:(rows[0]||[]).length);c++){
    const hasData = dataRows.some(r => num(r[c]) > 0);
    if (hasData){ colMap[c] = MONTH_NAMES[mo]+yr; mo++; if(mo>=12){mo=0;yr++;} }
  }

  const extra = readMonthTabs(ss, colMap, nameMap);   // {monthKey: {name: {name, km}}}
  const known = {};

  const runners = [];
  for (let i=hIdx+1;i<rows.length;i++){
    const row = rows[i];
    const raw = str(row[nameCol]);
    if (!raw || raw === 'Name' || /^[\s-]+$/.test(raw)) continue;

    const tm   = (raw.match(/[-–]\s*(Stream|SSO|CGC)\s*$/i) || [])[1] || 'OTHER';
    const name = raw.replace(/[-–]\s*(Stream|SSO|CGC)\s*$/i,'')
                    .replace(/\s*Strava\s*/gi,'').replace(/@\S+/g,'').trim();
    if (!name) continue;

    const monthly = {};
    for (const c in colMap){ const v = num(row[c]); if (v > 0) monthly[colMap[c]] = v; }

    let total = totalCol > 0 ? num(row[totalCol]) : 0;
    // Use the months when the Summary formula is empty or misses a column.
    // Whole-km rounding explains a gap of at most 0.5 km per month.
    const keys = Object.keys(monthly);
    const monthSum = keys.reduce((s,k)=>s+monthly[k],0);
    if (total <= 0 || monthSum - total > keys.length*0.5 + 0.5) total = monthSum;

    // Add each monthly tab, unless All Summary already has that month for this runner
    const id = name.toLowerCase();
    if (!known[id]){
      known[id] = true;
      for (const k in extra){
        const x = extra[k][id];
        if (x && !monthly[k]){ monthly[k] = x.km; total += x.km; }
      }
    }
    total = Math.round(total*100)/100;

    if (total > 0 || Object.keys(monthly).length > 0)
      runners.push({ name, fullName: raw, team: tm.toUpperCase(), monthly, total });
  }

  // Runners who are in a monthly tab but not in All Summary yet
  const added = {};
  for (const k in extra) for (const id in extra[k]){
    if (known[id]) continue;
    const x = extra[k][id];
    const r = added[id] || (added[id] = { name:x.name, fullName:x.name, team:'OTHER', monthly:{}, total:0 });
    r.monthly[k] = x.km;
    r.total = Math.round((r.total + x.km)*100)/100;
  }
  for (const id in added) runners.push(added[id]);

  return runners.sort((a,b)=>b.total-a.total);
}

// ── MONTHLY TABS → MONTHS MISSING FROM ALL SUMMARY ────────────
//  Reads the latest All Summary month and every later tab. The latest month is
//  included because its column may be only partly filled in. Older months are
//  history and always come from All Summary.
function readMonthTabs(ss, colMap, nameMap){
  let last = 0;
  for (const c in colMap) last = Math.max(last, monthOrder(colMap[c]));

  const out = {};
  for (const sheet of ss.getSheets()){
    const tab = sheet.getName().trim(), order = monthOrder(tab);
    if (!order || order < last) continue;
    const key = MONTH_NAMES[order%100 - 1] + String(Math.floor(order/100)).slice(2);
    const kms = readMonthTotals(sheet.getDataRange().getDisplayValues(), nameMap);
    if (Object.keys(kms).length) out[key] = kms;      // a tab with no km yet is not a month
  }
  return out;
}

// 'Oct2026', 'Oct26' → 202610; 'July26' → 202607; anything else → 0
function monthOrder(name){
  const m = /^([A-Za-z]{3,9})\s*(\d{4}|\d{2})$/.exec(name);
  if (!m) return 0;
  const i = MONTH_NAMES.findIndex(n => n.slice(0,3).toLowerCase() === m[1].slice(0,3).toLowerCase());
  return i < 0 ? 0 : (m[2].length === 2 ? 2000 + +m[2] : +m[2])*100 + i + 1;
}

// Runner → km for one tab. Rows without a "No." count too: they are runners who
// missed the target, and All Summary includes them. Time rows have no runner name.
function readMonthTotals(rows, nameMap){
  const out = {};
  let hr = -1, nc = -1;
  for (let r=0;r<Math.min(rows.length,15) && hr<0;r++){
    nc = rows[r].slice(0,6).findIndex(c => str(c) === 'Runner');
    if (nc >= 0) hr = r;
  }
  if (hr < 0) return out;
  for (let r=hr+1;r<rows.length;r++){
    const raw = str(rows[r][nc]), km = num(rows[r][nc+3]);   // Runner | Champions | Min | KM
    if (!raw || km <= 0) continue;
    const name = resolveName(raw, nameMap), id = name.toLowerCase();
    if (!id) continue;
    out[id] = { name, km: Math.round(((out[id] ? out[id].km : 0) + km)*100)/100 };
  }
  return out;
}

// ── CURRENT MONTH ─────────────────────────────────────────────
function readCurrentMonth(ss, now, nameMap){
  const m  = now.getMonth();
  const y  = now.getFullYear();
  const sy = String(y).slice(2);
  const base = MONTH_TAB_NAMES[m];
  const candidates = [base+y, base+sy, base.slice(0,3)+y, base.slice(0,3)+sy];

  let sheet = null, foundName = null;
  for (const c of candidates){ sheet = ss.getSheetByName(c); if (sheet){ foundName = c; break; } }
  if (!sheet) return { error:'Current month tab not found', tried:candidates };

  return parseMonthSheet(sheet.getDataRange().getDisplayValues(), foundName, now, nameMap);
}

function parseMonthSheet(rows, tabName, now, nameMap){
  const daysInMonth = new Date(now.getFullYear(), now.getMonth()+1, 0).getDate();
  const result = { tab:tabName, daysInMonth, today:now.getDate(), runners:[] };

  // Find "No." header
  let noRow = -1, noCol = 0;
  for (let r=0;r<Math.min(rows.length,15);r++){
    for (let c=0;c<Math.min(rows[r].length,5);c++){
      const v = str(rows[r][c]);
      if (v === 'No.' || v === 'No'){ noRow=r; noCol=c; break; }
    }
    if (noRow >= 0) break;
  }

  let dr;
  if (noRow < 0){
    dr = -1;
    for (let r=0;r<Math.min(rows.length,15);r++){
      if (str(rows[r][0]) === '1' && num(rows[r][3]) > 0){ dr=r; noCol=0; break; }
    }
    if (dr < 0) return result;
  } else {
    dr = noRow + 1;
    while (dr < rows.length){ const v = str(rows[dr][noCol]); if (/^\d+$/.test(v) && +v<=200) break; dr++; }
  }

  // Layout: No | Runner | Champion | MinKM | KM | % | Time | day1 day2 ...
  for (let r=dr;r<rows.length;r++){
    const row = rows[r];
    const no  = parseInt(str(row[noCol]));
    if (isNaN(no) || no <= 0) continue;

    const rawRunner = str(row[noCol+1]);
    const runner    = resolveName(rawRunner, nameMap);   // ← server-side display name
    const champ     = str(row[noCol+2]);
    const minKm     = num(row[noCol+3]);
    const km        = num(row[noCol+4]);
    const pctRaw    = num(row[noCol+5]);
    const pct       = pctRaw || (minKm > 0 ? Math.round(km/minKm*10000)/100 : 0);
    const timeStr   = str(row[noCol+6]);

    // Daily KM — getDisplayValues gives on-screen text, so empty-cell issue is gone.
    const daily = {};
    for (let c=noCol+7;c<row.length;c++){
      const v = num(row[c]);
      if (v > 0) daily[c-(noCol+6)] = v;
    }

    result.runners.push({
      no, runner,
      champion: champ, minKm, km,
      pct: Math.round(pct*100)/100,
      timeStr, daily,
      passed: minKm > 0 && km >= minKm
    });
  }
  return result;
}
