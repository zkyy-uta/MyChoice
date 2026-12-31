# Checkpoint 3 - Sprint C: Integrasi SAW dan Penjelasan AI

Status: selesai. Test SAW, value mapping, dan penjelasan lulus.

---

## 1. Yang dikerjakan

1. **Hasil mapping dipakai SAW tanpa rumus baru.**
   Rumus SAW tetap:
   - Benefit: `nilai / nilai maksimum`
   - Cost: `nilai minimum / nilai`
   - `skor = jumlah(normalized × bobot/100) × 100`
   Nilai categorical (5/1) dan boolean (1/0) masuk sebagai angka biasa lalu
   dinormalisasi sebagai Benefit. Bobot tetap 100% dan dibagi ulang bila ada
   kriteria yang tidak bisa dinilai.

2. **Preferensi diteruskan ke layar hasil.**
   `ResultScreen` menerima `preferences` (opsional) dari Create Decision.
   `DecisionExplanationService.prepare` menerima parameter yang sama.

3. **Teks prepared menyebut preferensi.**
   Bila ada preferensi, teks penjelasan mendapat paragraf tambahan:

   > Your preference — Learning Method: Online. Categorical criteria use match
   > scores: the matching choice gets 5 and other choices get 1 (higher is
   > better), so changing the preference changes the score and the ranking.

   Paragraf ini juga ditambahkan ke teks template database yang cocok, supaya
   pengguna tetap tahu pengaruh preferensinya.

4. **Prompt AI menyebut preferensi.**
   `AiAnalysisService.explain` menerima `preferences`. Prompt mengirim:
   - daftar preferensi pengguna, mis. `Learning Method = Online`,
   - aturan mapping: cocok = 5, lain = 1, selalu Benefit,
   - aturan bahwa angka mentah categorical di prompt adalah skor hasil
     mapping,
   - perintah menjelaskan bagaimana preferensi mengubah skor dan ranking,
     tanpa mengubah preferensi atau bobot.

   AI tetap tidak menghitung SAW dan tidak mengarang data. Skor mapping
   dihitung sistem.

5. **Cache penjelasan memuat preferensi.**
   Kunci cache `DecisionExplanationService` sekarang termasuk preferensi.
   Dua hasil dengan bobot sama tetapi preferensi berbeda tidak memakai teks
   yang sama.

## 2. File yang diubah

| File | Perubahan |
|---|---|
| `lib/features/decision_engine/data/services/decision_explanation_service.dart` | Parameter `preferences`, `preferenceSummary`, kunci cache, teks prepared/template |
| `lib/features/decision_engine/data/services/ai_analysis_service.dart` | Parameter `preferences`, blok preferensi dan aturan di prompt |
| `lib/screens/user/decision/result_screen.dart` | Field `preferences`, diteruskan ke `prepare` |
| `lib/screens/user/decision/create_decision_screen.dart` | Mengirim `preferences` ke `ResultScreen` |
| `test/decision_explanation_service_test.dart` | Dua test baru: teks prepared menyebut preferensi; AI menerima preferensi |

## 3. Cara cek

```bash
cd mychoice_app
flutter test test/value_mapping_saw_test.dart \
  test/decision_explanation_service_test.dart \
  test/template_signature_test.dart \
  test/saw_input_builder_test.dart \
  test/criterion_classifier_test.dart
```

Hasil: semua lulus (38 test bersama test widget preferensi).

## 4. Batasan

- Jalur AI nyata tidak dipanggil di checkpoint ini (tidak ada kunci provider di
  mesin ini). Yang diuji adalah service dengan AI palsu dan teks prepared.
- Halaman Detailed Analysis belum saya ubah tampilannya; teks penjelasan dari
  service dipakai seperti sebelumnya.
- What-If belum memakai perubahan preferensi. What-If tetap memakai matriks
  hasil mapping dari keputusan asli dan hanya mengubah bobot.
