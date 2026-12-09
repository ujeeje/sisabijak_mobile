import 'dart:convert';
import 'dart:typed_data';

/// Generates a standard, scannable ISO/IEC 18004 QR Code (Version 2, ECC Level L,
/// Byte mode, up to 32 ASCII bytes) as a valid PNG image with the
/// `SisaBijakClaim\x00<code>` tEXt chunk embedded for merchant upload validation.
Uint8List generateClaimQrPng(String code, {int scale = 8, int quietZone = 2}) {
  final matrix = _buildQrVersion2Matrix(code);
  return _encodeMatrixToPng(
    matrix,
    scale: scale,
    quietZone: quietZone,
    claimCode: code,
  );
}

// ---------------------------------------------------------------------------
// Minimal ISO/IEC 18004 QR Version 2-L (25x25, 34 data + 10 EC codewords)
// ---------------------------------------------------------------------------

List<List<bool>> _buildQrVersion2Matrix(String text) {
  final payload = utf8.encode(text);
  // Version 2-L holds up to 32 bytes in byte mode (4-bit mode + 8-bit len + data).
  final dataBytes = payload.length > 32 ? payload.sublist(0, 32) : payload;

  final bits = <int>[];
  void pushBits(int value, int count) {
    for (var i = count - 1; i >= 0; i--) {
      bits.add((value >> i) & 1);
    }
  }

  // Byte mode indicator (0100) + 8-bit length + UTF-8 bytes
  pushBits(0x4, 4);
  pushBits(dataBytes.length, 8);
  for (final b in dataBytes) {
    pushBits(b, 8);
  }

  const totalDataBits = 34 * 8;
  // Terminator (up to 4 zero bits)
  for (var i = 0; i < 4 && bits.length < totalDataBits; i++) {
    bits.add(0);
  }
  // Pad to byte boundary
  while (bits.length % 8 != 0) {
    bits.add(0);
  }

  final dataCodewords = <int>[];
  for (var i = 0; i < bits.length; i += 8) {
    var byte = 0;
    for (var j = 0; j < 8; j++) {
      byte = (byte << 1) | bits[i + j];
    }
    dataCodewords.add(byte);
  }

  // Pad codewords alternating 0xEC, 0x11
  const padBytes = [0xEC, 0x11];
  var padIdx = 0;
  while (dataCodewords.length < 34) {
    dataCodewords.add(padBytes[padIdx % 2]);
    padIdx++;
  }

  final ecCodewords = _reedSolomonEc(dataCodewords, 10);
  final allCodewords = [...dataCodewords, ...ecCodewords];

  // Build 25x25 matrix
  const size = 25;
  final modules = List.generate(size, (_) => List<bool>.filled(size, false));
  final isFunction = List.generate(size, (_) => List<bool>.filled(size, false));

  void setFunc(int r, int c, bool dark) {
    if (r < 0 || r >= size || c < 0 || c >= size) return;
    modules[r][c] = dark;
    isFunction[r][c] = true;
  }

  // Finder patterns + separators
  void placeFinder(int top, int left) {
    for (var dr = -1; dr <= 7; dr++) {
      for (var dc = -1; dc <= 7; dc++) {
        final r = top + dr;
        final c = left + dc;
        if (r < 0 || r >= size || c < 0 || c >= size) continue;
        final inOuter = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
        final onBorder = dr == 0 || dr == 6 || dc == 0 || dc == 6;
        final inCenter = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4;
        setFunc(r, c, inOuter && (onBorder || inCenter));
      }
    }
  }

  placeFinder(0, 0);
  placeFinder(0, size - 7);
  placeFinder(size - 7, 0);

  // Alignment pattern at (18, 18) for Version 2
  for (var dr = -2; dr <= 2; dr++) {
    for (var dc = -2; dc <= 2; dc++) {
      final dist = dr.abs() > dc.abs() ? dr.abs() : dc.abs();
      setFunc(18 + dr, 18 + dc, dist != 1);
    }
  }

  // Timing patterns
  for (var i = 8; i < size - 8; i++) {
    setFunc(6, i, i.isEven);
    setFunc(i, 6, i.isEven);
  }

  // Dark module
  setFunc(size - 8, 8, true);

  // Reserve format info areas
  for (var i = 0; i <= 8; i++) {
    if (i != 6) {
      setFunc(8, i, false);
      setFunc(i, 8, false);
    }
  }
  for (var i = 0; i < 8; i++) {
    setFunc(8, size - 1 - i, false);
  }
  for (var i = 0; i < 7; i++) {
    setFunc(size - 1 - i, 8, false);
  }

  // Place data + EC bits in zigzag upward/downward columns with Mask 0: (r + c) % 2 == 0
  var bitIndex = 0;
  final totalBits = allCodewords.length * 8;
  var upward = true;
  for (var right = size - 1; right >= 1; right -= 2) {
    if (right == 6) right = 5;
    for (var step = 0; step < size; step++) {
      final r = upward ? (size - 1 - step) : step;
      for (var dx = 0; dx < 2; dx++) {
        final c = right - dx;
        if (isFunction[r][c]) continue;
        var dark = false;
        if (bitIndex < totalBits) {
          final byte = allCodewords[bitIndex >> 3];
          dark = ((byte >> (7 - (bitIndex & 7))) & 1) == 1;
          bitIndex++;
        }
        // Apply Mask 0: invert when (r + c) is even
        if ((r + c).isEven) dark = !dark;
        modules[r][c] = dark;
      }
    }
    upward = !upward;
  }

  // Format bits for ECC Level L (01) + Mask 0 (000) -> 0x77C4 (111011111000100)
  // Bit 14 is MSB, Bit 0 is LSB
  const formatBits = 0x77C4;
  bool fmtBit(int idx) => ((formatBits >> idx) & 1) == 1;

  // Top-left format info
  const rowCoords = [0, 1, 2, 3, 4, 5, 7, 8, 8, 8, 8, 8, 8, 8, 8];
  const colCoords = [8, 8, 8, 8, 8, 8, 8, 8, 7, 5, 4, 3, 2, 1, 0];
  for (var i = 0; i < 15; i++) {
    modules[rowCoords[i]][colCoords[i]] = fmtBit(i);
  }
  // Bottom-left (bits 14..8) & Top-right (bits 7..0)
  for (var i = 0; i < 7; i++) {
    modules[size - 1 - i][8] = fmtBit(14 - i);
  }
  for (var i = 0; i < 8; i++) {
    modules[8][size - 8 + i] = fmtBit(7 - i);
  }

  return modules;
}

