// Content script: informa ao background quais teclas (Ctrl/Alt/Shift) estavam
// pressionadas no último clique. O Raio usa isso para "impedir" ou "forçar" a captura.
function mods(e) {
  const m = [];
  if (e.ctrlKey) m.push("Ctrl");
  if (e.altKey) m.push("Alt");
  if (e.shiftKey) m.push("Shift");
  return m.join("+");
}

function report(e) {
  try {
    chrome.runtime.sendMessage({ type: "mods", mods: mods(e) }).catch(() => {});
  } catch (err) {
    // contexto da extensão invalidado (extensão recarregada): ignora
  }
}

// Em todo clique (inclusive sem tecla) para o valor anterior nunca ficar "preso".
addEventListener("mousedown", report, true);
addEventListener("click", report, true);
// Teclado: só quando há modificador (Enter em um link, por exemplo).
addEventListener("keydown", (e) => { if (e.ctrlKey || e.altKey || e.shiftKey) report(e); }, true);

// ---------- links de uso único (1fichier) ----------
// O botão final do 1fichier aponta para um servidor c-N.1fichier.com com um token que só vale uma vez:
// se o navegador clica, ele consome o token e o Raio não consegue repetir o endereço depois.
// Por isso o clique é segurado aqui, antes de qualquer pedido, e o endereço vai para o Raio fazer o
// primeiro (e único) pedido. Se o Raio não aceitar (fechado, desativado), o navegador segue o link
// normalmente, com o token ainda intacto.
const ONE_TIME_HOST = /^[a-z]-\d+\.1fichier\.com$/i;
let oneTimeBusy = false;

function pageFileInfo() {
  // nome e tamanho que a própria página mostra (ex.: "EP9000-....pkg" e "13.57 GB")
  let filename = "", size = 0;
  const text = (document.body && document.body.innerText) || "";
  const nameMatch = text.match(/[\w][\w.\-\s]{2,180}\.(?:pkg|zip|rar|7z|iso|exe|msi|apk|mp4|mkv|avi|mp3|pdf|bin|tar|gz)\b/i);
  if (nameMatch) filename = nameMatch[0].replace(/\s+/g, "");   // a página quebra nomes longos em duas linhas
  const sizeMatch = text.match(/([\d]+(?:[.,][\d]+)?)\s*(GB|MB|KB)\b/i);
  if (sizeMatch) {
    const mult = { KB: 1024, MB: 1024 ** 2, GB: 1024 ** 3 }[sizeMatch[2].toUpperCase()];
    size = Math.round(parseFloat(sizeMatch[1].replace(",", ".")) * mult);
  }
  if (!filename || !size) {
    // a página final do 1fichier não mostra nome nem tamanho; a primeira página mostrava e ficou guardado
    try {
      const saved = JSON.parse(sessionStorage.getItem("raio-1fichier") || "{}");
      filename = filename || saved.filename || "";
      size = size || saved.size || 0;
    } catch (err) {}
  }
  return { filename, size };
}

// guarda nome/tamanho da primeira página do 1fichier para usar na página final, que não os mostra
if (/(^|\.)1fichier\.com$/i.test(location.hostname)) {
  const remember = () => {
    const info = pageFileInfo();
    if (info.filename) {
      try { sessionStorage.setItem("raio-1fichier", JSON.stringify(info)); } catch (err) {}
    }
  };
  if (document.readyState === "loading") addEventListener("DOMContentLoaded", remember);
  else remember();
}

async function handOneTime(url, form) {
  if (oneTimeBusy) return;
  oneTimeBusy = true;
  try {
    const r = await chrome.runtime.sendMessage({
      type: "one-time-download", url, referrer: location.href, form: form || null, ...pageFileInfo()
    });
    if (!r || !r.ok) location.href = url;   // Raio não assumiu: o navegador baixa, token intacto
  } catch (err) {
    location.href = url;
  } finally {
    setTimeout(() => { oneTimeBusy = false; }, 3000);
  }
}

addEventListener("click", (e) => {
  if (e.button !== 0 || e.ctrlKey || e.altKey || e.shiftKey || e.metaKey) return;
  if (!/(^|\.)1fichier\.com$/i.test(location.hostname)) return;
  const a = e.target && e.target.closest ? e.target.closest("a[href]") : null;
  if (!a) return;
  let u;
  try { u = new URL(a.href); } catch (err) { return; }
  if (!ONE_TIME_HOST.test(u.hostname) || !/^\/c\d+/.test(u.pathname)) return;
  e.preventDefault();
  e.stopPropagation();
  handOneTime(u.href, null);
}, true);

addEventListener("submit", (e) => {
  if (!/(^|\.)1fichier\.com$/i.test(location.hostname)) return;
  const f = e.target;
  if (!f || !f.action) return;
  let u;
  try { u = new URL(f.action, location.href); } catch (err) { return; }
  if (!ONE_TIME_HOST.test(u.hostname)) return;
  const fields = {};
  try {
    for (const [k, v] of new FormData(f).entries()) {
      if (typeof v === "string") fields[k] = v;
    }
  } catch (err) { return; }
  e.preventDefault();
  e.stopPropagation();
  handOneTime(u.href, fields);
}, true);
