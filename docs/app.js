(() => {
  // 1. Mobile navigation drawer
  const menuToggle = document.querySelector(".menu-toggle");
  const mobileNav = document.getElementById("mobile-nav");

  function setMenuOpen(open) {
    if (!menuToggle || !mobileNav) return;
    menuToggle.setAttribute("aria-expanded", String(open));
    menuToggle.setAttribute(
      "aria-label",
      open ? "Tutup menu navigasi" : "Buka menu navigasi"
    );
    mobileNav.hidden = !open;
  }

  if (menuToggle && mobileNav) {
    menuToggle.addEventListener("click", () => {
      const isOpen = menuToggle.getAttribute("aria-expanded") === "true";
      setMenuOpen(!isOpen);
    });

    mobileNav.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", () => setMenuOpen(false));
    });

    document.addEventListener("keydown", (event) => {
      if (
        event.key === "Escape" &&
        menuToggle.getAttribute("aria-expanded") === "true"
      ) {
        setMenuOpen(false);
        menuToggle.focus();
      }
    });
  }

  // 2. Accessible Screenshot Tour Tabs
  const tabs = Array.from(document.querySelectorAll('[role="tab"].tour-tab'));
  const tourImage = document.getElementById("tour-image");
  const tourTitle = document.getElementById("tour-title");
  const tourBody = document.getElementById("tour-body");
  const tourPanel = document.getElementById("panel-layar");

  function activateTab(tab, moveFocus) {
    tabs.forEach((item) => {
      const selected = item === tab;
      item.setAttribute("aria-selected", String(selected));
      item.tabIndex = selected ? 0 : -1;
    });

    if (tourPanel) {
      tourPanel.setAttribute("aria-labelledby", tab.id);
    }
    if (tourImage && tab.dataset.src) {
      tourImage.src = tab.dataset.src;
      tourImage.alt = tab.dataset.alt || "";
    }
    if (tourTitle && tab.dataset.title) {
      tourTitle.textContent = tab.dataset.title;
    }
    if (tourBody && tab.dataset.body) {
      tourBody.textContent = tab.dataset.body;
    }
    if (moveFocus) {
      tab.focus();
    }
  }

  tabs.forEach((tab, index) => {
    tab.addEventListener("click", () => activateTab(tab, false));

    tab.addEventListener("keydown", (event) => {
      let nextIndex = null;
      if (event.key === "ArrowDown" || event.key === "ArrowRight") {
        nextIndex = (index + 1) % tabs.length;
      } else if (event.key === "ArrowUp" || event.key === "ArrowLeft") {
        nextIndex = (index - 1 + tabs.length) % tabs.length;
      } else if (event.key === "Home") {
        nextIndex = 0;
      } else if (event.key === "End") {
        nextIndex = tabs.length - 1;
      }

      if (nextIndex !== null) {
        event.preventDefault();
        activateTab(tabs[nextIndex], true);
      }
    });
  });

  // 3. Progressive enhancement: fetch latest GitHub Release APK info
  const RELEASE_API =
    "https://api.github.com/repos/binolus/catat-sehat/releases/latest";

  async function hydrateLatestRelease() {
    try {
      const response = await fetch(RELEASE_API, {
        headers: { Accept: "application/vnd.github+json" },
      });
      if (!response.ok) return;

      const data = await response.json();
      const tag = typeof data.tag_name === "string" ? data.tag_name : "";
      const assets = Array.isArray(data.assets) ? data.assets : [];
      const apkAssets = assets.filter(
        (a) =>
          typeof a.name === "string" &&
          a.name.toLowerCase().endsWith(".apk") &&
          typeof a.browser_download_url === "string"
      );
      const apk =
        apkAssets.find((a) => a.name.toLowerCase().includes("arm64")) ||
        apkAssets.find((a) => a.name.toLowerCase().includes("universal")) ||
        apkAssets[0];

      if (apk) {
        document.querySelectorAll(".js-apk-link").forEach((el) => {
          el.setAttribute("href", apk.browser_download_url);
        });
      }

      if (tag) {
        document.querySelectorAll(".js-apk-label").forEach((el) => {
          el.textContent = `Unduh APK (${tag})`;
        });
      }

      const metaEl = document.getElementById("release-meta");
      if (metaEl && tag) {
        const sizeMb =
          apk && typeof apk.size === "number"
            ? `${(apk.size / (1024 * 1024)).toFixed(1).replace(".", ",")} MB`
            : "";
        const parts = [
          `Versi terbaru ${tag}`,
          sizeMb ? `Ukuran ${sizeMb}` : "",
          "Gratis tanpa iklan",
          "Sumber terbuka GPLv3",
        ].filter(Boolean);
        metaEl.textContent = parts.join(" • ");
      }
    } catch (_) {
      // Tetap gunakan tautan fallback ke GitHub Releases terbaru.
    }
  }

  hydrateLatestRelease();
})();
