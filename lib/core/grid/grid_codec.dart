import 'dart:convert';
import 'dart:typed_data';

import 'bead_grid.dart';

const _magic = [0x50, 0x44, 0x47, 0x31]; // "PDG1"

/// Binary layout: "PDG1" | width u16 LE | height u16 LE | idLen u8 |
/// paletteId UTF-8 | cells u16 LE × width×height.
Uint8List encodeGrid(BeadGrid g) {
  final id = utf8.encode(g.paletteId);
  if (id.length > 255) throw ArgumentError('paletteId too long');
  final header = 4 + 2 + 2 + 1 + id.length;
  final out = Uint8List(header + g.cells.length * 2);
  final bd = ByteData.sublistView(out);
  out.setAll(0, _magic);
  bd.setUint16(4, g.width, Endian.little);
  bd.setUint16(6, g.height, Endian.little);
  out[8] = id.length;
  out.setAll(9, id);
  for (var i = 0; i < g.cells.length; i++) {
    bd.setUint16(header + i * 2, g.cells[i], Endian.little);
  }
  return out;
}

BeadGrid decodeGrid(Uint8List bytes) {
  if (bytes.length < 9) throw const FormatException('grid data too short');
  for (var i = 0; i < 4; i++) {
    if (bytes[i] != _magic[i]) throw const FormatException('not a PDG1 grid');
  }
  final bd = ByteData.sublistView(bytes);
  final w = bd.getUint16(4, Endian.little);
  final h = bd.getUint16(6, Endian.little);
  final idLen = bytes[8];
  final header = 9 + idLen;
  if (bytes.length != header + w * h * 2) {
    throw FormatException('grid data length ${bytes.length} != ${header + w * h * 2}');
  }
  final g = BeadGrid(w, h, utf8.decode(bytes.sublist(9, header)));
  for (var i = 0; i < w * h; i++) {
    g.cells[i] = bd.getUint16(header + i * 2, Endian.little);
  }
  return g;
}
