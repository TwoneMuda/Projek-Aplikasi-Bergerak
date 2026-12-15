import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:laporin/features/reports/domain/picked_image.dart';
import 'package:laporin/features/reports/presentation/report_validators.dart';

void main() {
  test('judul wajib diisi dan maksimal 255 karakter', () {
    expect(validateReportTitle(''), 'Judul wajib diisi');
    expect(validateReportTitle('   '), 'Judul wajib diisi');
    expect(validateReportTitle('a' * 256), 'Judul maksimal 255 karakter');
    expect(validateReportTitle('Dompet hitam'), isNull);
  });

  test('deskripsi wajib diisi dan maksimal 5000 karakter', () {
    expect(validateReportDescription(''), 'Deskripsi wajib diisi');
    expect(
      validateReportDescription('a' * 5001),
      'Deskripsi maksimal 5000 karakter',
    );
    expect(validateReportDescription('Berwarna cokelat'), isNull);
  });

  test('lokasi wajib diisi dan maksimal 255 karakter', () {
    expect(validateReportLocation(''), 'Lokasi wajib diisi');
    expect(validateReportLocation('a' * 256), 'Lokasi maksimal 255 karakter');
    expect(validateReportLocation('Kantin Gedung B'), isNull);
  });

  test('foto opsional dan menerima format yang diizinkan', () {
    expect(validateReportImage(null), isNull);
    expect(
      validateReportImage(PickedImage(bytes: Uint8List(8), name: 'FOTO.JPG')),
      isNull,
    );
    expect(
      validateReportImage(PickedImage(bytes: Uint8List(8), name: 'foto.jpeg')),
      isNull,
    );
    expect(
      validateReportImage(PickedImage(bytes: Uint8List(8), name: 'foto.png')),
      isNull,
    );
    expect(
      validateReportImage(PickedImage(bytes: Uint8List(8), name: 'foto.webp')),
      isNull,
    );
  });

  test('foto menolak format di luar JPG, PNG, dan WEBP', () {
    expect(
      validateReportImage(PickedImage(bytes: Uint8List(8), name: 'foto.gif')),
      'Format foto harus JPG, PNG, atau WEBP',
    );
    expect(
      validateReportImage(PickedImage(bytes: Uint8List(8), name: 'foto')),
      'Format foto harus JPG, PNG, atau WEBP',
    );
  });

  test('foto menolak ukuran lebih dari 5 MB', () {
    expect(
      validateReportImage(
        PickedImage(
          bytes: Uint8List(maxReportImageBytes + 1),
          name: 'besar.jpg',
        ),
      ),
      'Ukuran foto maksimal 5 MB',
    );
    expect(
      validateReportImage(
        PickedImage(bytes: Uint8List(maxReportImageBytes), name: 'pas.jpg'),
      ),
      isNull,
    );
  });
}
