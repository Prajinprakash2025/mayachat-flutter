import 'dart:convert';
import 'dart:typed_data';

/// Standard DES-ECB (PKCS5/PKCS7 padded) decoder for JioSaavn `encrypted_media_url`.
/// Returns the direct `https://aac.saavncdn.com/..._320.mp4` audio stream URL.
String decryptSaavnMediaUrl(String encryptedBase64) {
  final keyBytes = utf8.encode('38346591');
  final cipherBytes = base64Decode(encryptedBase64.trim());
  if (cipherBytes.isEmpty || cipherBytes.length % 8 != 0) {
    return '';
  }

  final subKeys = _generateSubKeys(keyBytes);
  final out = Uint8List(cipherBytes.length);
  for (int offset = 0; offset < cipherBytes.length; offset += 8) {
    final block = _desBlockDecrypt(cipherBytes.sublist(offset, offset + 8), subKeys);
    out.setRange(offset, offset + 8, block);
  }

  // Strip PKCS5/PKCS7 padding
  final pad = out.last;
  final end = (pad >= 1 && pad <= 8) ? out.length - pad : out.length;
  final decoded = utf8.decode(out.sublist(0, end), allowMalformed: true).trim();
  return decoded.replaceAll('_96.mp4', '_320.mp4');
}

const List<int> _pc1 = [
  57, 49, 41, 33, 25, 17, 9, 1, 58, 50, 42, 34, 26, 18,
  10, 2, 59, 51, 43, 35, 27, 19, 11, 3, 60, 52, 44, 36,
  63, 55, 47, 39, 31, 23, 15, 7, 62, 54, 46, 38, 30, 22,
  14, 6, 61, 53, 45, 37, 29, 21, 13, 5, 28, 20, 12, 4,
];

const List<int> _pc2 = [
  14, 17, 11, 24, 1, 5, 3, 28, 15, 6, 21, 10, 23, 19, 12, 4,
  26, 8, 16, 7, 27, 20, 13, 2, 41, 52, 31, 37, 47, 55, 30, 40,
  51, 45, 33, 48, 44, 49, 39, 56, 34, 53, 46, 42, 50, 36, 29, 32,
];

const List<int> _shifts = [1, 1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1];

const List<int> _ip = [
  58, 50, 42, 34, 26, 18, 10, 2, 60, 52, 44, 36, 28, 20, 12, 4,
  62, 54, 46, 38, 30, 22, 14, 6, 64, 56, 48, 40, 32, 24, 16, 8,
  57, 49, 41, 33, 25, 17, 9, 1, 59, 51, 43, 35, 27, 19, 11, 3,
  61, 53, 45, 37, 29, 21, 13, 5, 63, 55, 47, 39, 31, 23, 15, 7,
];

const List<int> _fp = [
  40, 8, 48, 16, 56, 24, 64, 32, 39, 7, 47, 15, 55, 23, 63, 31,
  38, 6, 46, 14, 54, 22, 62, 30, 37, 5, 45, 13, 53, 21, 61, 29,
  36, 4, 44, 12, 52, 20, 60, 28, 35, 3, 43, 11, 51, 19, 59, 27,
  34, 2, 42, 10, 50, 18, 58, 26, 33, 1, 41, 9, 49, 17, 57, 25,
];

const List<int> _e = [
  32, 1, 2, 3, 4, 5, 4, 5, 6, 7, 8, 9,
  8, 9, 10, 11, 12, 13, 12, 13, 14, 15, 16, 17,
  16, 17, 18, 19, 20, 21, 20, 21, 22, 23, 24, 25,
  24, 25, 26, 27, 28, 29, 28, 29, 30, 31, 32, 1,
];

const List<int> _p = [
  16, 7, 20, 21, 29, 12, 28, 17, 1, 15, 23, 26, 5, 18, 31, 10,
  2, 8, 24, 14, 32, 27, 3, 9, 19, 13, 30, 6, 22, 11, 4, 25,
];

