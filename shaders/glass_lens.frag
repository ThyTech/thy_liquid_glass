#version 460 core
#include <flutter/runtime_effect.glsl>

// highp: koordinat layar (ribuan piksel) butuh presisi penuh; mediump (16 bit)
// di GPU HP membulatkan ke kelipatan 2 px sehingga baris tampak bergaris.
precision highp float;

// Distorsi lensa kaca (nav bar & header tetap, semua Transparansi kaca):
// - tengah: apa adanya (tanpa zoom);
// - tepi: membiaskan seperti kaca tebal: bibir kaca menampilkan isi dari
//   sedikit di luar tepinya, dipadatkan. Isi yang mendekat sudah tampak
//   naik melengkung masuk ke tepi sebelum menyentuhnya, dan isi yang masuk
//   ke bawah kaca tidak pernah hilang (pemetaan lama mengambil isi dari
//   dalam kaca sehingga pita ~10 dp di tepi menyembunyikan isi);
// - u_edges memilih tepi mana yang membias (mis. header: hanya tepi bawah);
// - sedikit pendar warna (dispersi) di tepi.

uniform vec2 u_size;     // diisi engine: ukuran tekstur masukan
uniform vec4 u_rect;     // x, y, lebar, tinggi kaca (piksel layar)
uniform vec2 u_region;   // pojok kiri atas area lapisan (piksel layar)
uniform vec2 u_screen;   // ukuran layar (piksel)
uniform float u_radius;  // radius sudut (piksel)
uniform float u_edge;    // lebar tepi yang membias (piksel)
uniform float u_bend;    // seberapa jauh di luar tepi isi diambil (× u_edge)
uniform vec4 u_edges;    // bobot tepi atas, kanan, bawah, kiri (0–1)
uniform float u_debug;   // 1 = tandai area kaca merah (cek koordinat)
uniform vec2 u_frame;    // pojok kiri atas GlassLensFrame terdekat (piksel
                         // layar), atau = u_region bila tidak ada
uniform float u_zoom;    // pembesaran isi di dalam kaca dari tengahnya
                         // (1 = apa adanya), mis. lensa di atas label

uniform sampler2D u_tex;

out vec4 frag;

float sdf(vec2 p, vec2 c, vec2 hs, float r) {
  vec2 q = abs(p - c) - (hs - r);
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Engine memberi tekstur & koordinat seluas layar, seluas area lapisan
// (koordinat relatif ke pojoknya), atau, untuk lensa di dalam lapisan lain
// (mis. di dalam bottom sheet berblur, Impeller Metal/iOS), seluas lapisan
// induk itu: koordinat relatif ke pojok induk (u_frame). Semua hitungan
// memakai koordinat layar; [origin] mengubahnya ke koordinat tekstur.
vec2 origin;

// Tanpa membalik sumbu y di OpenGLES: tekstur latar dari Impeller GLES
// (mis. Galaxy A32, Mali/PowerVR) sudah searah layar. Membaliknya membuat
// isi bagian atas layar (foto profil, lonceng) tergambar di dalam nav bar
// sebagai kotak "ganda". Vulkan (mis. Galaxy A03) tidak terpengaruh.
vec4 pick(vec2 p) {
  vec2 uv = clamp((p - origin) / u_size, vec2(0.0), vec2(1.0));
  return texture(u_tex, uv);
}

void main() {
  bool local = abs(u_size.x - u_screen.x) > 2.0 ||
      abs(u_size.y - u_screen.y) > 2.0;
  vec2 layer = u_rect.zw + 2.0 * (u_rect.xy - u_region);
  bool own = abs(u_size.x - layer.x) <= 2.0 && abs(u_size.y - layer.y) <= 2.0;
  origin = local ? (own ? u_region : u_frame) : vec2(0.0);
  vec2 p = FlutterFragCoord().xy + origin;
  vec2 hs = u_rect.zw * 0.5;
  vec2 c = u_rect.xy + hs;
  float r = min(u_radius, min(hs.x, hs.y));
  float d = sdf(p, c, hs, r);

  if (u_debug > 0.5) {
    frag = d < 0.0 ? vec4(1.0, 0.0, 0.0, 1.0) : pick(p);
    return;
  }
  if (d >= 0.0) {
    frag = pick(p);
    return;
  }

  // Isi di dalam kaca diperbesar dari tengahnya (u_zoom), lalu tepinya
  // dibiaskan seperti biasa.
  vec2 z = c + (p - c) / max(u_zoom, 1.0);

  // Arah normal tepi (ke luar).
  vec2 n = vec2(
      sdf(p + vec2(1.0, 0.0), c, hs, r) - sdf(p - vec2(1.0, 0.0), c, hs, r),
      sdf(p + vec2(0.0, 1.0), c, hs, r) - sdf(p - vec2(0.0, 1.0), c, hs, r));
  n = n / max(length(n), 1e-4);

  // Bobot tepi terdekat (sudut: campuran dua tepi).
  float w = u_edges.x * max(-n.y, 0.0) + u_edges.y * max(n.x, 0.0) +
      u_edges.z * max(n.y, 0.0) + u_edges.w * max(-n.x, 0.0);

  // Tepi lensa seperti kaca tebal yang membiaskan: makin dekat tepi, isi
  // diambil makin ke luar kaca (sampai u_bend·u_edge di luar tepi) lalu
  // dipadatkan ke bibir kaca. Isi yang mendekat sudah tampak melengkung
  // masuk ke tepi sebelum menyentuhnya, dan isi yang masuk tidak pernah
  // hilang. Selalu berurutan (tidak terlipat/cermin) untuk u_bend berapa pun.
  float t = clamp(-d / u_edge, 0.0, 1.0);
  float wk = clamp(w, 0.0, 1.0);
  float k = (1.0 - t) * (1.0 - t) * wk;
  if (k < 0.002) {
    frag = pick(z);
    return;
  }
  vec2 src = z + n * (u_bend * u_edge * k);

  // Satu piksel layar mencakup ~[comp] piksel isi searah normal: rata-rata
  // beberapa sampel di rentang itu agar halus (tidak bergerigi).
  // Dispersi tipis di tepi: merah & biru sedikit bergeser berlawanan.
  vec2 disp = n * (3.0 * k);
  float comp = 1.0 + 2.0 * u_bend * (1.0 - t) * wk;
  vec4 acc = vec4(0.0);
  for (int i = 0; i < 6; i++) {
    vec2 q = src + n * ((float(i) + 0.5) / 6.0 - 0.5) * comp;
    vec4 g = pick(q);
    acc += vec4(pick(q + disp).r, g.g, pick(q - disp).b, g.a);
  }
  frag = acc / 6.0;
}