List<int> _reedSolomonEc(List<int> data, int ecCount) {
  // Build GF(256) tables with primitive polynomial 0x11D
  final exp = List<int>.filled(512, 0);
  final log = List<int>.filled(256, 0);
  var x = 1;
  for (var i = 0; i < 255; i++) {
    exp[i] = x;
    log[x] = i;
    x <<= 1;
    if ((x & 0x100) != 0) x ^= 0x11D;
  }
  for (var i = 255; i < 512; i++) {
    exp[i] = exp[i - 255];
  }

  int gfMul(int a, int b) => (a == 0 || b == 0) ? 0 : exp[log[a] + log[b]];

  // Generator polynomial of degree ecCount: prod_{i=0}^{ecCount-1} (x - alpha^i)
  var gen = <int>[1];
  for (var i = 0; i < ecCount; i++) {
    final next = List<int>.filled(gen.length + 1, 0);
    final root = exp[i];
    for (var j = 0; j < gen.length; j++) {
      next[j] ^= gen[j];
      next[j + 1] ^= gfMul(gen[j], root);
    }
    gen = next;
  }

  final rem = List<int>.filled(ecCount, 0);
  for (final byte in data) {
    final factor = byte ^ rem[0];
    for (var i = 0; i < ecCount - 1; i++) {
      rem[i] = rem[i + 1] ^ gfMul(gen[i + 1], factor);
    }
    rem[ecCount - 1] = gfMul(gen[ecCount], factor);
  }
  return rem;
}

// ---------------------------------------------------------------------------
// Minimal valid Grayscale PNG encoder (uncompressed DEFLATE stored blocks)
// + SisaBijakClaim tEXt metadata chunk
// ---------------------------------------------------------------------------