const List<List<int>> _sBoxes = [
  [14, 4, 13, 1, 2, 15, 11, 8, 3, 10, 6, 12, 5, 9, 0, 7, 0, 15, 7, 4, 14, 2, 13, 1, 10, 6, 12, 11, 9, 5, 3, 8, 4, 1, 14, 8, 13, 6, 2, 11, 15, 12, 9, 7, 3, 10, 5, 0, 15, 12, 8, 2, 4, 9, 1, 7, 5, 11, 3, 14, 10, 0, 6, 13],
  [15, 1, 8, 14, 6, 11, 3, 4, 9, 7, 2, 13, 12, 0, 5, 10, 3, 13, 4, 7, 15, 2, 8, 14, 12, 0, 1, 10, 6, 9, 11, 5, 0, 14, 7, 11, 10, 4, 13, 1, 5, 8, 12, 6, 9, 3, 2, 15, 13, 8, 10, 1, 3, 15, 4, 2, 11, 6, 7, 12, 0, 5, 14, 9],
  [10, 0, 9, 14, 6, 3, 15, 5, 1, 13, 12, 7, 11, 4, 2, 8, 13, 7, 0, 9, 3, 4, 6, 10, 2, 8, 5, 14, 12, 11, 15, 1, 13, 6, 4, 9, 8, 15, 3, 0, 11, 1, 2, 12, 5, 10, 14, 7, 1, 10, 13, 0, 6, 9, 8, 7, 4, 15, 14, 3, 11, 5, 2, 12],
  [7, 13, 14, 3, 0, 6, 9, 10, 1, 2, 8, 5, 11, 12, 4, 15, 13, 8, 11, 5, 6, 15, 0, 3, 4, 7, 2, 12, 1, 10, 14, 9, 10, 6, 9, 0, 12, 11, 7, 13, 15, 1, 3, 14, 5, 2, 8, 4, 3, 15, 0, 6, 10, 1, 13, 8, 9, 4, 5, 11, 12, 7, 2, 14],
  [2, 12, 4, 1, 7, 10, 11, 6, 8, 5, 3, 15, 13, 0, 14, 9, 14, 11, 2, 12, 4, 7, 13, 1, 5, 0, 15, 10, 3, 9, 8, 6, 4, 2, 1, 11, 10, 13, 7, 8, 15, 9, 12, 5, 6, 3, 0, 14, 11, 8, 12, 7, 1, 14, 2, 13, 6, 15, 0, 9, 10, 4, 5, 3],
  [12, 1, 10, 15, 9, 2, 6, 8, 0, 13, 3, 4, 14, 7, 5, 11, 10, 15, 4, 2, 7, 12, 9, 5, 6, 1, 13, 14, 0, 11, 3, 8, 9, 14, 15, 5, 2, 8, 12, 3, 7, 0, 4, 10, 1, 13, 11, 6, 4, 3, 2, 12, 9, 5, 15, 10, 11, 14, 1, 7, 6, 0, 8, 13],
  [4, 11, 2, 14, 15, 0, 8, 13, 3, 12, 9, 7, 5, 10, 6, 1, 13, 0, 11, 7, 4, 9, 1, 10, 14, 3, 5, 12, 2, 15, 8, 6, 1, 4, 11, 13, 12, 3, 7, 14, 10, 15, 6, 8, 0, 5, 9, 2, 6, 11, 13, 8, 1, 4, 10, 7, 9, 5, 0, 15, 14, 2, 3, 12],
  [13, 2, 8, 4, 6, 15, 11, 1, 10, 9, 3, 14, 5, 0, 12, 7, 1, 15, 13, 8, 10, 3, 7, 4, 12, 5, 6, 11, 0, 14, 9, 2, 7, 11, 4, 1, 9, 12, 14, 2, 0, 6, 10, 13, 15, 3, 5, 8, 2, 1, 14, 7, 4, 10, 8, 13, 15, 12, 9, 0, 3, 5, 6, 11],
];

int _getBit(List<int> bytes, int bit1Based) {
  final idx = bit1Based - 1;
  return (bytes[idx >> 3] >> (7 - (idx & 7))) & 1;
}

