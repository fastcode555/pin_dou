import 'dart:math' as math;

/// CIE L*a*b* color (D65 white point).
class Lab {
  final double l;
  final double a;
  final double b;

  const Lab(this.l, this.a, this.b);

  @override
  bool operator ==(Object other) =>
      other is Lab && other.l == l && other.a == a && other.b == b;

  @override
  int get hashCode => Object.hash(l, a, b);

  @override
  String toString() => 'Lab($l, $a, $b)';
}

// D65 reference white.
const double _xn = 0.95047;
const double _yn = 1.0;
const double _zn = 1.08883;
const double _epsilon = 216 / 24389;
const double _kappa = 24389 / 27;

double _linearize(int channel) {
  final c = channel / 255.0;
  return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _f(double t) =>
    t > _epsilon ? math.pow(t, 1 / 3).toDouble() : (_kappa * t + 16) / 116;

/// Converts an sRGB color (each channel 0–255) to CIE Lab (D65).
Lab rgbToLab(int r, int g, int b) {
  final rl = _linearize(r);
  final gl = _linearize(g);
  final bl = _linearize(b);
  final x = 0.4124564 * rl + 0.3575761 * gl + 0.1804375 * bl;
  final y = 0.2126729 * rl + 0.7151522 * gl + 0.0721750 * bl;
  final z = 0.0193339 * rl + 0.1191920 * gl + 0.9503041 * bl;
  final fx = _f(x / _xn);
  final fy = _f(y / _yn);
  final fz = _f(z / _zn);
  return Lab(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
}

/// Squared Euclidean distance in Lab (ΔE76²). Used for fast clustering.
double deltaE76Sq(Lab x, Lab y) {
  final dl = x.l - y.l;
  final da = x.a - y.a;
  final db = x.b - y.b;
  return dl * dl + da * da + db * db;
}

double _deg(double rad) => rad * 180 / math.pi;
double _rad(double deg) => deg * math.pi / 180;

/// CIEDE2000 color difference with kL = kC = kH = 1 (Sharma et al. 2005).
double deltaE2000(Lab x, Lab y) {
  final c1 = math.sqrt(x.a * x.a + x.b * x.b);
  final c2 = math.sqrt(y.a * y.a + y.b * y.b);
  final cBar = (c1 + c2) / 2;
  final cBar7 = math.pow(cBar, 7).toDouble();
  final g = 0.5 * (1 - math.sqrt(cBar7 / (cBar7 + 6103515625.0))); // 25^7

  final a1p = (1 + g) * x.a;
  final a2p = (1 + g) * y.a;
  final c1p = math.sqrt(a1p * a1p + x.b * x.b);
  final c2p = math.sqrt(a2p * a2p + y.b * y.b);

  double hueAngle(double b, double ap) {
    if (b == 0 && ap == 0) return 0;
    final h = _deg(math.atan2(b, ap));
    return h < 0 ? h + 360 : h;
  }

  final h1p = hueAngle(x.b, a1p);
  final h2p = hueAngle(y.b, a2p);

  final dLp = y.l - x.l;
  final dCp = c2p - c1p;

  double dhp;
  if (c1p * c2p == 0) {
    dhp = 0;
  } else {
    dhp = h2p - h1p;
    if (dhp > 180) {
      dhp -= 360;
    } else if (dhp < -180) {
      dhp += 360;
    }
  }
  final dHp = 2 * math.sqrt(c1p * c2p) * math.sin(_rad(dhp / 2));

  final lBarP = (x.l + y.l) / 2;
  final cBarP = (c1p + c2p) / 2;

  double hBarP;
  if (c1p * c2p == 0) {
    hBarP = h1p + h2p;
  } else if ((h1p - h2p).abs() <= 180) {
    hBarP = (h1p + h2p) / 2;
  } else if (h1p + h2p < 360) {
    hBarP = (h1p + h2p + 360) / 2;
  } else {
    hBarP = (h1p + h2p - 360) / 2;
  }

  final t = 1 -
      0.17 * math.cos(_rad(hBarP - 30)) +
      0.24 * math.cos(_rad(2 * hBarP)) +
      0.32 * math.cos(_rad(3 * hBarP + 6)) -
      0.20 * math.cos(_rad(4 * hBarP - 63));

  final dTheta = 30 * math.exp(-math.pow((hBarP - 275) / 25, 2));
  final cBarP7 = math.pow(cBarP, 7).toDouble();
  final rc = 2 * math.sqrt(cBarP7 / (cBarP7 + 6103515625.0));
  final lBarMinus50Sq = (lBarP - 50) * (lBarP - 50);
  final sl = 1 + 0.015 * lBarMinus50Sq / math.sqrt(20 + lBarMinus50Sq);
  final sc = 1 + 0.045 * cBarP;
  final sh = 1 + 0.015 * cBarP * t;
  final rt = -math.sin(_rad(2 * dTheta)) * rc;

  final lTerm = dLp / sl;
  final cTerm = dCp / sc;
  final hTerm = dHp / sh;
  return math.sqrt(
      lTerm * lTerm + cTerm * cTerm + hTerm * hTerm + rt * cTerm * hTerm);
}
