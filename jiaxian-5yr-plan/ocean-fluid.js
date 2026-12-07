/* =====================================================================
   JIAXIAN 5-YEAR PLAN · NATIVE WEBGL OCEAN FLUID ENGINE (OPTION A)
   6 physical water presets mapped across all 14 ocean wallpapers:
     0: horizon-swell (P01 dawn sea, P14 bioluminescent midnight sea)
     1: wave-surge    (P02 wave crests, P06 colliding waves, P13 shoreline)
     2: current-flow  (P03 dual currents, P09 deep swell, P10 archipelago, P12 wake)
     3: god-rays      (P04 five underwater sunlight zones)
     4: ripple-rings  (P05 concentric water droplet ripples)
     5: caustics      (P07 cove panorama, P08 Maldives caustics, P11 depth bands)
   Single shared WebGL context, pauses on quiet-mode / deep-dive / hidden tab.
   ===================================================================== */
(function () {
  // Map 15-slide sequence to the 14 ocean wallpapers & water presets
  const BG_MAP = { 1:1, 2:2, 3:3, 4:4, 5:5, 6:6, 7:7, 8:8, 9:9, 10:4, 11:10, 12:11, 13:12, 14:13, 15:14 };

  // Per-slide (1..14) physical water preset configuration
  // [preset, amp, speed, dirX, dirY, shimmer, extra]
  const SLIDE_PRESETS = {
    1:  { preset: 0, amp: 0.0034, speed: 0.68, dir: [0.9, 0.15],  shimmer: 0.14, extra: 0.48 }, // P01 Dawn horizon (horizon y=0.48)
    2:  { preset: 1, amp: 0.0040, speed: 0.78, dir: [-0.72, 0.68], shimmer: 0.16, extra: 0.0 }, // P02 Three wave crests
    3:  { preset: 2, amp: 0.0038, speed: 0.64, dir: [0.65, -0.55], shimmer: 0.13, extra: 0.0 }, // P03 Dual ocean currents
    4:  { preset: 3, amp: 0.0028, speed: 0.58, dir: [0.0, 0.8],    shimmer: 0.24, extra: 0.0 }, // P04 Five deep ocean sunlight zones
    5:  { preset: 4, amp: 0.0038, speed: 0.72, dir: [0.56, 0.62],  shimmer: 0.18, extra: 0.0 }, // P05 Concentric droplet ripples (center in dir)
    6:  { preset: 1, amp: 0.0042, speed: 0.85, dir: [0.75, -0.45], shimmer: 0.20, extra: 0.0 }, // P06 Colliding translucent waves
    7:  { preset: 5, amp: 0.0030, speed: 0.58, dir: [0.85, 0.25],  shimmer: 0.15, extra: 0.0 }, // P07 Panoramic cove
    8:  { preset: 5, amp: 0.0034, speed: 0.66, dir: [0.4, 0.65],   shimmer: 0.26, extra: 1.0 }, // P08 Maldives underwater caustics
    9:  { preset: 2, amp: 0.0032, speed: 0.52, dir: [0.82, 0.38],  shimmer: 0.13, extra: 0.0 }, // P09 High-altitude deep swell
    10: { preset: 2, amp: 0.0034, speed: 0.58, dir: [0.55, 0.72],  shimmer: 0.16, extra: 0.0 }, // P10 Maldives archipelago channels
    11: { preset: 5, amp: 0.0030, speed: 0.55, dir: [0.9, 0.15],   shimmer: 0.15, extra: 0.4 }, // P11 Five ocean depth contours
    12: { preset: 2, amp: 0.0038, speed: 0.74, dir: [0.76, -0.58], shimmer: 0.18, extra: 0.0 }, // P12 Cobalt open sea ship wake
    13: { preset: 1, amp: 0.0040, speed: 0.76, dir: [0.62, 0.76],  shimmer: 0.18, extra: 0.0 }, // P13 Turquoise shoreline lapping
    14: { preset: 0, amp: 0.0115, speed: 0.72, dir: [-0.85, 0.14], shimmer: 0.46, extra: 0.40 } // P15 Bioluminescent midnight sea refined cinema swell (Tier 1)
  };

  const VERT_SRC = `
    attribute vec2 aPos;
    varying vec2 vUv;
    void main() {
      // Map clip-space (-1..1) to top-down UV (0..1, y=0 at top, y=1 at bottom)
      vUv = vec2((aPos.x + 1.0) * 0.5, 1.0 - (aPos.y + 1.0) * 0.5);
      gl_Position = vec4(aPos, 0.0, 1.0);
    }
  `;

  const FRAG_SRC = `
    precision highp float;
    varying vec2 vUv;

    uniform sampler2D uTex;
    uniform float uTime;
    uniform int uPreset;
    uniform float uAmp;
    uniform float uSpeed;
    uniform vec2 uDir;
    uniform float uShimmer;
    uniform float uExtra;
    uniform float uIsBiolum;

    // Fast smooth 2D value noise
    float hash(vec2 p) {
      return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
    }

    float noise(vec2 p) {
      vec2 i = floor(p);
      vec2 f = fract(p);
      vec2 u = f * f * (3.0 - 2.0 * f);
      return mix(
        mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
        u.y
      );
    }

    float fbm(vec2 p) {
      float v = 0.0;
      float a = 0.5;
      mat2 rot = mat2(0.80, -0.60, 0.60, 0.80);
      for (int i = 0; i < 3; i++) {
        v += a * noise(p);
        p = rot * p * 2.04 + vec2(13.7, 7.1);
        a *= 0.5;
      }
      return v;
    }

    // Procedural dual-layer optical caustics web
    float caustics(vec2 uv, float t) {
      vec2 p1 = uv * 9.5 + vec2(t * 0.22, -t * 0.16);
      vec2 p2 = mat2(0.76, -0.65, 0.65, 0.76) * (uv * 11.2) + vec2(-t * 0.18, t * 0.24);
      float w1 = sin(p1.x + sin(p1.y * 1.3 + t * 0.6)) * cos(p1.y + cos(p1.x * 1.1 - t * 0.5));
      float w2 = sin(p2.x - cos(p2.y * 1.2 - t * 0.55)) * cos(p2.y + sin(p2.x * 1.25 + t * 0.45));
      float c = pow(clamp(1.0 - abs(w1 + w2) * 0.52, 0.0, 1.0), 3.8);
      return c;
    }

    void main() {
      vec2 uv = vUv;
      float t = uTime * uSpeed;
      vec2 disp = vec2(0.0);
      vec3 lightAdd = vec3(0.0);

      // 0: Horizon-locked sea swell (P01 Dawn / P14 Midnight Bioluminescence)
      if (uPreset == 0) {
        float horizon = uExtra;
        float seaMask = smoothstep(horizon - 0.015, horizon + 0.08, uv.y);
        float edgeGuard = smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x) * smoothstep(1.0, 0.96, uv.y);
        float depth = clamp((uv.y - horizon) / (1.0 - horizon), 0.0, 1.0);
        // Perspective wave frequency: finer near horizon, broader in foreground
        float freqY = mix(58.0, 16.0, depth);
        float turb = fbm(uv * vec2(6.5, 11.0) + vec2(t * 0.24, -t * 0.14));
        float wave1 = sin(uv.y * freqY - t * 2.05 + uv.x * 8.5 + turb * 3.4);
        float wave2 = cos(uv.x * 15.0 - t * 1.25 + uv.y * 22.0);
        // Strong rolling-crest swell & rhythmic surging heave
        float lap = sin(depth * 13.5 - t * 2.45 + sin(uv.x * 5.2 + t * 0.75) * 1.65);
        float swellScale = seaMask * edgeGuard * (0.28 + 1.05 * pow(depth, 0.85));
        disp.x = (wave1 * 0.55 + wave2 * 0.22 + lap * 0.42) * uAmp * swellScale;
        disp.y = (wave1 * 0.32 + lap * 0.68) * uAmp * swellScale;

        // Specular water glints / advected bioluminescent breaking wave crests
        float glint = pow(clamp(0.5 + 0.5 * sin(uv.x * 40.0 + t * 1.9 + fbm(uv * 14.0 - t * 0.42) * 6.0), 0.0, 1.0), 4.6);
        if (uIsBiolum > 0.5) {
          // 3 rolling wave fronts advancing from horizon to foreground (~5.8s per wave, Tier 1 Cinema)
          float foamSum = 0.0;
          float glowSum = 0.0;
          for (int k = 0; k < 3; k++) {
            float phase = fract(t * 0.17 + float(k) * 0.3333);
            // Perspective acceleration: slow near horizon, graceful roll in foreground
            float waveDepth = pow(phase, 1.35);
            // Organic curved wave front across x
            float curve = 0.036 * sin(uv.x * 6.4 + float(k) * 2.1 + t * 0.48)
                        + 0.020 * (fbm(vec2(uv.x * 8.0 + float(k) * 3.7, t * 0.22)) - 0.5);
            float distToCrest = depth - (waveDepth + curve);
            // Soft luminous leading crest + delicate trailing bioluminescent wake
            float bandWidth = mix(0.020, 0.052, waveDepth);
            float leading = exp(-pow(max(distToCrest, 0.0) / (bandWidth * 0.48), 2.0)) * step(-0.008, distToCrest);
            float trailing = exp(-pow(min(distToCrest, 0.0) / (bandWidth * 1.75), 2.0)) * step(distToCrest, 0.008);
            float breakTex = smoothstep(0.32, 0.85, fbm(vec2(uv.x * 15.0 - t * 0.22, depth * 11.0 - t * 0.5)));
            float lifeEnv = smoothstep(0.06, 0.28, phase) * smoothstep(1.0, 0.78, phase);
            foamSum += leading * (0.35 + 0.65 * breakTex) * lifeEnv;
            glowSum += (leading * 0.75 + trailing * 0.44) * lifeEnv;
          }
          // Protect poem readability band (y ~ 0.47..0.59) while letting foreground breathe gracefully
          float poemGuard = 1.0 - 0.48 * exp(-pow((uv.y - 0.53) / 0.09, 2.0));
          float fgBoost = mix(0.45, 1.05, depth);
          vec3 bioCyan = vec3(0.08, 0.80, 0.94) * (glowSum * 0.30 + glint * 0.26);
          vec3 bioFoam = vec3(0.84, 0.98, 1.00) * (foamSum * 0.24);
          lightAdd += (bioCyan + bioFoam) * seaMask * uShimmer * poemGuard * fgBoost;
        } else {
          float sunStrip = exp(-pow((uv.x - 0.50) * 2.8, 2.0));
          lightAdd += vec3(0.85, 0.94, 1.0) * glint * seaMask * (0.35 + 0.9 * sunStrip) * uShimmer * 0.42;
        }
      }
      // 1: Directional wave surge & shoreline lapping (P02 / P06 / P13)
      else if (uPreset == 1) {
        vec2 d = normalize(uDir);
        vec2 perp = vec2(-d.y, d.x);
        float along = dot(uv, d);
        float across = dot(uv, perp);
        float n = fbm(uv * 6.5 - d * t * 0.25);
        // Gentle surge forward + slow ebb back
        float surge = sin(along * 16.0 - t * 1.35 + n * 3.4) + 0.32 * sin(along * 28.0 - t * 2.1 + across * 8.0);
        float cap = sin(across * 34.0 + t * 1.1 + n * 4.0) * 0.22;
        disp = (d * surge * 0.85 + perp * cap) * uAmp;

        float sparkle = pow(clamp(0.5 + 0.5 * sin(along * 42.0 - t * 2.2 + n * 7.0), 0.0, 1.0), 7.0);
        lightAdd += vec3(0.75, 0.94, 1.0) * sparkle * uShimmer * 0.36;
      }
      // 2: Advected directional ocean current / wake flow (P03 / P09 / P10 / P12)
      else if (uPreset == 2) {
        vec2 d = normalize(uDir);
        vec2 perp = vec2(-d.y, d.x);
        float n1 = fbm(uv * 5.8 - d * t * 0.32);
        float n2 = fbm(uv * 11.5 - d * t * 0.52 + vec2(3.1, 5.7));
        disp = (d * (n1 - 0.5) * 1.35 + perp * (n2 - 0.5) * 0.85) * uAmp * 1.8;

        float glint = pow(clamp(n2, 0.0, 1.0), 4.2) * (0.65 + 0.35 * sin(t * 1.6 + dot(uv, d) * 24.0));
        lightAdd += vec3(0.55, 0.88, 1.0) * glint * uShimmer * 0.34;
      }
      // 3: Underwater volumetric god-rays swaying (P04)
      else if (uPreset == 3) {
        float n = fbm(uv * 5.2 + vec2(t * 0.14, -t * 0.18));
        disp = vec2(sin(uv.y * 14.0 + t * 0.85 + n * 3.0), cos(uv.x * 11.0 - t * 0.65 + n * 2.5)) * uAmp * 0.85;

        // Fanning rays from top center (0.5, -0.18)
        vec2 fromTop = uv - vec2(0.50, -0.18);
        float angle = atan(fromTop.x, fromTop.y);
        float ray1 = pow(0.5 + 0.5 * sin(angle * 16.0 + sin(t * 0.55) * 1.15 + n * 1.2), 3.4);
        float ray2 = pow(0.5 + 0.5 * sin(angle * 27.0 - t * 0.42), 4.2);
        float fadeY = smoothstep(0.95, 0.05, uv.y);
        lightAdd += vec3(0.42, 0.88, 1.0) * (ray1 * 0.65 + ray2 * 0.35) * fadeY * uShimmer * 0.55;
      }
      // 4: Expanding concentric optical droplet ripples (P05)
      else if (uPreset == 4) {
        vec2 center = uDir;
        vec2 delta = uv - center;
        delta.x *= 1.7777; // 16:9 aspect correction for true circular rings
        float dist = length(delta);
        vec2 rDir = delta / max(dist, 0.001);
        float env = exp(-dist * 1.65) * smoothstep(0.015, 0.08, dist);
        float ring = sin(dist * 38.0 - t * 2.35);
        float ring2 = sin(dist * 22.0 - t * 1.45 + 1.2) * 0.45;
        disp = rDir * (ring + ring2) * uAmp * (0.45 + 1.35 * env);
        // Subtle background surface drift
        float n = fbm(uv * 6.0 + vec2(t * 0.12, t * 0.08));
        disp += (n - 0.5) * uAmp * 0.45;

        float ringGlow = pow(clamp(0.5 + 0.5 * ring, 0.0, 1.0), 5.0) * env;
        lightAdd += vec3(0.58, 0.94, 1.0) * ringGlow * uShimmer * 0.72;
      }
      // 5: Optical water caustics lattice (P07 / P08 / P11)
      else {
        float n = fbm(uv * 6.0 + vec2(t * 0.18, -t * 0.12));
        disp = vec2(
          sin(uv.y * 16.0 + t * 0.95 + n * 3.4),
          cos(uv.x * 14.0 - t * 0.82 + n * 3.0)
        ) * uAmp * 0.9;

        float c = caustics(uv + disp * 2.5, t);
        float caustMask = mix(0.65, 1.0, uExtra);
        lightAdd += vec3(0.50, 0.92, 1.0) * c * uShimmer * 0.52 * caustMask;
      }

      // Smoothly damp wave displacement & specular shimmer at all 4 viewport edges
      // so top/bottom borders stay 100% rock-solid with zero edge flickering
      float edgeY = smoothstep(0.0, 0.08, uv.y) * smoothstep(1.0, 0.92, uv.y);
      float edgeX = smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x);
      float edgeMask = edgeY * edgeX;
      disp *= edgeMask;
      lightAdd *= edgeMask;

      // Sample slightly inset UV to prevent any edge clamping artifacts
      vec2 sampleUv = clamp(uv * 0.992 + 0.004 + disp, 0.002, 0.998);
      vec4 col = texture2D(uTex, sampleUv);

      // Modulate specular shimmer slightly by local water luminance so highlights look natural
      float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
      vec3 finalRgb = col.rgb + lightAdd * (0.45 + 0.85 * luma);

      // Subtle Apple cinema richness matching .slide-sea-bg saturate(1.08)
      float gray = dot(finalRgb, vec3(0.299, 0.587, 0.114));
      finalRgb = mix(vec3(gray), finalRgb, 1.06);

      gl_FragColor = vec4(clamp(finalRgb, 0.0, 1.0), 1.0);
    }
  `;

  class OceanFluidEngine {
    constructor() {
      this.reduced = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
      this.canvas = document.createElement('canvas');
      this.canvas.className = 'ocean-fluid-canvas';
      this.canvas.setAttribute('aria-hidden', 'true');
      // Crisp 1280x720 GPU buffer stretched smoothly across 1920x1080 background
      this.canvas.width = 1280;
      this.canvas.height = 720;

      this.gl = this.canvas.getContext('webgl', {
        alpha: false,
        antialias: false,
        depth: false,
        stencil: false,
        preserveDrawingBuffer: true,
        powerPreference: 'default'
      });

      if (!this.gl) {
        this.supported = false;
        return;
      }
      this.supported = true;
      this.textures = new Map();
      this.loading = new Set();
      this.currentSlideNum = 1;
      this.startTime = performance.now();
      this.rafId = null;
      this.running = false;

      if (!this.initProgram()) {
        this.supported = false;
        return;
      }

      this.bindObservers();
      this.syncToActiveSlide();
    }

    initProgram() {
      const gl = this.gl;
      const compile = (type, src) => {
        const s = gl.createShader(type);
        gl.shaderSource(s, src);
        gl.compileShader(s);
        if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) {
          console.warn('OceanFluid shader compile error:', gl.getShaderInfoLog(s));
          return null;
        }
        return s;
      };
      const vs = compile(gl.VERTEX_SHADER, VERT_SRC);
      const fs = compile(gl.FRAGMENT_SHADER, FRAG_SRC);
      if (!vs || !fs) return false;

      const prog = gl.createProgram();
      gl.attachShader(prog, vs);
      gl.attachShader(prog, fs);
      gl.linkProgram(prog);
      if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
        console.warn('OceanFluid link error:', gl.getProgramInfoLog(prog));
        return false;
      }

      gl.useProgram(prog);
      this.prog = prog;

      const buf = gl.createBuffer();
      gl.bindBuffer(gl.ARRAY_BUFFER, buf);
      gl.bufferData(
        gl.ARRAY_BUFFER,
        new Float32Array([-1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, 1]),
        gl.STATIC_DRAW
      );
      const loc = gl.getAttribLocation(prog, 'aPos');
      gl.enableVertexAttribArray(loc);
      gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);

      this.u = {
        tex: gl.getUniformLocation(prog, 'uTex'),
        time: gl.getUniformLocation(prog, 'uTime'),
        preset: gl.getUniformLocation(prog, 'uPreset'),
        amp: gl.getUniformLocation(prog, 'uAmp'),
        speed: gl.getUniformLocation(prog, 'uSpeed'),
        dir: gl.getUniformLocation(prog, 'uDir'),
        shimmer: gl.getUniformLocation(prog, 'uShimmer'),
        extra: gl.getUniformLocation(prog, 'uExtra'),
        isBiolum: gl.getUniformLocation(prog, 'uIsBiolum')
      };

      gl.viewport(0, 0, this.canvas.width, this.canvas.height);
      return true;
    }

    ensureTexture(slideNum) {
      const mapped = BG_MAP[slideNum] || 14;
      if (this.textures.has(mapped) || this.loading.has(mapped)) return;
      this.loading.add(mapped);
      const num = String(mapped).padStart(2, '0');
      const img = new Image();
      img.decoding = 'async';
      img.onload = () => {
        const gl = this.gl;
        const tex = gl.createTexture();
        gl.bindTexture(gl.TEXTURE_2D, tex);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, img);
        this.textures.set(mapped, tex);
        this.loading.delete(mapped);
        if ((BG_MAP[this.currentSlideNum] || 14) === mapped) {
          this.canvas.classList.add('is-ready');
          this.drawFrame(performance.now());
        }
      };
      img.onerror = () => this.loading.delete(mapped);
      img.src = `assets/bg/bg_${num}.webp?v=vivid2`;
    }

    shouldRun() {
      if (!this.supported || this.reduced) return false;
      if (document.hidden) return false;
      if (document.body.classList.contains('fx-quiet')) return false;
      const vp = document.getElementById('deckViewport');
      if (vp && vp.classList.contains('drawer-open')) return false;
      return true;
    }

    syncToActiveSlide() {
      const slides = Array.from(document.querySelectorAll('.slide'));
      let idx = slides.findIndex((s) => s.classList.contains('active'));
      if (idx < 0) idx = 0;
      const slideNum = idx + 1;
      const canvasHost = slides[idx]?.querySelector('.slide-canvas');
      if (!canvasHost) return;

      this.currentSlideNum = slideNum;
      const seaBg = canvasHost.querySelector('.slide-sea-bg');
      if (this.canvas.parentElement !== canvasHost) {
        if (seaBg && seaBg.nextSibling) {
          canvasHost.insertBefore(this.canvas, seaBg.nextSibling);
        } else {
          canvasHost.insertBefore(this.canvas, canvasHost.firstChild);
        }
      }

      // Preload current + neighbor slides for instant zero-lag transitions
      this.ensureTexture(slideNum);
      if (slideNum < slides.length) this.ensureTexture(slideNum + 1);
      if (slideNum > 1) this.ensureTexture(slideNum - 1);

      const mapped = BG_MAP[slideNum] || 14;
      this.canvas.classList.toggle('is-ready', this.textures.has(mapped));
      this.updateRunState();
    }

    updateRunState() {
      const want = this.shouldRun();
      this.canvas.style.display = document.body.classList.contains('fx-quiet') ? 'none' : '';
      if (want && !this.running) {
        this.running = true;
        this.loop(performance.now());
      } else if (!want && this.running) {
        this.running = false;
        if (this.rafId) {
          cancelAnimationFrame(this.rafId);
          this.rafId = null;
        }
      }
    }

    drawFrame(now) {
      const mapped = BG_MAP[this.currentSlideNum] || 14;
      const tex = this.textures.get(mapped);
      if (!tex) return;
      const gl = this.gl;
      const cfg = SLIDE_PRESETS[mapped] || SLIDE_PRESETS[1];
      const elapsed = (now - this.startTime) * 0.001;

      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.uniform1i(this.u.tex, 0);
      gl.uniform1f(this.u.time, elapsed);
      gl.uniform1i(this.u.preset, cfg.preset);
      gl.uniform1f(this.u.amp, cfg.amp);
      gl.uniform1f(this.u.speed, cfg.speed);
      gl.uniform2f(this.u.dir, cfg.dir[0], cfg.dir[1]);
      gl.uniform1f(this.u.shimmer, cfg.shimmer);
      gl.uniform1f(this.u.extra, cfg.extra);
      gl.uniform1f(this.u.isBiolum, mapped === 14 ? 1.0 : 0.0);
      gl.drawArrays(gl.TRIANGLES, 0, 6);
    }

    loop(now) {
      if (!this.running) return;
      this.drawFrame(now);
      this.rafId = requestAnimationFrame((t) => this.loop(t));
    }

    bindObservers() {
      // Watch slide active changes
      const moSlides = new MutationObserver(() => this.syncToActiveSlide());
      document.querySelectorAll('.slide').forEach((s) => {
        moSlides.observe(s, { attributes: true, attributeFilter: ['class'] });
      });

      // Watch quiet-mode toggle (body.fx-quiet) & deep-dive open state
      const moState = new MutationObserver(() => this.updateRunState());
      moState.observe(document.body, { attributes: true, attributeFilter: ['class'] });
      const vp = document.getElementById('deckViewport');
      if (vp) moState.observe(vp, { attributes: true, attributeFilter: ['class'] });

      document.addEventListener('visibilitychange', () => this.updateRunState());
    }
  }

  window.OceanFluidEngine = OceanFluidEngine;
})();
