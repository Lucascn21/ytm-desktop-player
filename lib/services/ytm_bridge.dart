class YTMBridge {
  static const String injectionScript = '''
(function() {
  if (window.top !== window.self) return;
  if (location.origin !== 'https://music.youtube.com') return;
  // 1. Limpieza instantánea de banners y popups molestos
  try {
    let style = document.getElementById('ytm-custom-styles');
    if (!style) {
      style = document.createElement('style');
      style.id = 'ytm-custom-styles';
      style.textContent = `
        ytmusic-mealbar-promo-renderer,
        .ytp-ad-module,
        .ytmusic-popup-container ytmusic-mealbar-promo-renderer,
        #offer-module,
        ytmusic-guide-entry-renderer[is-upgrade-button] {
          display: none !important;
        }
        /* Desplaza los botones del header de YTM para dejar libre el espacio de la píldora */
        ytmusic-nav-bar #right-content,
        .ytmusic-nav-bar #right-content {
          margin-right: 185px !important;
          transition: margin 0.2s ease;
        }
      `;
      document.head.appendChild(style);
    }
  } catch(e) {}

  if (window.__ytmBridgeActive) return;
  window.__ytmBridgeActive = true;

  let lastTrackSig = '';

  function getTrackInfo() {
    let title = '';
    let artist = '';
    let album = '';
    let coverUrl = '';

    // A. Prioridad 1: navigator.mediaSession (Metadata oficial de YTM)
    if (navigator.mediaSession && navigator.mediaSession.metadata) {
      const meta = navigator.mediaSession.metadata;
      title = meta.title || '';
      artist = meta.artist || '';
      album = meta.album || '';
      if (meta.artwork && meta.artwork.length > 0) {
        coverUrl = meta.artwork[meta.artwork.length - 1].src || '';
      }
    }

    // B. Fallback: elementos DOM del reproductor inferior de YTM
    if (!title) {
      const tEl = document.querySelector('ytmusic-player-bar .title') || document.querySelector('.title.ytmusic-player-bar');
      if (tEl) title = tEl.textContent.trim();
    }
    if (!artist) {
      const bEl = document.querySelector('ytmusic-player-bar .byline a') || document.querySelector('ytmusic-player-bar .byline');
      if (bEl) artist = bEl.textContent.trim();
    }
    if (!coverUrl) {
      const img = document.querySelector('ytmusic-player-bar .image img') || document.querySelector('ytmusic-player-bar img');
      if (img && img.src) coverUrl = img.src;
    }

    let duration = 0;
    let position = 0;

    const video = document.querySelector('ytmusic-player video, #player video') || document.querySelector('video');
    if (video && isFinite(video.currentTime) && isFinite(video.duration) && video.duration > 0) {
      // Use the HTML5 video clock directly to avoid .time-info rounding jitter and redundant DOM parsing.
      position = video.currentTime;
      duration = video.duration;
    } else {
      const timeInfoEl = document.querySelector('ytmusic-player-bar .time-info') || document.querySelector('.time-info');
      if (timeInfoEl && timeInfoEl.textContent) {
        const parts = timeInfoEl.textContent.trim().split('/');
        if (parts.length === 2) {
          function parseSecs(str) {
            const s = str.trim().split(':').map(Number);
            if (s.length === 2 && !isNaN(s[0]) && !isNaN(s[1])) return (s[0] * 60) + s[1];
            if (s.length === 3 && !isNaN(s[0]) && !isNaN(s[1]) && !isNaN(s[2])) return (s[0] * 3600) + (s[1] * 60) + s[2];
            return 0;
          }
          position = parseSecs(parts[0]);
          duration = parseSecs(parts[1]);
        }
      }
      if (video && isFinite(video.currentTime) && !position) {
        position = video.currentTime;
      }
      if (!duration && video && isFinite(video.duration)) {
        duration = video.duration;
      }
    }

    // Detección estricta y fiable de reproducción
    let isPlaying = false;
    const ppBtn = document.querySelector('ytmusic-player-bar #play-pause-button')
               || document.querySelector('#play-pause-button');
    if (ppBtn) {
      const label = (ppBtn.getAttribute('aria-label') || ppBtn.getAttribute('title') || '').toLowerCase();
      if (label.includes('paus') || label.includes('pause')) {
        isPlaying = true;
      } else if (label.includes('play') || label.includes('reproduc')) {
        isPlaying = false;
      }
    }

    if (!isPlaying && navigator.mediaSession && navigator.mediaSession.playbackState) {
      if (navigator.mediaSession.playbackState === 'playing') isPlaying = true;
      else if (navigator.mediaSession.playbackState === 'paused') isPlaying = false;
    }

    if (!isPlaying && ppBtn == null && video) {
      isPlaying = (!video.paused && !video.ended && video.currentTime > 0);
    }

    // C. Estado de Like / Dislike
    let likeStatus = 'INDIFFERENT';
    const likeRenderer = document.querySelector('ytmusic-player-bar ytmusic-like-button-renderer')
                      || document.querySelector('ytmusic-like-button-renderer');
    if (likeRenderer) {
      likeStatus = likeRenderer.getAttribute('like-status') || 'INDIFFERENT';
    }

    // D. Estado de Shuffle (Aleatorio)
    let isShuffle = false;
    const shuffleBtn = document.querySelector('ytmusic-player-bar .shuffle') || document.querySelector('.shuffle');
    if (shuffleBtn) {
      isShuffle = shuffleBtn.getAttribute('aria-pressed') === 'true';
    }

    // E. Estado de Repeat (Repetir)
    let repeatMode = 'NONE';
    const repeatBtn = document.querySelector('ytmusic-player-bar .repeat') || document.querySelector('.repeat');
    if (repeatBtn) {
      const pressed = repeatBtn.getAttribute('aria-pressed');
      const label = (repeatBtn.getAttribute('aria-label') || '').toLowerCase();
      if (label.includes('one') || label.includes('una') || label.includes('1')) {
        repeatMode = 'ONE';
      } else if (pressed === 'true') {
        repeatMode = 'ALL';
      }
    }

    // F. Estado de Volumen / Mute
    const volume = (video && typeof video.volume === 'number' && isFinite(video.volume))
      ? Math.max(0, Math.min(1, video.volume))
      : 1;
    const isMuted = video ? Boolean(video.muted) : false;

    // G. Track URL (for Discord "Listen on YouTube Music" button)
    let trackUrl = '';
    try {
      const m = (location.search || '').match(/[?&]v=([A-Za-z0-9_-]{11})/);
      if (m && m[1]) {
        trackUrl = 'https://music.youtube.com/watch?v=' + m[1];
      }
    } catch (e) {}

    return {
      title: title,
      artist: artist,
      album: album,
      coverUrl: coverUrl,
      trackUrl: trackUrl,
      duration: duration,
      position: position,
      isPlaying: isPlaying,
      likeStatus: likeStatus,
      isShuffle: isShuffle,
      repeatMode: repeatMode,
      volume: volume,
      isMuted: isMuted
    };
  }

  function postToFlutter(type, data) {
    try {
      const payload = JSON.stringify({ type: type, data: data });
      // 1. Windows Edge WebView2
      if (window.chrome && window.chrome.webview && window.chrome.webview.postMessage) {
        window.chrome.webview.postMessage(payload);
      }
      // 2. Android / iOS WebView JavaScriptChannel
      if (window.FlutterBridge && window.FlutterBridge.postMessage) {
        window.FlutterBridge.postMessage(payload);
      }
    } catch (e) {}
  }

  let lastStateSig = '';
  let lastTickSentMs = 0;

  function checkAndNotify(force) {
    const info = getTrackInfo();
    if (!info.title) return;

    const sig = info.title + '|' + info.artist;
    if (sig !== lastTrackSig) {
      lastTrackSig = sig;
      lastStateSig = sig + '|' + info.isPlaying + '|' + info.likeStatus + '|' + info.isShuffle + '|' + info.repeatMode + '|' + info.volume + '|' + info.isMuted + '|' + Math.round(info.position * 4);
      lastTickSentMs = Date.now();
      postToFlutter('track_change', info);
      return;
    }

    const stateSig = sig + '|' + info.isPlaying + '|' + info.likeStatus + '|' + info.isShuffle + '|' + info.repeatMode + '|' + info.volume + '|' + info.isMuted + '|' + Math.round(info.position * 4);
    if (!force && !info.isPlaying && stateSig === lastStateSig) return;
    if (!force && stateSig === lastStateSig && (Date.now() - lastTickSentMs) < 250) return;

    lastStateSig = stateSig;
    lastTickSentMs = Date.now();
    postToFlutter('playback_tick', info);
  }

  // 2. Eventos nativos del elemento de video HTML5 (Cero lag de reacción)
  function attachNativeVideoListeners() {
    const video = document.querySelector('video');
    if (video && !video.__ytmListenersAttached) {
      video.__ytmListenersAttached = true;
      video.addEventListener('play', function() { checkAndNotify(true); });
      video.addEventListener('pause', function() { checkAndNotify(true); });
      video.addEventListener('ended', function() { checkAndNotify(true); });
      video.addEventListener('seeked', function() { checkAndNotify(true); });
      video.addEventListener('volumechange', function() { checkAndNotify(true); });
      video.addEventListener('timeupdate', function() { checkAndNotify(false); });
    }
  }

  // Auto-confirm YouTube Music idle prompt ("Continue watching?" / "Still listening?")
  function autoConfirmIdlePrompt() {
    try {
      const btn = document.querySelector('ytmusic-you-there-renderer tp-yt-paper-button')
               || document.querySelector('ytmusic-you-there-renderer button')
               || document.querySelector('tp-yt-paper-dialog ytmusic-you-there-renderer #button');
      if (btn && btn.offsetParent !== null) {
        btn.click();
      }
    } catch (e) {}
  }

  // Polling ligero (cada 600ms) para detectar cambios de tema en listas
  setInterval(function() {
    autoConfirmIdlePrompt();
    attachNativeVideoListeners();
    checkAndNotify(false);
  }, 600);

  // Atajo global de barra espaciadora para Play/Pause cuando WebView2 tiene foco
  if (!window.__ytmSpaceHooked) {
    window.__ytmSpaceHooked = true;
    document.addEventListener('keydown', function(e) {
      if ((e.code !== 'Space' && e.key !== ' ') || e.ctrlKey || e.altKey || e.metaKey || e.shiftKey) return;
      if (e.repeat) { e.preventDefault(); return; }
      const el = e.target;
      if (el) {
        const tag = (el.tagName || '').toUpperCase();
        if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || el.isContentEditable) return;
        if (el.closest && el.closest('ytmusic-search-box, [role="textbox"], [role="searchbox"], [contenteditable="true"]')) return;
      }
      e.preventDefault();
      e.stopImmediatePropagation();
      const btn = document.querySelector('#play-pause-button') || document.querySelector('.play-pause-button');
      if (btn) btn.click();
      else {
        const v = document.querySelector('video');
        if (v) v.paused ? v.play() : v.pause();
      }
    }, true);
  }

  // Aislamiento de scroll bajo el cursor real (webview_windows envía wheel con point=(0,0))
  if (!window.__ytmSidebarWheelHooked) {
    window.__ytmSidebarWheelHooked = true;
    window.__ytmMouseX = -1;
    window.__ytmMouseY = -1;
    let cachedScroller = null;
    let cachedAtX = -9999;
    let cachedAtY = -9999;

    window.addEventListener('pointermove', function(ev) {
      window.__ytmMouseX = ev.clientX;
      window.__ytmMouseY = ev.clientY;
    }, { passive: true, capture: true });

    window.addEventListener('wheel', function(e) {
      if (e.ctrlKey || e.metaKey || e.deltaY === 0) return;
      const mx = window.__ytmMouseX >= 0 ? window.__ytmMouseX : e.clientX;
      const my = window.__ytmMouseY >= 0 ? window.__ytmMouseY : e.clientY;
      if (mx < 0 || my < 0 || !document.elementsFromPoint) return;

      let scroller = null;
      if (cachedScroller && cachedScroller.isConnected && cachedAtX === mx && cachedAtY === my) {
        scroller = cachedScroller;
      } else {
        const els = document.elementsFromPoint(mx, my);
        for (let i = 0; i < els.length; i++) {
          const node = els[i];
          if (!node || node.nodeType !== 1) continue;
          const tag = (node.tagName || '').toUpperCase();
          if (tag === 'HTML' || tag === 'BODY') continue;
          if (node.scrollHeight > node.clientHeight + 1) {
            const ov = getComputedStyle(node).overflowY;
            if (ov === 'auto' || ov === 'scroll' || ov === 'overlay') {
              scroller = node;
              break;
            }
          }
        }
        cachedScroller = scroller;
        cachedAtX = mx;
        cachedAtY = my;
      }
      if (!scroller) return;

      let dy = e.deltaY;
      if (e.deltaMode === 1) dy *= 40;
      else if (e.deltaMode === 2) dy *= scroller.clientHeight;
      scroller.scrollTop += dy;
      e.preventDefault();
      e.stopImmediatePropagation();
    }, { passive: false, capture: true });
  }

  attachNativeVideoListeners();

})();
''';

  static const String togglePlayPauseScript = '''
(function() {
  const btn = document.querySelector('#play-pause-button') || document.querySelector('.play-pause-button');
  if (btn) btn.click();
  else {
    const v = document.querySelector('video');
    if (v) v.paused ? v.play() : v.pause();
  }
})();
''';

  static const String nextTrackScript = '''
(function() {
  const btn = document.querySelector('.next-button') || document.querySelector('#next-button');
  if (btn) btn.click();
})();
''';

  static const String previousTrackScript = '''
(function() {
  const btn = document.querySelector('.previous-button') || document.querySelector('#previous-button');
  if (btn) btn.click();
})();
''';

  static const String toggleLikeScript = '''
(function() {
  const btn = document.querySelector('ytmusic-player-bar ytmusic-like-button-renderer #button-shape-like button')
           || document.querySelector('ytmusic-like-button-renderer #button-shape-like button')
           || document.querySelector('#like-button-renderer #button-shape-like button')
           || document.querySelector('ytmusic-player-bar [aria-label*="gusta"], ytmusic-player-bar [aria-label*="Like"]');
  if (btn) btn.click();
})();
''';

  static const String toggleDislikeScript = '''
(function() {
  const btn = document.querySelector('ytmusic-player-bar ytmusic-like-button-renderer #button-shape-dislike button')
           || document.querySelector('ytmusic-like-button-renderer #button-shape-dislike button')
           || document.querySelector('#like-button-renderer #button-shape-dislike button')
           || document.querySelector('ytmusic-player-bar [aria-label*="No me gusta"], ytmusic-player-bar [aria-label*="Dislike"]');
  if (btn) btn.click();
})();
''';

  static const String toggleShuffleScript = '''
(function() {
  const btn = document.querySelector('ytmusic-player-bar .shuffle')
           || document.querySelector('.shuffle')
           || document.querySelector('ytmusic-player-bar [aria-label*="Aleatorio"], ytmusic-player-bar [aria-label*="Shuffle"]');
  if (btn) btn.click();
})();
''';

  static const String toggleRepeatScript = '''
(function() {
  const btn = document.querySelector('ytmusic-player-bar .repeat')
           || document.querySelector('.repeat')
           || document.querySelector('ytmusic-player-bar [aria-label*="Repetir"], ytmusic-player-bar [aria-label*="Repeat"]');
  if (btn) btn.click();
})();
''';

  static const String setVideoVisibleScript = '''
(function(visible) {
  const video = document.querySelector('video');
  if (video) {
    video.style.opacity = visible ? '1' : '0.001';
  }
})
''';

  static String setVolumeScript(double volume) {
    final clamped = volume.isFinite ? volume.clamp(0.0, 1.0) : 1.0;
    final sliderValue = (clamped * 100).round();
    return '''
(function() {
  const vol = $clamped;
  const v = document.querySelector('video');
  if (v) {
    v.volume = vol;
    if (vol > 0 && v.muted) v.muted = false;
  }
  const slider = document.querySelector('ytmusic-player-bar #volume-slider')
              || document.querySelector('#volume-slider');
  if (slider) {
    slider.value = $sliderValue;
    slider.dispatchEvent(new Event('input', { bubbles: true }));
    slider.dispatchEvent(new Event('change', { bubbles: true }));
  }
})();
''';
  }

  static const String toggleMuteScript = '''
(function() {
  const btn = document.querySelector('ytmusic-player-bar .volume')
           || document.querySelector('ytmusic-player-bar button[aria-label*="Mute"]')
           || document.querySelector('ytmusic-player-bar button[aria-label*="Unmute"]')
           || document.querySelector('ytmusic-player-bar button[aria-label*="Silenciar"]');
  if (btn) {
    btn.click();
    return;
  }
  const v = document.querySelector('video');
  if (v) v.muted = !v.muted;
})();
''';
}
