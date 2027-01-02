(function () {
  'use strict';

  var REPO = 'jinsu-2005/Dungeon-Mode-The-Escape-Game';
  var RELEASE_API = 'https://api.github.com/repos/' + REPO + '/releases/latest';
  var CACHE_KEY = 'dungeon_mode_latest_release_v1';
  var CACHE_TTL_MS = 10 * 60 * 1000;

  var BASE_URL = 'https://github.com/' + REPO + '/releases/download/v1.0.0/';

  var state = {
    version: 'v1.0.0',
    assets: {
      'win-setup': {
        url: BASE_URL + 'Dungeon-Mode-The-Escape-v1.0.0-Windows-Setup.exe',
        size: '61.4 MB',
        pattern: /Windows-Setup\.exe$/i
      },
      'win-portable': {
        url: BASE_URL + 'Dungeon-Mode-The-Escape-v1.0.0-Windows-Portable-x64.zip',
        size: '74.9 MB',
        pattern: /Windows-Portable.*\.zip$/i
      },
      'win-msix': {
        url: BASE_URL + 'Dungeon-Mode-The-Escape-v1.0.0-Windows-x64.msix',
        size: '77.8 MB',
        pattern: /Windows.*\.msix$/i
      },
      'android-arm64': {
        url: BASE_URL + 'Dungeon-Mode-v1.0.0-Android-ARM64-v8a.apk',
        size: '64.4 MB',
        pattern: /Android-ARM64.*\.apk$/i
      },
      'android-universal': {
        url: BASE_URL + 'Dungeon-Mode-v1.0.0-Android-Universal.apk',
        size: '88.7 MB',
        pattern: /Android-Universal\.apk$/i
      },
      'macos-dmg': {
        url: BASE_URL + 'Dungeon-Mode-The-Escape-v1.0.0-macOS-Universal.dmg',
        size: '102.2 MB',
        pattern: /macOS.*\.dmg$/i
      },
      'linux-tar': {
        url: BASE_URL + 'Dungeon-Mode-The-Escape-v1.0.0-Linux-x86_64.tar.gz',
        size: '66.9 MB',
        pattern: /Linux.*\.tar\.gz$/i
      },
      'checksums': {
        url: BASE_URL + 'SHA256SUMS.txt',
        size: '',
        pattern: /SHA256SUMS\.txt$/i
      }
    }
  };

  var OS_PRIMARY = {
    windows: { key: 'win-setup', label: 'Download for Windows', note: 'Windows Installer (.exe) · Free & Offline' },
    android: { key: 'android-arm64', label: 'Download for Android', note: 'Android 64-bit APK · Free & Offline' },
    macos: { key: 'macos-dmg', label: 'Download for macOS', note: 'Apple Silicon & Intel (.dmg) · Free & Offline' },
    linux: { key: 'linux-tar', label: 'Download for Linux', note: 'Linux x86_64 (.tar.gz) · Free & Offline' }
  };

  function detectOS() {
    var uaDataPlatform = (navigator.userAgentData && navigator.userAgentData.platform) || '';
    var ua = (uaDataPlatform + ' ' + (navigator.userAgent || '') + ' ' + (navigator.platform || '')).toLowerCase();

    if (ua.indexOf('android') !== -1) return 'android';
    if (ua.indexOf('win') !== -1) return 'windows';
    if (ua.indexOf('mac') !== -1 && ua.indexOf('iphone') === -1 && ua.indexOf('ipad') === -1) return 'macos';
    if (ua.indexOf('linux') !== -1 || ua.indexOf('x11') !== -1) return 'linux';
    return 'windows';
  }

  function formatMB(bytes) {
    if (!bytes || typeof bytes !== 'number') return '';
    return (bytes / (1024 * 1024)).toFixed(1) + ' MB';
  }

  function applyStateToDOM(detectedOS) {
    // Version tags
    document.querySelectorAll('[data-release-version]').forEach(function (el) {
      el.textContent = state.version;
    });

    // Individual asset links & sizes
    Object.keys(state.assets).forEach(function (key) {
      var asset = state.assets[key];
      document.querySelectorAll('[data-asset="' + key + '"]').forEach(function (link) {
        link.setAttribute('href', asset.url);
      });
      if (asset.size) {
        document.querySelectorAll('[data-asset-size="' + key + '"]').forEach(function (el) {
          el.textContent = asset.size;
        });
      }
    });

    // Hero primary CTA
    var primary = OS_PRIMARY[detectedOS] || OS_PRIMARY.windows;
    var heroAsset = state.assets[primary.key];
    var heroBtn = document.getElementById('hero-download-btn');
    var heroLabel = document.getElementById('hero-download-label');
    var heroSize = document.getElementById('hero-download-size');
    var heroMeta = document.getElementById('hero-os-note');

    if (heroBtn && heroAsset) {
      heroBtn.setAttribute('href', heroAsset.url);
    }
    if (heroLabel) {
      heroLabel.textContent = primary.label;
    }
    if (heroSize && heroAsset) {
      heroSize.textContent = heroAsset.size;
    }
    if (heroMeta) {
      heroMeta.textContent = primary.note;
    }

    // Highlight detected OS card
    document.querySelectorAll('.platform-card').forEach(function (card) {
      card.classList.toggle('is-detected', card.getAttribute('data-platform') === detectedOS);
    });
  }

  function ingestReleaseData(data) {
    if (!data || typeof data !== 'object') return;
    if (typeof data.tag_name === 'string' && data.tag_name.trim()) {
      state.version = data.tag_name.trim();
    }
    if (Array.isArray(data.assets)) {
      Object.keys(state.assets).forEach(function (key) {
        var entry = state.assets[key];
        var match = data.assets.find(function (a) {
          return a && typeof a.name === 'string' && entry.pattern.test(a.name);
        });
        if (match && match.browser_download_url) {
          entry.url = match.browser_download_url;
          var formatted = formatMB(match.size);
          if (formatted) entry.size = formatted;
        }
      });
    }
  }

  function syncLatestRelease(detectedOS) {
    try {
      var cachedRaw = sessionStorage.getItem(CACHE_KEY);
      if (cachedRaw) {
        var cached = JSON.parse(cachedRaw);
        if (cached && cached.ts && Date.now() - cached.ts < CACHE_TTL_MS && cached.data) {
          ingestReleaseData(cached.data);
          applyStateToDOM(detectedOS);
          return;
        }
      }
    } catch (_) {
      // Ignore storage access errors in private browsing
    }

    if (typeof fetch !== 'function') return;

    fetch(RELEASE_API, {
      headers: { Accept: 'application/vnd.github+json' }
    })
      .then(function (res) {
        if (!res.ok) throw new Error('HTTP ' + res.status);
        return res.json();
      })
      .then(function (data) {
        ingestReleaseData(data);
        applyStateToDOM(detectedOS);
        try {
          sessionStorage.setItem(CACHE_KEY, JSON.stringify({ ts: Date.now(), data: data }));
        } catch (_) {
          // Ignore storage quota errors
        }
      })
      .catch(function () {
        // Keep hardcoded v1.0.0 fallback silently
      });
  }

  /* Mobile Navigation Drawer */
  function initMobileNav() {
    var toggle = document.getElementById('nav-toggle');
    var drawer = document.getElementById('nav-mobile');
    if (!toggle || !drawer) return;

    function setOpen(open) {
      toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
      drawer.classList.toggle('is-open', open);
      drawer.setAttribute('aria-hidden', open ? 'false' : 'true');
    }

    toggle.addEventListener('click', function () {
      var isOpen = toggle.getAttribute('aria-expanded') === 'true';
      setOpen(!isOpen);
    });

    drawer.querySelectorAll('a').forEach(function (link) {
      link.addEventListener('click', function () {
        setOpen(false);
      });
    });

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && toggle.getAttribute('aria-expanded') === 'true') {
        setOpen(false);
        toggle.focus();
      }
    });

    window.addEventListener('resize', function () {
      if (window.innerWidth > 680 && toggle.getAttribute('aria-expanded') === 'true') {
        setOpen(false);
      }
    });
  }

  /* Platform Filter Tabs */
  function initPlatformTabs() {
    var tablist = document.querySelector('.platform-tabs');
    var grid = document.getElementById('platform-grid');
    if (!tablist || !grid) return;

    var tabs = Array.prototype.slice.call(tablist.querySelectorAll('[role="tab"]'));
    var cards = Array.prototype.slice.call(grid.querySelectorAll('.platform-card'));

    function selectPlatform(platform) {
      tabs.forEach(function (tab) {
        var active = tab.getAttribute('data-filter') === platform;
        tab.setAttribute('aria-selected', active ? 'true' : 'false');
        tab.tabIndex = active ? 0 : -1;
      });

      var isAll = platform === 'all';
      grid.classList.toggle('is-filtered', !isAll);

      cards.forEach(function (card) {
        var match = isAll || card.getAttribute('data-platform') === platform;
        card.hidden = !match;
      });
    }

    tabs.forEach(function (tab, idx) {
      tab.addEventListener('click', function () {
        selectPlatform(tab.getAttribute('data-filter'));
      });

      tab.addEventListener('keydown', function (e) {
        var next = null;
        if (e.key === 'ArrowRight') next = (idx + 1) % tabs.length;
        else if (e.key === 'ArrowLeft') next = (idx - 1 + tabs.length) % tabs.length;
        else if (e.key === 'Home') next = 0;
        else if (e.key === 'End') next = tabs.length - 1;

        if (next !== null) {
          e.preventDefault();
          tabs[next].focus();
          selectPlatform(tabs[next].getAttribute('data-filter'));
        }
      });
    });
  }

  /* Accessible Gallery Lightbox */
  function initLightbox() {
    var lightbox = document.getElementById('lightbox');
    if (!lightbox) return;

    var triggers = Array.prototype.slice.call(document.querySelectorAll('[data-lightbox-index]'));
    if (!triggers.length) return;

    var imgEl = document.getElementById('lightbox-img');
    var titleEl = document.getElementById('lightbox-title');
    var counterEl = document.getElementById('lightbox-counter');
    var closeBtn = document.getElementById('lightbox-close');
    var prevBtn = document.getElementById('lightbox-prev');
    var nextBtn = document.getElementById('lightbox-next');

    var slides = triggers.map(function (btn) {
      var img = btn.querySelector('img');
      return {
        src: btn.getAttribute('data-src') || (img ? img.getAttribute('src') : ''),
        fallback: img ? img.getAttribute('data-fallback') : '',
        alt: img ? img.getAttribute('alt') : '',
        title: btn.getAttribute('data-title') || ''
      };
    });

    var currentIndex = 0;
    var lastFocused = null;
    var touchStartX = 0;

    function renderSlide(index) {
      currentIndex = (index + slides.length) % slides.length;
      var slide = slides[currentIndex];
      imgEl.src = slide.src;
      imgEl.alt = slide.alt || slide.title;
      imgEl.onerror = function () {
        if (slide.fallback && imgEl.src.indexOf(slide.fallback) === -1) {
          imgEl.src = slide.fallback;
        }
      };
      titleEl.textContent = slide.title;
      counterEl.textContent = (currentIndex + 1) + ' / ' + slides.length;
    }

    function open(index, triggerEl) {
      lastFocused = triggerEl || document.activeElement;
      renderSlide(index);
      lightbox.classList.add('is-open');
      lightbox.setAttribute('aria-hidden', 'false');
      document.body.style.overflow = 'hidden';
      closeBtn.focus();
    }

    function close() {
      lightbox.classList.remove('is-open');
      lightbox.setAttribute('aria-hidden', 'true');
      document.body.style.overflow = '';
      if (lastFocused && typeof lastFocused.focus === 'function') {
        lastFocused.focus();
      }
    }

    triggers.forEach(function (btn, i) {
      btn.addEventListener('click', function () {
        open(i, btn);
      });
    });

    closeBtn.addEventListener('click', close);
    prevBtn.addEventListener('click', function () { renderSlide(currentIndex - 1); });
    nextBtn.addEventListener('click', function () { renderSlide(currentIndex + 1); });

    lightbox.addEventListener('click', function (e) {
      if (e.target === lightbox) close();
    });

    document.addEventListener('keydown', function (e) {
      if (!lightbox.classList.contains('is-open')) return;
      if (e.key === 'Escape') {
        e.preventDefault();
        close();
      } else if (e.key === 'ArrowLeft') {
        e.preventDefault();
        renderSlide(currentIndex - 1);
      } else if (e.key === 'ArrowRight') {
        e.preventDefault();
        renderSlide(currentIndex + 1);
      } else if (e.key === 'Tab') {
        var focusables = [closeBtn, prevBtn, nextBtn];
        var first = focusables[0];
        var last = focusables[focusables.length - 1];
        if (e.shiftKey && document.activeElement === first) {
          e.preventDefault();
          last.focus();
        } else if (!e.shiftKey && document.activeElement === last) {
          e.preventDefault();
          first.focus();
        }
      }
    });

    lightbox.addEventListener('touchstart', function (e) {
      if (e.touches && e.touches.length === 1) {
        touchStartX = e.touches[0].clientX;
      }
    }, { passive: true });

    lightbox.addEventListener('touchend', function (e) {
      if (!touchStartX || !e.changedTouches || !e.changedTouches.length) return;
      var dx = e.changedTouches[0].clientX - touchStartX;
      touchStartX = 0;
      if (Math.abs(dx) > 48) {
        renderSlide(dx > 0 ? currentIndex - 1 : currentIndex + 1);
      }
    }, { passive: true });
  }

  /* Graceful image fallback if a key art file is temporarily unavailable */
  function initImageFallbacks() {
    document.querySelectorAll('img[data-fallback]').forEach(function (img) {
      var fallback = img.getAttribute('data-fallback');
      if (!fallback) return;
      function applyFallback() {
        if (img.getAttribute('src') !== fallback) {
          img.setAttribute('src', fallback);
        }
      }
      img.addEventListener('error', applyFallback, { once: true });
      if (img.complete && img.naturalWidth === 0) {
        applyFallback();
      }
    });
  }

  document.addEventListener('DOMContentLoaded', function () {
    var detectedOS = detectOS();
    initImageFallbacks();
    applyStateToDOM(detectedOS);
    syncLatestRelease(detectedOS);
    initMobileNav();
    initPlatformTabs();
    initLightbox();
  });
})();