void _setBit(Uint8List bytes, int bit1Based, int val) {
  final idx = bit1Based - 1;
  if (val == 1) {
    bytes[idx >> 3] |= 1 << (7 - (idx & 7));
  }
}

Uint8List _permute(List<int> src, List<int> table) {
  final out = Uint8List((table.length + 7) >> 3);
  for (int i = 0; i < table.length; i++) {
    _setBit(out, i + 1, _getBit(src, table[i]));
  }
  return out;
}

int _leftRotate28(int val, int shift) {
  return ((val << shift) | (val >> (28 - shift))) & 0x0FFFFFFF;
}

List<Uint8List> _generateSubKeys(List<int> key8) {
  final cd = _permute(key8, _pc1);
  int c = 0;
  int d = 0;
  for (int i = 1; i <= 28; i++) {
    c = (c << 1) | _getBit(cd, i);
    d = (d << 1) | _getBit(cd, i + 28);
  }
  final keys = <Uint8List>[];
  for (int round = 0; round < 16; round++) {
    c = _leftRotate28(c, _shifts[round]);
    d = _leftRotate28(d, _shifts[round]);
    final combined = Uint8List(7);
    for (int i = 0; i < 28; i++) {
      _setBit(combined, i + 1, (c >> (27 - i)) & 1);
      _setBit(combined, i + 29, (d >> (27 - i)) & 1);
    }
    keys.add(_permute(combined, _pc2));
  }
  return keys;
}

int _feistel(int r, Uint8List subKey) {
  final rBytes = Uint8List(4)
    ..[0] = (r >> 24) & 0xFF
    ..[1] = (r >> 16) & 0xFF
    ..[2] = (r >> 8) & 0xFF
    ..[3] = r & 0xFF;
  final expanded = _permute(rBytes, _e);
  for (int i = 0; i < 6; i++) {
    expanded[i] ^= subKey[i];
  }
  int sOut = 0;
  for (int box = 0; box < 8; box++) {
    final base = box * 6 + 1;
    final b1 = _getBit(expanded, base);
    final b2 = _getBit(expanded, base + 1);
    final b3 = _getBit(expanded, base + 2);
    final b4 = _getBit(expanded, base + 3);
    final b5 = _getBit(expanded, base + 4);
    final b6 = _getBit(expanded, base + 5);
    final row = (b1 << 1) | b6;
    final col = (b2 << 3) | (b3 << 2) | (b4 << 1) | b5;
    sOut = (sOut << 4) | _sBoxes[box][row * 16 + col];
  }
  final sBytes = Uint8List(4)
    ..[0] = (sOut >> 24) & 0xFF
    ..[1] = (sOut >> 16) & 0xFF
    ..[2] = (sOut >> 8) & 0xFF
    ..[3] = sOut & 0xFF;
  final permuted = _permute(sBytes, _p);
  return (permuted[0] << 24) | (permuted[1] << 16) | (permuted[2] << 8) | permuted[3];
}

Uint8List _desBlockDecrypt(List<int> block8, List<Uint8List> subKeys) {
  final ip = _permute(block8, _ip);
  int l = (ip[0] << 24) | (ip[1] << 16) | (ip[2] << 8) | ip[3];
  int r = (ip[4] << 24) | (ip[5] << 16) | (ip[6] << 8) | ip[7];

  for (int round = 15; round >= 0; round--) {
    final prevR = r;
    r = l ^ _feistel(r, subKeys[round]);
    l = prevR;
  }

  final preOut = Uint8List(8)
    ..[0] = (r >> 24) & 0xFF
    ..[1] = (r >> 16) & 0xFF
    ..[2] = (r >> 8) & 0xFF
    ..[3] = r & 0xFF
    ..[4] = (l >> 24) & 0xFF
    ..[5] = (l >> 16) & 0xFF
    ..[6] = (l >> 8) & 0xFF
    ..[7] = l & 0xFF;
  return _permute(preOut, _fp);
}
