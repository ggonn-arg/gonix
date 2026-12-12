'use strict';

(() => {
  const stage = document.querySelector('.shader-art');
  const canvas = stage.querySelector('canvas');
  const toggle = stage.querySelector('button');
  const finePointer = matchMedia('(hover: hover) and (pointer: fine)');
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  const english = document.documentElement.lang === 'en';
  let paused = false;
  let onMotionChange = () => {};
  let onVisibilityChange = () => {};

  function updateControl() {
    toggle.hidden = motion.matches;
    toggle.textContent = paused ? (english ? 'Resume effect' : 'Reanudar efecto') : (english ? 'Pause effect' : 'Pausar efecto');
    toggle.setAttribute('aria-pressed', String(paused));
    stage.classList.toggle('is-paused', paused || motion.matches);
  }

  toggle.addEventListener('click', () => {
    paused = !paused;
    updateControl();
    onMotionChange();
  });

  updateControl();
  motion.addEventListener('change', () => {
    updateControl();
    onMotionChange();
  });
  document.addEventListener('visibilitychange', () => {
    stage.classList.toggle('is-hidden', document.hidden);
    onVisibilityChange();
  });

  const gl = canvas.getContext('webgl', { alpha: false, antialias: false, powerPreference: 'low-power' });
  if (!gl) return;

  const vertexSource = `
    attribute vec2 position;
    void main() {
      gl_Position = vec4(position, 0.0, 1.0);
    }
  `;

  const fragmentSource = `
    precision highp float;
    uniform vec2 resolution;
    uniform float density;
    uniform float time;
    uniform float travel;
    uniform vec3 pointer;
    uniform vec3 pose;

    float roundedBox(vec2 p, vec2 halfSize, float radius) {
      vec2 edge = abs(p) - halfSize + radius;
      return length(max(edge, 0.0)) + min(max(edge.x, edge.y), 0.0) - radius;
    }

    float segment(vec2 p, vec2 a, vec2 b) {
      vec2 d = b - a;
      return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
    }

    float hash(vec2 p) {
      return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
    }

    vec2 keySpace(vec2 p) {
      float turn = .22 + pose.z;
      vec2 q = mat2(cos(turn), sin(turn), -sin(turn), cos(turn)) * (p + vec2(.065, -.012) - pose.xy);
      q.y += q.x * .18;
      return q;
    }

    float engravedName(vec2 p, float aa) {
      vec2 letters = (p - vec2(-.170, -.122)) / vec2(.068, .065);
      if (letters.x < 0.0 || letters.x >= 5.0 || abs(letters.y - .5) > .65) return 0.0;

      float letter = floor(letters.x);
      vec2 q = vec2(fract(letters.x), letters.y);
      float d;

      if (letter < 2.0) {
        d = min(segment(q, vec2(.14, .12), vec2(.14, .88)),
                segment(q, vec2(.14, .88), vec2(.80, .88)));
        d = min(d, segment(q, vec2(.14, .12), vec2(.80, .12)));
        if (letter < 1.0) {
          d = min(d, segment(q, vec2(.80, .12), vec2(.80, .49)));
          d = min(d, segment(q, vec2(.49, .49), vec2(.80, .49)));
        } else {
          d = min(d, segment(q, vec2(.80, .12), vec2(.80, .88)));
        }
      } else if (letter < 3.0) {
        d = min(segment(q, vec2(.14, .12), vec2(.14, .88)),
                segment(q, vec2(.14, .88), vec2(.80, .12)));
        d = min(d, segment(q, vec2(.80, .12), vec2(.80, .88)));
      } else if (letter < 4.0) {
        d = min(segment(q, vec2(.47, .12), vec2(.47, .88)),
                segment(q, vec2(.24, .88), vec2(.70, .88)));
        d = min(d, segment(q, vec2(.24, .12), vec2(.70, .12)));
      } else {
        d = min(segment(q, vec2(.15, .12), vec2(.79, .88)),
                segment(q, vec2(.15, .88), vec2(.79, .12)));
      }
      float edge = aa / .065;
      return 1.0 - smoothstep(.073 - edge, .073 + edge, d);
    }

    vec2 keycap(vec2 p) {
      vec2 q = keySpace(p);
      vec2 face = q - vec2(0.0, .062);
      float bodyEdge = roundedBox(q + vec2(0.0, .035), vec2(.304, .245), .086);
      float faceEdge = roundedBox(face, vec2(.270, .206), .068);
      float aa = 1.55 * density / resolution.y;
      float body = 1.0 - smoothstep(-aa, aa, bodyEdge);
      float surface = 1.0 - smoothstep(-aa, aa, faceEdge);

      float side = .15 + .25 * smoothstep(-.27, .24, q.x) + .15 * smoothstep(-.25, .13, q.y);
      side += .34 * exp(-abs(bodyEdge + .010) * 150.0);
      float gloss = exp(-pow((face.y + face.x * .47 - .18) * 7.4, 2.0));
      float bevel = exp(-abs(faceEdge + .010) * 116.0);
      float metal = .24 + .24 * smoothstep(-.19, .21, face.y) + gloss * .25;
      metal += bevel * (.23 + .26 * smoothstep(-.16, .19, face.y));
      metal += (hash(floor(face * 1000.0)) - .5) * .065;

      vec2 prompt = face - vec2(0.0, .062);
      float glyph = min(segment(prompt, vec2(-.112, .075), vec2(-.036, .007)),
                        segment(prompt, vec2(-.036, .007), vec2(-.112, -.060)));
      glyph = min(glyph, segment(prompt, vec2(.014, -.060), vec2(.12, -.060)));
      float symbol = 1.0 - smoothstep(.012 - aa, .012 + aa, glyph);
      metal = mix(metal, .98, max(symbol, engravedName(face, aa)));
      return vec2(mix(side, metal, surface), max(body, surface));
    }

    void main() {
      vec2 pixel = gl_FragCoord.xy;
      vec2 p = (pixel - resolution * .5) / resolution.y;
      float pointerInfluence = pointer.z * exp(-length((pixel - pointer.xy) / resolution.y) * 6.5);
      float wave = sin(time * 1.15 + keySpace(p).y * 10.0) * .038;
      float dissolveCycle = .5 - .5 * cos(time * 1.24);
      float frontier = .215 - dissolveCycle * .36 + wave - travel * .17 - pointerInfluence * .23;
      float cut = smoothstep(frontier - .036, frontier + .062, keySpace(p).x);

      vec2 material = keycap(p);
      float ambient = exp(-length(p * vec2(.92, 1.25)) * 3.35);
      float shadow = exp(-length((p - vec2(-.03, -.29) - vec2(pose.x, 0.0)) * vec2(3.25, 17.0)) * 2.6);
      vec3 backdrop = vec3(.0) + vec3(.035) * ambient;
      backdrop -= shadow * .012;
      vec3 steel = vec3(.91) * material.x;
      vec3 color = mix(backdrop, steel, material.y * (1.0 - cut));

      float pitch = 5.0 * density;
      vec2 grid = floor(pixel / pitch);
      vec2 center = (grid + .5) * pitch;
      vec2 g = (center - resolution * .5) / resolution.y;
      float grain = hash(grid);
      float gX = keySpace(g).x;
      float dissolve = smoothstep(frontier - .035, frontier + .073, gX);
      float flow = smoothstep(frontier, .47, gX);
      vec2 samplePoint = g - vec2(flow * .158, sin(g.x * 7.0 - time * .9) * flow * .04);
      vec2 sampleKey = keycap(samplePoint);
      float pulse = .77 + .23 * sin(time * 2.3 - gX * 23.0 + grain * 2.7);
      float scatter = smoothstep(.63 + flow * .30, .98, grain);
      float nearby = 1.0 - smoothstep(.01, .125, abs(roundedBox(keySpace(samplePoint), vec2(.29, .245), .075)));
      float energy = max(sampleKey.y * (.38 + sampleKey.x * .55), scatter * nearby * .63);
      energy *= dissolve * (1.0 - smoothstep(.17, .59, gX)) * pulse;
      float radius = pitch * (.09 + .23 * clamp(energy, 0.0, 1.0));
      float dotMask = 1.0 - smoothstep(radius, radius + .75 * density, length(pixel - center));
      color += vec3(.96) * dotMask * energy;
      gl_FragColor = vec4(color, 1.0);
    }
  `;

  function compile(type, source) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (gl.getShaderParameter(shader, gl.COMPILE_STATUS)) return shader;
    gl.deleteShader(shader);
    return null;
  }

  const vertex = compile(gl.VERTEX_SHADER, vertexSource);
  const fragment = compile(gl.FRAGMENT_SHADER, fragmentSource);
  if (!vertex || !fragment) return;

  const program = gl.createProgram();
  gl.attachShader(program, vertex);
  gl.attachShader(program, fragment);
  gl.linkProgram(program);
  gl.deleteShader(vertex);
  gl.deleteShader(fragment);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) return;
  gl.useProgram(program);

  const buffer = gl.createBuffer();
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  const position = gl.getAttribLocation(program, 'position');
  gl.enableVertexAttribArray(position);
  gl.vertexAttribPointer(position, 2, gl.FLOAT, false, 0, 0);

  const uniforms = Object.fromEntries(['resolution', 'density', 'time', 'travel', 'pointer', 'pose']
    .map((name) => [name, gl.getUniformLocation(program, name)]));
  const cursor = { x: .62, y: .5, force: 0 };
  let target = 0;
  let frame;
  let active = true;
  let elapsed = 0;
  let lastTick;
  let travel = 0;
  let lost = false;

  function draw(now) {
    frame = undefined;
    if (lost || !active || document.hidden) return;
    const density = Math.min(window.devicePixelRatio || 1, finePointer.matches ? 1.4 : 1);
    const width = Math.round(canvas.clientWidth * density);
    const height = Math.round(canvas.clientHeight * density);
    if (!width || !height) return;
    if (canvas.width !== width || canvas.height !== height) {
      canvas.width = width;
      canvas.height = height;
    }
    const animate = !paused && !motion.matches;
    if (animate) {
      if (lastTick !== undefined) elapsed += Math.min(50, now - lastTick) / 1000;
      cursor.force += (target - cursor.force) * .12;
      travel = Math.min(1, Math.max(0, window.scrollY / 580));
    }
    lastTick = animate ? now : undefined;
    gl.viewport(0, 0, width, height);
    gl.uniform2f(uniforms.resolution, width, height);
    gl.uniform1f(uniforms.density, density);
    gl.uniform1f(uniforms.time, elapsed);
    gl.uniform1f(uniforms.travel, travel);
    gl.uniform3f(uniforms.pointer, cursor.x * width, cursor.y * height, cursor.force);
    const lean = (cursor.x - .5) * cursor.force;
    const x = Math.sin(elapsed * .93) * .024 + lean * .08;
    const y = Math.sin(elapsed * 1.32) * .052 - (travel) * .05;
    const tilt = Math.sin(elapsed * 1.15) * .12 + lean * .14;
    gl.uniform3f(uniforms.pose, x, y, tilt);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    stage.classList.add('is-rendering');

    if (animate) schedule();
  }

  function schedule() {
    if (frame === undefined && active && !document.hidden && !lost) frame = requestAnimationFrame(draw);
  }

  function suspend() {
    if (frame !== undefined) cancelAnimationFrame(frame);
    frame = lastTick = undefined;
  }

  stage.addEventListener('pointermove', (event) => {
    if (paused || motion.matches || !active || document.hidden || !finePointer.matches || event.pointerType === 'touch') return;
    const bounds = stage.getBoundingClientRect();
    cursor.x = (event.clientX - bounds.left) / bounds.width;
    cursor.y = 1 - (event.clientY - bounds.top) / bounds.height;
    target = 1;
    schedule();
  });
  stage.addEventListener('pointerleave', () => { target = 0; });
  onMotionChange = () => {
    lastTick = undefined;
    schedule();
  };

  if ('IntersectionObserver' in window) {
    const observer = new IntersectionObserver(([entry]) => {
      active = entry.isIntersecting;
      if (active) schedule(); else suspend();
    });
    observer.observe(stage);
  }
  if ('ResizeObserver' in window) new ResizeObserver(schedule).observe(stage);
  window.addEventListener('resize', schedule);
  onVisibilityChange = () => {
    if (document.hidden) suspend(); else schedule();
  };

  canvas.addEventListener('webglcontextlost', () => {
    lost = true;
    suspend();
    stage.classList.remove('is-rendering');
  });
  schedule();
})();
