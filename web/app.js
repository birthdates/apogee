(() => {
  const canvas = document.getElementById("game");
  const ctx = canvas.getContext("2d");

  const hudSector = document.getElementById("hud-sector");
  const hudTargets = document.getElementById("hud-targets");
  const hudShots = document.getElementById("hud-shots");
  const hudScore = document.getElementById("hud-score");

  const rngAngle = document.getElementById("rng-angle");
  const rngPower = document.getElementById("rng-power");
  const lblAngle = document.getElementById("lbl-angle");
  const lblPower = document.getElementById("lbl-power");

  const overlay = document.getElementById("overlay");
  const modalShots = document.getElementById("modal-shots");
  const modalScore = document.getElementById("modal-score");
  const modalTotal = document.getElementById("modal-total");
  const sandboxBar = document.getElementById("sandbox-bar");

  let wasm = null;
  let audioEnabled = true;
  let audioCtx = null;
  let sandboxMode = false;
  let sandboxKind = 0;
  let currentSector = 0;
  let procSeed = 1337;
  let lastEventSeq = 0;
  let shake = 0;
  let isDragging = false;
  const particles = [];

  // Deterministic starfield backdrop
  const stars = Array.from({ length: 140 }, (_, i) => {
    const s = Math.sin(i * 12.9898) * 43758.5453;
    const t = Math.sin(i * 78.233) * 43758.5453;
    return {
      x: (s - Math.floor(s)) * 1280,
      y: (t - Math.floor(t)) * 720,
      r: (i % 5 === 0 ? 1.8 : 0.9),
      a: 0.25 + (i % 7) * 0.09,
    };
  });

  function playTone(freq, duration = 0.14, type = "sine", gain = 0.06) {
    if (!audioEnabled) return;
    try {
      if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
      const osc = audioCtx.createOscillator();
      const g = audioCtx.createGain();
      osc.type = type;
      osc.frequency.setValueAtTime(freq, audioCtx.currentTime);
      g.gain.setValueAtTime(gain, audioCtx.currentTime);
      g.gain.exponentialRampToValueAtTime(0.0001, audioCtx.currentTime + duration);
      osc.connect(g);
      g.connect(audioCtx.destination);
      osc.start();
      osc.stop(audioCtx.currentTime + duration);
    } catch (_) {}
  }

  function spawnBurst(x, y, color, count = 24) {
    for (let i = 0; i < count; i++) {
      const a = (Math.PI * 2 * i) / count + Math.random() * 0.35;
      const spd = 60 + Math.random() * 210;
      particles.push({
        x, y,
        vx: Math.cos(a) * spd,
        vy: Math.sin(a) * spd,
        life: 0.45 + Math.random() * 0.35,
        maxLife: 0.8,
        color,
        r: 2 + Math.random() * 2.5,
      });
    }
  }

  function syncSliders() {
    if (!wasm) return;
    const angle = wasm.apogee_get_aim_angle();
    const power = wasm.apogee_get_aim_power();
    rngAngle.value = angle.toFixed(2);
    rngPower.value = Math.round(power);
    lblAngle.textContent = `${Math.round((angle * 180) / Math.PI)}°`;
    lblPower.textContent = `${Math.round(power)}`;
  }

  function syncHUD() {
    if (!wasm) return;
    hudSector.textContent = wasm.apogee_get_level_id();
    hudTargets.textContent = wasm.apogee_get_targets_left();
    hudShots.textContent = `${wasm.apogee_get_shots()} / ${wasm.apogee_get_par_shots()}`;
    hudScore.textContent = wasm.apogee_get_total_score();

    const seq = wasm.apogee_get_event_seq();
    if (seq !== lastEventSeq) {
      lastEventSeq = seq;
      const ev = wasm.apogee_get_last_event();
      const px = wasm.apogee_get_proj_x();
      const py = wasm.apogee_get_proj_y();
      if (ev === 1) {
        playTone(280, 0.16, "triangle", 0.07);
        spawnBurst(wasm.apogee_get_launcher_x(), wasm.apogee_get_launcher_y(), "#4dd0ff", 14);
      } else if (ev === 2) {
        playTone(620, 0.22, "sine", 0.09);
        shake = 10;
        spawnBurst(px, py, "#3de5a8", 32);
      } else if (ev === 3) {
        playTone(110, 0.24, "sawtooth", 0.06);
        shake = 12;
        spawnBurst(px, py, "#ff5c7c", 28);
      } else if (ev === 4) {
        playTone(520, 0.14, "square", 0.05);
        spawnBurst(px, py, "#ffb454", 18);
      } else if (ev === 5) {
        playTone(760, 0.35, "sine", 0.1);
        shake = 8;
        spawnBurst(px, py, "#3de5a8", 48);
        modalShots.textContent = wasm.apogee_get_shots();
        modalScore.textContent = wasm.apogee_get_score();
        modalTotal.textContent = wasm.apogee_get_total_score();
        overlay.classList.remove("hidden");
      }
    }
  }

  function loadSector(idx) {
    currentSector = ((idx % 6) + 6) % 6;
    overlay.classList.add("hidden");
    wasm.apogee_load_campaign(currentSector);
    document.querySelectorAll(".sec-btn").forEach((b) => {
      b.classList.toggle("active", Number(b.dataset.sec) === currentSector);
    });
    syncSliders();
    syncHUD();
  }

  function toCanvasCoords(clientX, clientY) {
    const rect = canvas.getBoundingClientRect();
    const scaleX = canvas.width / rect.width;
    const scaleY = canvas.height / rect.height;
    return {
      x: (clientX - rect.left) * scaleX,
      y: (clientY - rect.top) * scaleY,
    };
  }

  function updateAimFromPoint(pt) {
    const lx = wasm.apogee_get_launcher_x();
    const ly = wasm.apogee_get_launcher_y();
    const dx = pt.x - lx;
    const dy = pt.y - ly;
    const angle = Math.atan2(dy, dx);
    const power = Math.min(880, Math.max(180, Math.hypot(dx, dy) * 2.2));
    wasm.apogee_set_aim(angle, power);
    syncSliders();
  }

  canvas.addEventListener("pointerdown", (e) => {
    if (!wasm) return;
    const pt = toCanvasCoords(e.clientX, e.clientY);
    if (sandboxMode) {
      wasm.apogee_add_body(pt.x, pt.y, sandboxKind);
      spawnBurst(pt.x, pt.y, "#4dd0ff", 12);
      playTone(440, 0.08, "sine", 0.04);
      syncHUD();
      return;
    }
    isDragging = true;
    updateAimFromPoint(pt);
  });

  canvas.addEventListener("pointermove", (e) => {
    if (!isDragging || !wasm || sandboxMode) return;
    updateAimFromPoint(toCanvasCoords(e.clientX, e.clientY));
  });

  window.addEventListener("pointerup", () => { isDragging = false; });

  rngAngle.addEventListener("input", () => {
    if (!wasm) return;
    wasm.apogee_set_aim(parseFloat(rngAngle.value), parseFloat(rngPower.value));
    syncSliders();
  });

  rngPower.addEventListener("input", () => {
    if (!wasm) return;
    wasm.apogee_set_aim(parseFloat(rngAngle.value), parseFloat(rngPower.value));
    syncSliders();
  });

  document.getElementById("btn-fire").addEventListener("click", () => wasm && wasm.apogee_fire());
  document.getElementById("btn-reset").addEventListener("click", () => loadSector(currentSector));
  document.getElementById("btn-next").addEventListener("click", () => loadSector(currentSector + 1));
  document.getElementById("modal-replay").addEventListener("click", () => loadSector(currentSector));
  document.getElementById("modal-next").addEventListener("click", () => loadSector(currentSector + 1));

  document.getElementById("btn-hint").addEventListener("click", () => {
    if (!wasm) return;
    wasm.apogee_auto_aim();
    syncSliders();
    playTone(540, 0.1, "sine", 0.04);
  });

  document.getElementById("btn-sound").addEventListener("click", (e) => {
    audioEnabled = !audioEnabled;
    e.currentTarget.textContent = audioEnabled ? "AUDIO ON" : "AUDIO OFF";
  });

  document.getElementById("btn-sandbox").addEventListener("click", (e) => {
    sandboxMode = !sandboxMode;
    e.currentTarget.classList.toggle("active", sandboxMode);
    sandboxBar.classList.toggle("hidden", !sandboxMode);
  });

  document.querySelectorAll(".sb-btn").forEach((b) => {
    b.addEventListener("click", () => {
      sandboxKind = Number(b.dataset.kind);
      document.querySelectorAll(".sb-btn").forEach((x) => x.classList.remove("active"));
      b.classList.add("active");
    });
  });

  document.querySelectorAll(".sec-btn[data-sec]").forEach((b) => {
    b.addEventListener("click", () => loadSector(Number(b.dataset.sec)));
  });

  document.getElementById("btn-proc").addEventListener("click", () => {
    procSeed = (procSeed * 1664525 + 1013904223) >>> 0;
    overlay.classList.add("hidden");
    wasm.apogee_load_procedural(procSeed);
    document.querySelectorAll(".sec-btn").forEach((x) => x.classList.remove("active"));
    document.getElementById("btn-proc").classList.add("active");
    syncSliders();
    syncHUD();
  });

  window.addEventListener("keydown", (e) => {
    if (!wasm) return;
    if (e.code === "Space") {
      e.preventDefault();
      wasm.apogee_fire();
    } else if (e.code === "KeyR") {
      loadSector(currentSector);
    } else if (e.code === "KeyH") {
      wasm.apogee_auto_aim();
      syncSliders();
    }
  });

  function render(dt) {
    ctx.save();
    if (shake > 0.2) {
      ctx.translate((Math.random() - 0.5) * shake, (Math.random() - 0.5) * shake);
      shake *= 0.88;
    }

    // Background space gradient
    const bg = ctx.createRadialGradient(640, 360, 40, 640, 360, 820);
    bg.addColorStop(0, "#0b1428");
    bg.addColorStop(1, "#050911");
    ctx.fillStyle = bg;
    ctx.fillRect(0, 0, 1280, 720);

    // Subtle tactical grid
    ctx.strokeStyle = "rgba(80, 130, 220, 0.055)";
    ctx.lineWidth = 1;
    for (let x = 0; x < 1280; x += 64) {
      ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, 720); ctx.stroke();
    }
    for (let y = 0; y < 720; y += 64) {
      ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(1280, y); ctx.stroke();
    }

    // Stars
    for (const s of stars) {
      ctx.fillStyle = `rgba(210, 230, 255, ${s.a})`;
      ctx.beginPath();
      ctx.arc(s.x, s.y, s.r, 0, Math.PI * 2);
      ctx.fill();
    }

    const bodyCount = wasm.apogee_get_body_count();

    // Gravity well rings
    for (let i = 0; i < bodyCount; i++) {
      if (!wasm.apogee_get_body_active(i)) continue;
      const bx = wasm.apogee_get_body_x(i);
      const by = wasm.apogee_get_body_y(i);
      const br = wasm.apogee_get_body_radius(i);
      const kind = wasm.apogee_get_body_kind(i);
      if (kind === 4) continue;

      const glowColor = kind === 1 ? "rgba(255, 190, 80, 0.16)"
        : kind === 2 ? "rgba(155, 95, 255, 0.22)"
        : kind === 3 ? "rgba(255, 180, 84, 0.14)"
        : "rgba(77, 160, 255, 0.14)";

      for (let ring = 1; ring <= 3; ring++) {
        ctx.strokeStyle = glowColor;
        ctx.lineWidth = 1;
        ctx.setLineDash(ring === 2 ? [4, 6] : []);
        ctx.beginPath();
        ctx.arc(bx, by, br + ring * 26, 0, Math.PI * 2);
        ctx.stroke();
      }
      ctx.setLineDash([]);
    }

    // Predicted trajectory
    const pLen = wasm.apogee_get_predict_len();
    if (pLen > 1) {
      for (let i = 0; i < pLen; i++) {
        const px = wasm.apogee_get_predict_x(i);
        const py = wasm.apogee_get_predict_y(i);
        const alpha = 0.72 * (1 - i / pLen);
        ctx.fillStyle = `rgba(77, 208, 255, ${alpha.toFixed(3)})`;
        ctx.beginPath();
        ctx.arc(px, py, i % 3 === 0 ? 2.5 : 1.5, 0, Math.PI * 2);
        ctx.fill();
      }
    }

    // Projectile trail
    const tLen = wasm.apogee_get_trail_len();
    if (tLen > 1) {
      ctx.lineWidth = 2.6;
      for (let i = 1; i < tLen; i++) {
        const a = i / tLen;
        ctx.strokeStyle = `rgba(77, 220, 255, ${(a * 0.9).toFixed(3)})`;
        ctx.beginPath();
        ctx.moveTo(wasm.apogee_get_trail_x(i - 1), wasm.apogee_get_trail_y(i - 1));
        ctx.lineTo(wasm.apogee_get_trail_x(i), wasm.apogee_get_trail_y(i));
        ctx.stroke();
      }
    }

    // Draw bodies
    const now = performance.now() * 0.001;
    for (let i = 0; i < bodyCount; i++) {
      if (!wasm.apogee_get_body_active(i)) continue;
      const bx = wasm.apogee_get_body_x(i);
      const by = wasm.apogee_get_body_y(i);
      const br = wasm.apogee_get_body_radius(i);
      const kind = wasm.apogee_get_body_kind(i);

      if (kind === 0) {
        const g = ctx.createRadialGradient(bx - br * 0.3, by - br * 0.3, br * 0.1, bx, by, br);
        g.addColorStop(0, "#75baff");
        g.addColorStop(0.55, "#2d5ca8");
        g.addColorStop(1, "#102347");
        ctx.fillStyle = g;
        ctx.beginPath(); ctx.arc(bx, by, br, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = "rgba(130, 195, 255, 0.55)";
        ctx.lineWidth = 1.5; ctx.stroke();
      } else if (kind === 1) {
        const corona = ctx.createRadialGradient(bx, by, br * 0.4, bx, by, br * 2.1);
        corona.addColorStop(0, "rgba(255, 220, 120, 0.95)");
        corona.addColorStop(0.45, "rgba(255, 140, 40, 0.45)");
        corona.addColorStop(1, "rgba(255, 100, 20, 0)");
        ctx.fillStyle = corona;
        ctx.beginPath(); ctx.arc(bx, by, br * 2.1, 0, Math.PI * 2); ctx.fill();

        const g = ctx.createRadialGradient(bx - br * 0.2, by - br * 0.2, br * 0.1, bx, by, br);
        g.addColorStop(0, "#fff5c8");
        g.addColorStop(0.65, "#ffae36");
        g.addColorStop(1, "#d95b16");
        ctx.fillStyle = g;
        ctx.beginPath(); ctx.arc(bx, by, br, 0, Math.PI * 2); ctx.fill();
      } else if (kind === 2) {
        ctx.strokeStyle = "rgba(180, 120, 255, 0.7)";
        ctx.lineWidth = 3;
        ctx.beginPath(); ctx.arc(bx, by, br + 6 + Math.sin(now * 4) * 1.5, 0, Math.PI * 2); ctx.stroke();
        ctx.fillStyle = "#03040a";
        ctx.beginPath(); ctx.arc(bx, by, br, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = "#a86bff";
        ctx.lineWidth = 1.5; ctx.stroke();
      } else if (kind === 3) {
        ctx.fillStyle = "rgba(255, 180, 84, 0.2)";
        ctx.beginPath(); ctx.arc(bx, by, br + 7, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "#ffb454";
        ctx.beginPath(); ctx.arc(bx, by, br * 0.65, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = "#ffe0a8";
        ctx.lineWidth = 2;
        ctx.beginPath(); ctx.arc(bx, by, br, now, now + Math.PI * 1.4); ctx.stroke();
      } else if (kind === 4) {
        const pulse = 1 + Math.sin(now * 5 + i) * 0.12;
        ctx.strokeStyle = "rgba(61, 229, 168, 0.85)";
        ctx.lineWidth = 2;
        ctx.beginPath(); ctx.arc(bx, by, br * pulse, 0, Math.PI * 2); ctx.stroke();
        ctx.fillStyle = "rgba(61, 229, 168, 0.18)";
        ctx.fill();
        ctx.fillStyle = "#3de5a8";
        ctx.beginPath(); ctx.arc(bx, by, 6, 0, Math.PI * 2); ctx.fill();
      }
    }

    // Launcher turret
    const lx = wasm.apogee_get_launcher_x();
    const ly = wasm.apogee_get_launcher_y();
    const angle = wasm.apogee_get_aim_angle();
    ctx.save();
    ctx.translate(lx, ly);
    ctx.fillStyle = "rgba(77, 208, 255, 0.15)";
    ctx.beginPath(); ctx.arc(0, 0, 22, 0, Math.PI * 2); ctx.fill();
    ctx.rotate(angle);
    ctx.fillStyle = "#4dd0ff";
    ctx.fillRect(0, -4, 30, 8);
    ctx.fillStyle = "#e8f6ff";
    ctx.beginPath(); ctx.arc(0, 0, 10, 0, Math.PI * 2); ctx.fill();
    ctx.restore();

    // Active projectile
    if (wasm.apogee_get_proj_active()) {
      const px = wasm.apogee_get_proj_x();
      const py = wasm.apogee_get_proj_y();
      ctx.fillStyle = "rgba(77, 220, 255, 0.35)";
      ctx.beginPath(); ctx.arc(px, py, 12, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = "#ffffff";
      ctx.beginPath(); ctx.arc(px, py, 5.5, 0, Math.PI * 2); ctx.fill();
    }

    // Particles
    for (let i = particles.length - 1; i >= 0; i--) {
      const p = particles[i];
      p.life -= dt;
      if (p.life <= 0) { particles.splice(i, 1); continue; }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vx *= 0.96;
      p.vy *= 0.96;
      ctx.globalAlpha = Math.max(0, p.life / p.maxLife);
      ctx.fillStyle = p.color;
      ctx.beginPath(); ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2); ctx.fill();
    }
    ctx.globalAlpha = 1;
    ctx.restore();
  }

  let last = performance.now();
  function loop(now) {
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    if (wasm) {
      wasm.apogee_step(dt);
      syncHUD();
      render(dt);
    }
    requestAnimationFrame(loop);
  }

  async function boot() {
    const res = await fetch("apogee.wasm");
    const bytes = await res.arrayBuffer();
    const { instance } = await WebAssembly.instantiate(bytes, {});
    wasm = instance.exports;
    wasm.apogee_init();
    syncSliders();
    syncHUD();
    window.__apogee = { loadSector, wasm };
    requestAnimationFrame(loop);
  }

  boot();
})();
