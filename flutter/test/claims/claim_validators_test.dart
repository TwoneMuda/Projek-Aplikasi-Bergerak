import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/core/media/image_validation.dart';
import 'package:laporin/core/media/picked_image.dart';
import 'package:laporin/features/claims/presentation/claim_validators.dart';

void main() {
  test('pesan klaim wajib diisi', () {
    expect(validateClaimMessage(null), 'Pesan klaim wajib diisi');
    expect(validateClaimMessage(''), 'Pesan klaim wajib diisi');
    expect(validateClaimMessage('   '), 'Pesan klaim wajib diisi');
  });

  test('pesan klaim maksimal 1000 karakter', () {
    expect(validateClaimMessage('a' * 1000), isNull);
    expect(
      validateClaimMessage('a' * 1001),
      'Pesan klaim maksimal 1000 karakter',
    );
  });

  test('pesan klaim yang valid diterima', () {
    expect(
      validateClaimMessage('  Ada stiker nama di bagian bawah botol.  '),
      isNull,
    );
  });

  test('validasi foto bukti memakai aturan foto yang sama', () {
    expect(validateClaimEvidence(null), isNull);
    expect(
      validateClaimEvidence(
        PickedImage(bytes: Uint8List.fromList([1, 2, 3]), name: 'bukti.jpg'),
      ),
      isNull,
    );
    expect(
      validateClaimEvidence(
        PickedImage(bytes: Uint8List.fromList([1, 2, 3]), name: 'bukti.pdf'),
      ),
      'Format foto harus JPG, PNG, atau WEBP',
    );
    expect(
      validateClaimEvidence(
        PickedImage(bytes: Uint8List(maxImageBytes + 1), name: 'bukti.png'),
      ),
      'Ukuran foto maksimal 5 MB',
    );
  });
}
