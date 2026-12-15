import 'package:laporin/features/claims/domain/claim.dart';

List<Claim> buildSeedClaims() {
  return [
    Claim(
      id: 1,
      itemId: 2,
      userId: 2,
      userName: 'Siti Rahayu',
      message: 'Gantungan kuncinya berbentuk huruf B warna biru, ada dua kunci motor dan satu kunci gembok kecil di ring yang sama.',
      status: ClaimStatus.pending,
      createdAt: DateTime(2026, 12, 14, 9, 30),
      updatedAt: DateTime(2026, 12, 14, 9, 30),
    ),
    Claim(
      id: 2,
      itemId: 2,
      userId: 3,
      userName: 'Andi Wijaya',
      message: 'Itu kunci motor saya yang hilang kemarin sore.',
      status: ClaimStatus.rejected,
      createdAt: DateTime(2026, 12, 13, 19, 10),
      updatedAt: DateTime(2026, 12, 14, 7, 45),
    ),
    Claim(
      id: 3,
      itemId: 4,
      userId: 1,
      userName: 'Budi Santoso',
      message: 'Botol saya ada stiker nama "Budi" di bagian bawah dan tutupnya sedikit penyok. Warna stainless doff.',
      status: ClaimStatus.pending,
      createdAt: DateTime(2026, 12, 11, 10, 15),
      updatedAt: DateTime(2026, 12, 11, 10, 15),
    ),
  ];
}
