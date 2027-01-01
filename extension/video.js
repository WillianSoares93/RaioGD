// Botão "Baixar este vídeo" sobre os <video> da página, com painel de qualidades (vídeo) e formatos de áudio.
// Quem analisa e baixa é o Raio (via background.js). Este script só desenha a interface.
(() => {
  "use strict";
  if (globalThis.__pydmVideoLoaded) return;
  globalThis.__pydmVideoLoaded = true;

  const MIN_W = 240, MIN_H = 135;   // vídeos menores (miniaturas, anúncios) são ignorados
  const HIDE_MS = 1000;

  let host = null, root = null, btn = null, panel = null;
  let current = null;               // <video> sobre o qual o botão está
  let panelOpen = false, busy = false, token = 0;
  let hideTimer = 0, posTimer = 0, lastMove = 0;
  let cfgCache = { t: 0, on: false };

  // ---------- utilidades ----------
  function fmtSize(n) {
    if (!n || n <= 0) return "";
    const u = ["B", "KB", "MB", "GB"];
    let i = 0, v = n;
    while (v >= 1024 && i < u.length - 1) { v /= 1024; i++; }
    return "~" + (i >= 2 ? v.toFixed(1) : Math.round(v)) + " " + u[i];
  }

  // No YouTube só as páginas de vídeo; a página inicial tem prévias que não são vídeos baixáveis.
  function pageSupported(loc) {
    if (/(^|\.)youtube\.com$/i.test(loc.hostname)) return /^\/(watch|shorts|embed|live)(\/|$)/.test(loc.pathname);
    return true;
  }

  // Endereços http(s) do próprio <video> (blob: não dá para baixar direto).
  function directSources(v, base) {
    const out = new Set();
    const add = (u) => {
      if (!u) return;   // vazio resolveria para a própria URL da página
      try {
        const a = new URL(u, base);
        if (a.protocol === "http:" || a.protocol === "https:") out.add(a.href);
      } catch (e) { /* ignora */ }
    };
    if (v) {
      add(v.currentSrc); add(v.src);
      if (v.querySelectorAll) v.querySelectorAll("source[src]").forEach((s) => add(s.src));
    }
    return [...out].filter(Boolean).slice(0, 4);
  }

  function send(msg) {
    try {
      return Promise.resolve(chrome.runtime.sendMessage(msg)).catch(() => null);
    } catch (e) {   // extensão recarregada: o contexto deste script ficou inválido
      return Promise.resolve(null);
    }
  }

  async function enabled() {
    if (Date.now() - cfgCache.t < 15000) return cfgCache.on;
    const c = await send({ type: "video-config" });
    cfgCache = { t: Date.now(), on: !!(c && c.online && c.enabled) };
    return cfgCache.on;
  }

  function el(tag, cls, text) {
    const e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }

  // ---------- interface (Shadow DOM: o CSS da página não mexe nela e vice-versa) ----------
  const CSS = `
    :host{all:initial}
    *{box-sizing:border-box;font-family:"Segoe UI",Roboto,Arial,sans-serif}
    .wrap{position:absolute;right:0;top:0;display:flex;flex-direction:column;align-items:flex-end;pointer-events:none}
    .btn{pointer-events:auto;display:flex;align-items:center;gap:8px;cursor:pointer;border:1px solid rgba(255,255,255,.22);
      border-radius:999px;padding:6px 14px 6px 7px;background:linear-gradient(135deg,#2f7bff,#0a248c);color:#fff;
      font-size:13px;font-weight:600;letter-spacing:.01em;box-shadow:0 4px 14px rgba(10,36,140,.55);
      transition:transform .12s ease,box-shadow .12s ease,filter .12s ease}
    .btn:hover{filter:brightness(1.12);transform:translateY(-1px);box-shadow:0 6px 18px rgba(10,36,140,.7)}
    .btn:active{transform:translateY(0);filter:brightness(.98)}
    .arrow{display:flex;align-items:center;justify-content:center;width:24px;height:24px;border-radius:50%;
      background:rgba(255,255,255,.16)}
    .arrow svg{width:14px;height:14px;display:block}
    .panel{pointer-events:auto;margin-top:8px;width:380px;max-width:92vw;overflow:auto;background:#fff;color:#1b1f2a;
      border:1px solid rgba(15,23,42,.14);border-radius:14px;box-shadow:0 12px 36px rgba(8,16,60,.38);font-size:13px;
      animation:pop .14s ease-out}
    @keyframes pop{from{opacity:0;transform:translateY(-4px) scale(.98)}to{opacity:1;transform:none}}
    .panel[hidden]{display:none}
    .head{display:flex;align-items:center;gap:8px;padding:10px 12px;color:#fff;font-weight:600;
      background:linear-gradient(135deg,#2f7bff,#0a248c)}
    .logo{display:flex;flex:none}
    .logo svg{width:16px;height:16px;display:block}
    .title{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
    .x{flex:none;cursor:pointer;border:0;background:none;font-size:15px;line-height:1;color:#fff;opacity:.8;padding:2px 4px;
      border-radius:6px}
    .x:hover{opacity:1;background:rgba(255,255,255,.18)}
    .sec{padding:10px 12px 4px;font-size:11px;font-weight:700;letter-spacing:.06em;color:#0a248c;text-transform:uppercase}
    .row{display:flex;justify-content:space-between;align-items:center;gap:12px;padding:8px 12px;cursor:pointer;
      transition:background .1s ease}
    .row:hover{background:#eaf1ff}
    .row:active{background:#d9e6ff}
    .size{color:#4a5568;white-space:nowrap;background:#eef1f7;border-radius:999px;padding:1px 9px;font-size:12px}
    .msg{padding:14px 12px;line-height:1.45}
    .warn{padding:9px 12px;background:#fff8e1;color:#7a5b00;font-size:12px;border-top:1px solid #f0e2a8;line-height:1.4}
    .ok{color:#188038;font-weight:600}
    .err{color:#b3261e}
    @media (prefers-color-scheme:dark){
      .panel{background:#151a2c;color:#e8ecf8;border-color:rgba(255,255,255,.12)}
      .sec{color:#8fb0ff}
      .row:hover{background:#202a4d}
      .row:active{background:#2a3763}
      .size{background:#232b47;color:#aab4d4}
      .warn{background:#2a2410;color:#f2d98a;border-top-color:#4a3f14}
      .ok{color:#5fd38a}
      .err{color:#ff8a80}
    }
  `;

  // ícones desenhados em SVG (sem imagens externas)
  const SVG_NS = "http://www.w3.org/2000/svg";
  function svgIcon(kind) {
    const s = document.createElementNS(SVG_NS, "svg");
    s.setAttribute("viewBox", "0 0 24 24");
    s.setAttribute("aria-hidden", "true");
    const p = document.createElementNS(SVG_NS, "path");
    if (kind === "bolt") {            // o raio da marca
      p.setAttribute("d", "M13.5 2 5 13.2h5.6L9.4 22 19 9.6h-5.8z");
      p.setAttribute("fill", "#ffc933");
    } else {                          // seta de download
      p.setAttribute("d", "M12 4v10m0 0 4.5-4.5M12 14 7.5 9.5M5.5 19.5h13");
      p.setAttribute("fill", "none");
      p.setAttribute("stroke", "#fff");
      p.setAttribute("stroke-width", "2.4");
      p.setAttribute("stroke-linecap", "round");
      p.setAttribute("stroke-linejoin", "round");
    }
    s.append(p);
    return s;
  }
  function iconBox(cls, kind) {
    const e = el("span", cls);
    e.append(svgIcon(kind));
    return e;
  }

  function ensureUi() {
    if (host) return;
    host = document.createElement("pydm-video-ui");
    host.style.cssText = "all:initial;position:fixed;z-index:2147483647;display:none;left:0;top:0;width:0;height:0;";
    root = host.attachShadow({ mode: "closed" });
    try {
      const sheet = new CSSStyleSheet();
      sheet.replaceSync(CSS);
      root.adoptedStyleSheets = [sheet];
    } catch (e) {
      const st = el("style"); st.textContent = CSS; root.append(st);
    }
    const wrap = el("div", "wrap");
    btn = el("button", "btn");
    btn.type = "button";
    btn.append(iconBox("arrow", "download"), el("span", "", "Baixar este vídeo"));
    panel = el("div", "panel");
    panel.hidden = true;
    wrap.append(btn, panel);
    root.append(wrap);
    document.documentElement.append(host);

    btn.addEventListener("click", (e) => {
      if (!e.isTrusted) return;   // ignora cliques fabricados pela página
      e.stopPropagation();
      panelOpen ? closePanel() : openPanel();
    });
    host.addEventListener("mouseenter", cancelHide);
    host.addEventListener("mouseleave", scheduleHide);
  }

  function place() {
    if (!current || !host) return;
    const r = current.getBoundingClientRect();
    const visible = current.isConnected && r.width >= MIN_W && r.height >= MIN_H &&
      r.bottom > 48 && r.top < innerHeight - 48 && r.right > 48 && r.left < innerWidth - 48;
    if (!visible || document.fullscreenElement) { hideAll(); return; }
    const x = Math.min(r.right, innerWidth) - 10;
    const y = Math.max(r.top, 0) + 10;
    host.style.left = x + "px";
    host.style.top = y + "px";
    panel.style.maxHeight = Math.max(160, innerHeight - y - 70) + "px";
  }

  function cancelHide() { clearTimeout(hideTimer); hideTimer = 0; }
  function scheduleHide() {
    if (panelOpen) return;
    cancelHide();
    hideTimer = setTimeout(hideAll, HIDE_MS);
  }
  function hideAll() {
    cancelHide();
    closePanel();
    if (host) host.style.display = "none";
    current = null;
    if (posTimer) { clearInterval(posTimer); posTimer = 0; }
  }

  async function show(v) {
    if (!pageSupported(location)) return;
    if (current === v && host && host.style.display === "block") { cancelHide(); return; }
    if (!(await enabled())) return;
    current = v;
    ensureUi();
    host.style.display = "block";
    place();
    cancelHide();
    if (!posTimer) posTimer = setInterval(place, 150);
  }

  // ---------- painel ----------
  function closePanel() {
    panelOpen = false;
    token++;
    if (panel) panel.hidden = true;
  }

  function header(text) {
    const h = el("div", "head");
    h.append(iconBox("logo", "bolt"));
    const t = el("span", "title", text);
    t.title = text;
    const x = el("button", "x", "\u2715");
    x.type = "button";
    x.addEventListener("click", (e) => { if (e.isTrusted) closePanel(); });
    h.append(t, x);
    return h;
  }

  function showMessage(title, text, cls) {
    panel.replaceChildren(header(title), el("div", "msg " + (cls || ""), text));
  }

  async function openPanel() {
    const v = current;
    if (!v) return;
    panelOpen = true;
    panel.hidden = false;
    showMessage("Baixar este vídeo", "Analisando o vídeo...");
    const my = ++token;
    const res = await send({ type: "media-formats", url: location.href, referrer: document.referrer });
    if (my !== token || !panelOpen) return;   // o painel foi fechado ou reaberto enquanto analisava
    // se o yt-dlp não reconhece a página, oferece o que ela pediu na rede (vídeo, áudio e streams HLS/DASH)
    const failed = !res || res.ok === false || !((res.video || []).length || (res.audio || []).length);
    const sniffed = failed ? await sniffedList() : [];
    if (my !== token || !panelOpen) return;
    render(res, directSources(v, location.href), sniffed);
  }

  async function sniffedList() {
    const r = await send({ type: "media-sniffed" });
    return (r && Array.isArray(r.list)) ? r.list : [];
  }

  // "https://cdn/x/arquivo%20um.mp4?t=1" -> "arquivo um.mp4"
  function shortName(u) {
    try {
      const a = new URL(u);
      const last = decodeURIComponent(a.pathname.split("/").filter(Boolean).pop() || "");
      const name = last || a.hostname;
      return name.length > 30 ? name.slice(0, 27) + "..." : name;
    } catch (e) { return ""; }
  }

  function sniffedLabel(s) {
    if (s.kind === "manifest") return "Stream " + (s.ext === "m3u8" ? "HLS" : "DASH") + " (qualidades)";
    const audio = /^audio\//.test(s.mime || "");
    return (audio ? "Áudio" : "Vídeo") + (s.ext ? " " + s.ext.toUpperCase() : "");
  }

  function sniffedRow(s) {
    if (s.kind === "manifest") {
      const row = el("div", "row");
      const l = el("span", "", sniffedLabel(s));
      l.title = s.url;
      row.append(l, el("span", "size", "analisar"));
      row.addEventListener("click", (e) => { if (e.isTrusted) analyze(s.url, s.id); });
      return row;
    }
    const row = directRow(s.url, sniffedLabel(s) + " \u2014 " + shortName(s.url), fmtSize(s.size) || "direto", location.href, s.id);
    row.firstChild.title = s.url;
    return row;
  }

  // lista as qualidades de um stream (manifesto HLS/DASH) pelo yt-dlp, com o endereço da página como origem
  let targetSid = "";   // id da mídia detectada que está sendo analisada (a extensão acha os cabeçalhos dela por esse id)
  async function analyze(url, sid) {
    if (busy) return;
    const my = ++token;
    targetSid = sid || "";
    showMessage("Baixar este vídeo", "Analisando o stream...");
    const res = await send({ type: "media-formats", url, referrer: location.href, sid: targetSid });
    if (my !== token || !panelOpen) return;
    render(res, [], [], url);
  }

  function optionRow(res, opt, target) {
    const row = el("div", "row");
    row.append(el("span", "", opt.label), el("span", "size", fmtSize(opt.size)));
    row.addEventListener("click", (e) => { if (e.isTrusted) pick(res, opt, target); });
    return row;
  }

  function directRow(u, label, tag, referrer, sid) {
    let ext = "";
    try { ext = (new URL(u).pathname.match(/\.([a-z0-9]{2,5})$/i) || [])[1] || ""; } catch (e) { /* ignora */ }
    const row = el("div", "row");
    row.append(el("span", "", label || "Arquivo do vídeo" + (ext ? " (" + ext.toUpperCase() + ")" : "")),
      el("span", "size", tag || "direto"));
    row.addEventListener("click", async (e) => {
      if (!e.isTrusted || busy) return;
      busy = true;
      const r = await send({ type: "download-direct", url: u, referrer: referrer || document.referrer || location.href, sid });
      busy = false;
      done(r && r.ok, "Adicionado ao Raio", r && r.message);
    });
    return row;
  }

  function render(res, direct, sniffed, target) {
    sniffed = sniffed || [];
    const failed = !res || res.ok === false || !((res.video || []).length || (res.audio || []).length);
    if (failed) {
      const offline = !res || res.error === "offline";
      let text = offline ? "Não consegui falar com o Raio. Ele está aberto?" :
        (res.message || "Não foi possível analisar este vídeo.");
      if (!offline && /unsupported url/i.test(text)) text = "O Raio não reconheceu o vídeo pelo endereço desta página.";
      const parts = [header("Baixar este vídeo"), el("div", "msg err", text)];
      if (direct.length) {
        parts.push(el("div", "sec", "Arquivo da página"));
        direct.forEach((u) => parts.push(directRow(u)));
      }
      if (sniffed.length) {
        parts.push(el("div", "sec", "Detectados na página"));
        sniffed.forEach((s) => parts.push(sniffedRow(s)));
      } else if (!offline && !direct.length && target == null) {
        parts.push(el("div", "warn", "Dê play no vídeo e abra este painel de novo: o Raio detecta o endereço do vídeo " +
          "enquanto a página o carrega."));
      }
      panel.replaceChildren(...parts);
      return;
    }
    const parts = [header((target ? document.title : res.title) || document.title || "Baixar este vídeo")];
    if (res.live) parts.push(el("div", "warn", "Esta página parece uma transmissão ao vivo; o download pode não terminar."));
    if (res.video.length) {
      parts.push(el("div", "sec", "Vídeo"));
      res.video.forEach((o) => parts.push(optionRow(res, o, target)));
    }
    if (res.audio.length) {
      parts.push(el("div", "sec", "Somente áudio"));
      res.audio.forEach((o) => parts.push(optionRow(res, o, target)));
    }
    if (!res.ffmpeg) {
      parts.push(el("div", "warn", "Sem o ffmpeg só aparecem as qualidades que já trazem som e não dá para " +
        "converter em MP3/WAV. Instale em Raio > Opções > Vídeo."));
    }
    if (res.deno === false && /(^|\.)youtube\.com$/i.test(location.hostname)) {
      parts.push(el("div", "warn", "O YouTube exige o Deno para liberar todas as qualidades. " +
        "Instale em Raio > Opções > Vídeo."));
    }
    panel.replaceChildren(...parts);
  }

  async function pick(res, opt, target) {
    if (busy) return;
    busy = true;
    const title = ((target ? document.title : res.title) || document.title || "").replace(/ - YouTube$/, "");
    const r = await send({
      type: "media-download", url: target || location.href, referrer: target ? location.href : document.referrer,
      id: opt.id, title, est: opt.size || 0, sid: target ? targetSid : ""
    });
    busy = false;
    done(r && r.ok, "Adicionado ao Raio: " + opt.label, r && r.message);
  }

  function done(ok, okText, errText) {
    if (!panelOpen) return;
    if (ok) {
      showMessage("Raio", "\u2713 " + okText, "ok");
      setTimeout(() => { if (panelOpen) closePanel(); }, 1600);
    } else {
      showMessage("Raio", errText || "Não foi possível enviar ao Raio. Ele está aberto?", "err");
    }
  }

  // ---------- detecção do vídeo sob o mouse ----------
  function qualifies(v) {
    const r = v.getBoundingClientRect();
    if (r.width < MIN_W || r.height < MIN_H) return false;
    const cs = getComputedStyle(v);
    return cs.visibility !== "hidden" && cs.display !== "none";
  }

  function videoAt(x, y) {
    for (const e of document.elementsFromPoint(x, y)) {
      if (e.tagName === "VIDEO" && qualifies(e)) return e;
    }
    return null;
  }

  addEventListener("mousemove", (e) => {
    const now = Date.now();
    if (now - lastMove < 100) return;   // não precisa checar a cada pixel
    lastMove = now;
    if (document.fullscreenElement) return;
    if (host && e.composedPath().includes(host)) { cancelHide(); return; }
    const v = videoAt(e.clientX, e.clientY);
    if (v) show(v); else scheduleHide();
  }, true);

  // clicar fora (ou Esc) fecha o painel
  addEventListener("mousedown", (e) => {
    if (panelOpen && !(host && e.composedPath().includes(host))) closePanel();
  }, true);
  addEventListener("keydown", (e) => { if (e.key === "Escape" && panelOpen) closePanel(); }, true);
  addEventListener("scroll", () => place(), true);
  addEventListener("resize", () => place());
  document.addEventListener("fullscreenchange", () => { if (document.fullscreenElement) hideAll(); });

  // ---------- "Baixar playlist" no menu de três pontos do YouTube ----------
  // Ao abrir o menu de um cartão de playlist (página inicial, busca, lateral), entra um item a mais no
  // popup do próprio YouTube. Clicar manda o endereço da playlist para o Raio, que abre a janela dela.
  let lastPlaylist = { url: "", t: 0 };
  function playlistUrlOf(node) {
    const card = node && node.closest ? node.closest(
      "ytd-rich-item-renderer,ytd-video-renderer,ytd-compact-video-renderer,ytd-playlist-renderer," +
      "ytd-grid-video-renderer,yt-lockup-view-model,ytd-rich-grid-media") : null;
    const a = card ? card.querySelector('a[href*="list="]') : null;
    if (!a) return "";
    try {
      const list = new URL(a.href).searchParams.get("list");
      return list ? "https://www.youtube.com/playlist?list=" + encodeURIComponent(list) : "";
    } catch (e) { return ""; }
  }
  if (/(^|\.)youtube\.com$/i.test(location.hostname)) {
    addEventListener("click", (e) => {
      const url = playlistUrlOf(e.target);
      if (url) lastPlaylist = { url, t: Date.now() };
    }, true);
    const inject = () => {
      if (!lastPlaylist.url || Date.now() - lastPlaylist.t > 3000) return;
      const popup = document.querySelector(
        "yt-sheet-view-model yt-list-view-model[role='menu']," +
        "ytd-menu-popup-renderer tp-yt-paper-listbox, tp-yt-iron-dropdown [role='menu']");
      if (!popup || popup.querySelector("[data-raio-playlist]")) return;
      // clona um item do próprio menu para o nosso ficar igual aos outros (ícone, espaçamento, tema)
      const model = popup.querySelector("yt-list-item-view-model, ytd-menu-service-item-renderer");
      let item;
      if (model) {
        item = model.cloneNode(true);
        const title = item.querySelector(".ytListItemViewModelTitle, yt-formatted-string, [role='text']");
        if (title) title.textContent = "Baixar playlist";
        const icon = item.querySelector("svg");
        if (icon) {
          const img = document.createElement("img");
          img.src = "data:image/png;base64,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";
          img.alt = "";
          img.style.cssText = "width:24px;height:24px;display:block;";
          icon.replaceWith(img);
        }
      } else {
        item = document.createElement("div");
        item.textContent = "⚡ Baixar playlist";
        item.style.cssText = "display:flex;align-items:center;min-height:36px;padding:0 16px;cursor:pointer;" +
          "font-family:Roboto,Arial,sans-serif;font-size:14px;color:var(--yt-spec-text-primary,#0f0f0f);";
      }
      item.dataset.raioPlaylist = "1";
      item.addEventListener("click", async (e) => {
        if (!e.isTrusted) return;
        e.stopPropagation();
        e.preventDefault();
        const url = lastPlaylist.url;
        document.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true }));
        await send({ type: "download-direct", url, referrer: location.href });
      }, true);
      popup.append(item);
    };
    new MutationObserver(inject).observe(document.documentElement, { childList: true, subtree: true });
  }

  // gancho de teste (não existe no navegador)
  if (globalThis.__PYDM_TEST__) {
    Object.assign(globalThis.__PYDM_TEST__, {
      fmtSize, pageSupported, directSources, shortName, sniffedLabel, show, openPanel, closePanel, hideAll, place,
      state: () => ({ host, panel, btn, current, panelOpen })
    });
  }
})();