Uint8List _encodeMatrixToPng(
  List<List<bool>> matrix, {
  required int scale,
  required int quietZone,
  required String claimCode,
}) {
  final modules = matrix.length;
  final imgSize = (modules + quietZone * 2) * scale;

  // Raw scanlines: 1 filter byte (0) + imgSize grayscale pixels per row
  final rowLen = 1 + imgSize;
  final raw = Uint8List(rowLen * imgSize);
  for (var y = 0; y < imgSize; y++) {
    final rowOffset = y * rowLen;
    raw[rowOffset] = 0; // Filter type 0 (None)
    final mr = (y ~/ scale) - quietZone;
    for (var x = 0; x < imgSize; x++) {
      final mc = (x ~/ scale) - quietZone;
      final isDark =
          mr >= 0 &&
          mr < modules &&
          mc >= 0 &&
          mc < modules &&
          matrix[mr][mc];
      raw[rowOffset + 1 + x] = isDark ? 0x00 : 0xFF;
    }
  }

  final zlibData = _zlibStore(raw);
  final out = BytesBuilder(copy: false);

  // PNG signature
  out.add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

  // IHDR (width, height, bitDepth=8, colorType=0 grayscale, comp=0, filter=0, interlace=0)
  final ihdr = ByteData(13)
    ..setUint32(0, imgSize, Endian.big)
    ..setUint32(4, imgSize, Endian.big)
    ..setUint8(8, 8)
    ..setUint8(9, 0)
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  _writePngChunk(out, 'IHDR', ihdr.buffer.asUint8List());

  // IDAT
  _writePngChunk(out, 'IDAT', zlibData);

  // tEXt chunk with SisaBijakClaim\x00<code>
  final textPayload = BytesBuilder(copy: false)
    ..add(utf8.encode('SisaBijakClaim'))
    ..addByte(0)
    ..add(utf8.encode(claimCode));
  _writePngChunk(out, 'tEXt', textPayload.toBytes());

  // IEND
  _writePngChunk(out, 'IEND', Uint8List(0));

  return out.toBytes();
}

Uint8List _zlibStore(Uint8List raw) {
  final out = BytesBuilder(copy: false);
  // Zlib header (CM=8 deflate, CINFO=7, FCHECK valid -> 0x78 0x01)
  out.add(const [0x78, 0x01]);

  const maxBlock = 65535;
  var offset = 0;
  while (offset < raw.length) {
    final remaining = raw.length - offset;
    final len = remaining > maxBlock ? maxBlock : remaining;
    final isFinal = (offset + len) >= raw.length ? 1 : 0;
    out.addByte(isFinal); // BFINAL + BTYPE=00 (stored)
    out.addByte(len & 0xFF);
    out.addByte((len >> 8) & 0xFF);
    final nlen = (~len) & 0xFFFF;
    out.addByte(nlen & 0xFF);
    out.addByte((nlen >> 8) & 0xFF);
    out.add(Uint8List.sublistView(raw, offset, offset + len));
    offset += len;
  }

  // Adler-32 checksum
  var s1 = 1;
  var s2 = 0;
  for (final b in raw) {
    s1 = (s1 + b) % 65521;
    s2 = (s2 + s1) % 65521;
  }
  final adler = (s2 << 16) | s1;
  final adlerBytes = ByteData(4)..setUint32(0, adler, Endian.big);
  out.add(adlerBytes.buffer.asUint8List());

  return out.toBytes();
}

void _writePngChunk(BytesBuilder out, String type, Uint8List data) {
  final typeBytes = ascii.encode(type);
  final lenBytes = ByteData(4)..setUint32(0, data.length, Endian.big);
  out.add(lenBytes.buffer.asUint8List());
  out.add(typeBytes);
  out.add(data);

  final crc = _crc32(typeBytes, data);
  final crcBytes = ByteData(4)..setUint32(0, crc, Endian.big);
  out.add(crcBytes.buffer.asUint8List());
}

int _crc32(List<int> typeBytes, Uint8List data) {
  var crc = 0xFFFFFFFF;
  void update(int byte) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (0xEDB88320 ^ (crc >>> 1)) : (crc >>> 1);
    }
  }

  for (final b in typeBytes) {
    update(b);
  }
  for (final b in data) {
    update(b);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
