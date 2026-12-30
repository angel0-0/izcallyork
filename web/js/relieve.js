// Relieve: misma interpolación en CPU, malla y obreros, para que nada flote ni se hunda
export class Relieve {
  constructor(buf) { const h = new Int32Array(buf, 0, 6); [this.x0, this.y0, this.p, this.w, this.h, this.H0] = h; this.z = new Float32Array(buf, 24); }
  alto(x, y) {
    let u = (x - this.x0) / this.p, v = (y - this.y0) / this.p; const w = this.w, m = this.h;
    u = u < 0 ? 0 : u > w - 1.001 ? w - 1.001 : u; v = v < 0 ? 0 : v > m - 1.001 ? m - 1.001 : v;
    const i = u | 0, j = v | 0, f = u - i, g = v - j, q = j * w + i, z = this.z, a = z[q], b = z[q + 1], c = z[q + w], d = z[q + w + 1];
    return f > g ? a + (b - a) * f + (d - b) * g : a + (d - c) * f + (c - a) * g;
  }
  // normal en ejes three (x este, y arriba, z sur)
  normal(x, y, o = { x: 0, y: 1, z: 0 }) { const e = 3, dx = (this.alto(x + e, y) - this.alto(x - e, y)) / (2 * e), dy = (this.alto(x, y + e) - this.alto(x, y - e)) / (2 * e), l = Math.hypot(dx, 1, dy); o.x = -dx / l; o.y = 1 / l; o.z = dy / l; return o; }
}
