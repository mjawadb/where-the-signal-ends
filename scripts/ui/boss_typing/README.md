Struktur Modular Minigame Spam Bos (Beat the Ads Typing Mechanic):

- `boss_level_config.gd`     -> Preset level kesulitan modular (`easy`, `medium`, `hard`, `extreme`) + pemilih otomatis per hari & sinyal.
- `typing_combo.gd`          -> Data 1 urutan huruf/kata (`RANDOM` / `WORD`) beserta progres indeks ketikan.
- `combo_generator.gd`       -> Pembuat kombinasi huruf acak & kata kantor tanpa huruf awal kembar di layar.
- `typing_engine.gd`         -> Engine input keyboard: lock target combo aktif, cocokkan huruf, reset saat salah ketik.
- `boss_score_tracker.gd`    -> Hitung skor, streak combo multiplier (`x1..x5`), cek target `min_score`, dan penalti stres (`0` jika tercapai).
- `boss_popup_card.gd`       -> Visual kartu popup dengan keycap dinamis (hijau/kuning/putih), bar waktu hidup, & animasi shake/tutup.
- `boss_anomaly_controller.gd` -> Anomali pergerakan kartu (`DRIFT`, `DVD_BOUNCE`, `ORBIT`) & `Glitch Scramble` untuk level tinggi.
- `../boss_popup_attack.gd`  -> Orkestrator UI tipis yang menyambungkan seluruh modul di atas dengan `GameManager` & shader layar.
