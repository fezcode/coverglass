// Acrylic theme for Spicetify
//  - feeds the current album art into the blurred backdrop layer
//  - replaces Spotify's native (opaque) caption buttons with Windows 11 style ones
(function acrylic() {
  const P = window.Spicetify && Spicetify.Platform;
  if (!P || !Spicetify.Player || !Spicetify.Player.data || !document.querySelector(".Root__top-container")) {
    setTimeout(acrylic, 300);
    return;
  }

  const root = document.documentElement;

  /* ---------------- Backdrop from album art ---------------- */

  function toHttp(uri) {
    if (!uri) return null;
    if (uri.startsWith("spotify:image:")) return "https://i.scdn.co/image/" + uri.slice(14);
    return uri;
  }

  function updateBackdrop() {
    const meta = Spicetify.Player.data?.item?.metadata || {};
    const url = toHttp(meta.image_xlarge_url || meta.image_large_url || meta.image_url);
    if (!url) {
      root.style.removeProperty("--acrylic-image");
      return;
    }
    const img = new Image(); // preload so the swap doesn't flash
    img.onload = () => root.style.setProperty("--acrylic-image", `url("${url}")`);
    img.src = url;
  }

  Spicetify.Player.addEventListener("songchange", updateBackdrop);
  updateBackdrop();

  /* ---------------- Windows 11 caption buttons ---------------- */
  // Spotify paints its min/max/close natively with an opaque dark background that
  // CSS can't reach. Hide them and draw our own, driven by Spotify's window APIs.

  const ui = P.ControlMessageAPI?._updateUiClient;
  const win = P.FocusMainWindowAPI?._windowStateClient;
  const isWindows = document.body.classList.contains("spotify__os--is-windows") ||
    document.querySelector(".spotify__os--is-windows");
  if (!ui?.setButtonsVisibility || !win?.setWindowState || !isWindows) return;

  const STATE = { NORMAL: 1, MAXIMIZED: 2, MINIMIZED: 3 };
  const icon = {
    min: '<svg viewBox="0 0 10 10"><path d="M0 5h10" /></svg>',
    max: '<svg viewBox="0 0 10 10"><rect x="0.5" y="0.5" width="9" height="9" rx="1" /></svg>',
    restore:
      '<svg viewBox="0 0 10 10"><rect x="0.5" y="2.5" width="7" height="7" rx="1" /><path d="M2.5 2.5V1.5a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v5a1 1 0 0 1-1 1h-1" /></svg>',
    close: '<svg viewBox="0 0 10 10"><path d="M0.5 0.5l9 9M9.5 0.5l-9 9" /></svg>',
  };

  const bar = document.createElement("div");
  bar.className = "acrylic-caption";
  bar.innerHTML = `
    <button class="acrylic-caption-btn" data-act="min" aria-label="Minimize">${icon.min}</button>
    <button class="acrylic-caption-btn" data-act="max" aria-label="Maximize">${icon.max}</button>
    <button class="acrylic-caption-btn acrylic-caption-close" data-act="close" aria-label="Close">${icon.close}</button>`;
  document.body.appendChild(bar);

  const maxBtn = bar.querySelector('[data-act="max"]');
  let current = STATE.NORMAL;
  const reflect = (s) => {
    current = s;
    maxBtn.innerHTML = s === STATE.MAXIMIZED ? icon.restore : icon.max;
    maxBtn.setAttribute("aria-label", s === STATE.MAXIMIZED ? "Restore" : "Maximize");
  };

  bar.addEventListener("click", async (e) => {
    const act = e.target.closest("button")?.dataset.act;
    if (act === "min") win.setWindowState({ state: STATE.MINIMIZED });
    else if (act === "max")
      win.setWindowState({ state: current === STATE.MAXIMIZED ? STATE.NORMAL : STATE.MAXIMIZED });
    else if (act === "close") win.closeWindow({});
  });

  try {
    win.subscribeWindowState({}, (m) => m && m.state && m.state !== STATE.MINIMIZED && reflect(m.state));
  } catch {}
  win.getWindowState({}).then((m) => m?.state && reflect(m.state)).catch(() => {});

  // Only hide the native buttons once ours are on screen.
  ui.setButtonsVisibility({ showButtons: false }).then(
    () => root.classList.add("acrylic-custom-caption"),
    () => bar.remove()
  );
})();
