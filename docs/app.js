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

  // 2. Scroll-reactive header, reading progress bar & active section nav
  const siteHeader = document.querySelector(".site-header");
  const progressBar = document.getElementById("scroll-progress");
  const navLinks = Array.from(document.querySelectorAll(".desktop-nav a[href^='#']"));
  const navTargets = navLinks
    .map((link) => {
      const id = link.getAttribute("href").slice(1);
      const section = document.getElementById(id);
      return section ? { link, section } : null;
    })
    .filter(Boolean);

  let scrollTicking = false;
  function updateScrollState() {
    scrollTicking = false;
    const y = window.scrollY || window.pageYOffset || 0;

    if (siteHeader) {
      siteHeader.classList.toggle("scrolled", y > 8);
    }

    if (progressBar) {
      const docHeight =
        document.documentElement.scrollHeight - window.innerHeight;
      const ratio = docHeight > 0 ? Math.min(1, Math.max(0, y / docHeight)) : 0;
      progressBar.style.transform = `scaleX(${ratio.toFixed(4)})`;
    }

    if (navTargets.length > 0) {
      const offsetY = y + 130;
      let activeItem = null;
      for (const item of navTargets) {
        if (item.section.offsetTop <= offsetY) {
          activeItem = item;
        }
      }
      navTargets.forEach((item) => {
        const isCurrent = item === activeItem;
        item.link.classList.toggle("is-active", isCurrent);
        if (isCurrent) {
          item.link.setAttribute("aria-current", "location");
        } else {
          item.link.removeAttribute("aria-current");
        }
      });
    }
  }

  window.addEventListener(
    "scroll",
    () => {
      if (!scrollTicking) {
        scrollTicking = true;
        window.requestAnimationFrame(updateScrollState);
      }
    },
    { passive: true }
  );
  updateScrollState();

  // 3. Smooth scroll-triggered reveal with subtle stagger (Yamako-inspired)
  const prefersReducedMotion = window.matchMedia(
    "(prefers-reduced-motion: reduce)"
  ).matches;

  if (!prefersReducedMotion && "IntersectionObserver" in window) {
    document.documentElement.classList.add("js-reveal-ready");

    const singleRevealSelectors = [
      ".hero-copy",
      ".hero-visual",
      ".section-head",
      ".tour-layout",
      ".download-box",
      ".medical-note",
    ];
    singleRevealSelectors.forEach((sel) => {
      document.querySelectorAll(sel).forEach((el) => el.classList.add("reveal"));
    });

    const staggeredGroups = [
      ".promise-grid > .promise-item",
      ".metrics-grid > .metric-card",
      ".benefit-list > .benefit-row",
      ".steps-grid > .step-card",
      ".roadmap-list > .roadmap-item",
      ".faq-list > .faq-item",
    ];
    staggeredGroups.forEach((sel) => {
      document.querySelectorAll(sel).forEach((el, idx) => {
        el.classList.add("reveal");
        el.style.setProperty("--reveal-delay", `${Math.min(idx * 65, 260)}ms`);
      });
    });

    const revealObserver = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            entry.target.classList.add("in");
            revealObserver.unobserve(entry.target);
          }
        }
      },
      { threshold: 0.1, rootMargin: "0px 0px -36px 0px" }
    );

    document.querySelectorAll(".reveal").forEach((el) => {
      revealObserver.observe(el);
    });
  }

  // 4. Accessible Screenshot Tour Tabs with smooth crossfade
  const tabs = Array.from(document.querySelectorAll('[role="tab"].tour-tab'));
  const tourImage = document.getElementById("tour-image");
  const tourTitle = document.getElementById("tour-title");
  const tourBody = document.getElementById("tour-body");
  const tourPanel = document.getElementById("panel-layar");
  let switchTimer = null;

  function applyTabContent(tab) {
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
  }

  function activateTab(tab, moveFocus) {
    const alreadySelected = tab.getAttribute("aria-selected") === "true";
    tabs.forEach((item) => {
      const selected = item === tab;
      item.setAttribute("aria-selected", String(selected));
      item.tabIndex = selected ? 0 : -1;
    });

    if (!alreadySelected && tourPanel && !prefersReducedMotion) {
      window.clearTimeout(switchTimer);
      tourPanel.classList.add("is-switching");
      switchTimer = window.setTimeout(() => {
        applyTabContent(tab);
        tourPanel.classList.remove("is-switching");
      }, 150);
    } else {
      applyTabContent(tab);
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

  // 5. Progressive enhancement: fetch latest GitHub Release APK info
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
