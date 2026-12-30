// Primește din jocul StartONG AI (Roblox) feedback-ul copiilor și activitatea lor
// (ce niveluri au jucat) și le scrie în tabelul Google „StartONG AI – feedback workshop”.
// E un proiect Apps Script separat (în Drive, lângă tabel), publicat drept aplicație web
// (vezi tools/feedback/README.md). Jocul trimite datele de pe server, cu HttpService.
//
// Siguranță:
//   - cererea trebuie să aibă în link cheia proiectului (?cheie=...); fără ea, nu se scrie nimic.
//     Cheia se generează singură, la prima rulare a funcției linkPentruRoblox, și stă în
//     proprietățile scriptului, nu în cod;
//   - textul copiilor vine deja filtrat de Roblox (TextService) și e tăiat la 300 de caractere;
//   - un text care începe cu = + - @ e scris ca text simplu, ca să nu devină formulă.

// Tabelul în care se scrie (id-ul din linkul lui)
const ID_TABEL = '1nvVpiaWbasNLtBdMZvkB0u0VjW3BzMpZOq1dAh38DK8';

// Coloanele cu note din tabul Feedback, în ordine
const JOCURI = ['ScanLab', 'BrainGym', 'BalancePark', 'PrecisionTrack', 'ShieldBase'];

// Rulează-o din editor (Run): scrie în jurnal cheia, care se pune în Roblox Studio ca
// atribut „Cheie” pe ServerStorage.FeedbackUrl. Linkul (Value) e „Web app URL” din
// Deploy > Manage deployments: cel care se termină în /exec. Atenție: linkul din editor
// (ScriptApp.getService().getUrl()) e cel de test, /dev, și cere logare Google.
function linkPentruRoblox() {
  console.log('Cheia pentru Roblox (atributul Cheie pe ServerStorage.FeedbackUrl):\n' + cheie());
}

// Cheia proiectului: generată o singură dată, la întâmplare
function cheie() {
  const proprietati = PropertiesService.getScriptProperties();
  let c = proprietati.getProperty('CHEIE');
  if (!c) {
    c = Utilities.getUuid().replace(/-/g, '') + Utilities.getUuid().replace(/-/g, '');
    proprietati.setProperty('CHEIE', c);
  }
  return c;
}

function doPost(e) {
  if (!e || !e.parameter || e.parameter.cheie !== cheie()) {
    return raspuns({ ok: false, eroare: 'cheie' });
  }
  let date;
  try {
    date = JSON.parse(e.postData.contents);
  } catch (err) {
    return raspuns({ ok: false, eroare: 'json' });
  }

  const lacat = LockService.getScriptLock();
  lacat.waitLock(10000);
  try {
    const tabel = SpreadsheetApp.openById(ID_TABEL);
    if (date.Tip === 'Feedback') {
      const note = date.Note || {};
      tabel.getSheetByName('Feedback').appendRow([
        new Date(),
        text(date.Cont),
        '', // Copil: îl completează animatorul
        ...JOCURI.map((joc) => nota(note[joc])),
        text(date.NuAPlacut),
        text(date.Mesaj),
      ]);
    } else if (date.Tip === 'Activitate') {
      tabel.getSheetByName('Activitate').appendRow([
        new Date(),
        text(date.Cont),
        '',
        text(date.Joc),
        numar(date.Nivel),
        numar(date.Puncte),
        numar(date.Corecte),
        numar(date.Total),
        text(date.Card),
      ]);
    } else {
      return raspuns({ ok: false, eroare: 'tip' });
    }
  } finally {
    lacat.releaseLock();
  }
  return raspuns({ ok: true });
}

// Text sigur pentru o celulă: scurt și niciodată formulă
function text(valoare) {
  let s = String(valoare === undefined || valoare === null ? '' : valoare).slice(0, 300);
  if (/^[=+\-@]/.test(s)) {
    s = "'" + s;
  }
  return s;
}

// O notă de la 1 la 5, sau gol dacă jocul n-a fost notat
function nota(valoare) {
  const n = Number(valoare);
  return Number.isInteger(n) && n >= 1 && n <= 5 ? n : '';
}

function numar(valoare) {
  const n = Number(valoare);
  return Number.isFinite(n) ? n : '';
}

function raspuns(obiect) {
  return ContentService.createTextOutput(JSON.stringify(obiect)).setMimeType(ContentService.MimeType.JSON);
}
