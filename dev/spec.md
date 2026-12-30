# Wings: Spec Awal

Bagian 1 sampai 6 menjelaskan apa itu wings dan cara kerjanya. Bagian 7 sampai 10 berisi detail untuk pengerjaan, dan boleh dilewati saat pertama membaca.

## 1. Wings itu apa?

Coding agent seperti Claude Code dan Codex sering menulis kode Elixir yang kurang tepat. Agent bekerja lebih baik jika diberi aturan tertulis, tetapi menulis dan merawat aturan itu di setiap proyek merepotkan.

Wings mengerjakannya dengan satu perintah:

```
mix wings.sync
```

Wings melihat package apa saja yang dipakai proyekmu, lalu menyiapkan aturan yang cocok untuk agent.

Ada dua jenis aturan:

- **Guideline**: aturan pendek yang selalu dibaca agent. Contoh: "jangan pakai `String.to_atom/1` pada input user".
- **Skill**: panduan panjang yang dibaca agent hanya saat dibutuhkan. Contoh: cara menulis tes LiveView.

## 2. Contoh pemakaian

Kamu punya proyek Phoenix baru dari `phx.new`. Tambahkan wings ke `mix.exs`:

```elixir
{:wings, "~> 0.1", only: :dev, runtime: false}
```

Lalu jalankan:

```
mix deps.get
mix wings.sync
```

Wings menemukan Phoenix, LiveView, dan Ecto di proyekmu. Hasilnya:

```
proyek_kamu/
  AGENTS.md            semua guideline, dibaca Codex
  CLAUDE.md            satu baris: @AGENTS.md
  .agents/skills/      skill untuk Codex
  .claude/skills/      skill untuk Claude Code
```

`@AGENTS.md` berarti "baca juga file AGENTS.md". Jadi Claude Code dan Codex membaca aturan yang sama, dan kita hanya merawat satu file.

Commit semua file itu ke git, supaya satu tim memakai aturan yang sama.

Jalankan `mix wings.sync` lagi setelah kamu menambah package, memperbarui versi, atau mengubah aturan sendiri.

## 3. Dari mana aturannya berasal?

Dari tiga tempat, digabung dengan urutan ini:

1. **Aturan resmi Phoenix.** Phoenix 1.8 ke atas sudah membawa file aturan buatan timnya di `deps/phoenix/usage-rules/`. Wings membacanya langsung, sehingga selalu cocok dengan versi Phoenix di proyekmu.
2. **Aturan wings.** Kita tulis sendiri untuk melengkapi hal yang belum dibahas aturan resmi.
3. **Aturan kamu.** Kamu tulis di folder `.ai/` di proyekmu. Folder ini opsional.

Aturan resmi Phoenix disertakan penuh di `AGENTS.md`, sama seperti yang dilakukan `phx.new`. Isinya sudah cukup panjang, sekitar 386 baris di Phoenix 1.8.19.

Guideline wings yang paling besar adalah `engineering-principles`, sekitar 54 KB. Isinya sengaja lengkap, disusun untuk BEAM/OTP, dan menganggap setiap proyek sebagai sistem kritis. Akibatnya `AGENTS.md` di proyek `phx.new` berukuran sekitar 73 KB. Secara default, Codex hanya membaca **32 KiB** pertama, jadi wings menaikkan batas itu lewat `.codex/config.toml` (lihat bagian 8). Guideline lain harus pendek, dan penjelasan panjang masuk ke skill.

## 4. Aturan mana yang dipakai?

Wings membaca daftar dependency di `mix.exs`:

| Jika proyek punya | Aturan yang dipakai |
|---|---|
| apa pun | Elixir |
| `phoenix` | Phoenix |
| `phoenix_live_view` | LiveView |
| `ecto` atau `ecto_sql` | Ecto |
| `credo` | Credo |

Contoh:

- Proyek dari `mix new` hanya mendapat aturan Elixir.
- Proyek dari `phx.new` mendapat aturan Elixir, Phoenix, LiveView, dan Ecto.

Lima package ini adalah cakupan versi pertama.

## 5. Mengubah aturan sesuai kebutuhanmu

Semua perubahan ditulis di folder `.ai/`, lalu jalankan `mix wings.sync`.

**Menambah aturan khusus proyek.** Buat file baru di `.ai/project/guidelines/`:

```
.ai/project/guidelines/uang.md

Simpan nilai uang sebagai integer sen, jangan pernah float.
```

**Mengganti aturan bawaan.** Buat file dengan path yang sama. Contoh, untuk mengganti aturan Credo milik wings:

```
priv/ai/credo/guidelines/core.md.eex     aturan bawaan, di dalam package wings
.ai/credo/guidelines/core.md             aturan kamu, ini yang dipakai
```

**Menghapus aturan bawaan.** Buat file pengganti yang isinya kosong.

**Menambah skill.** Buat folder `.ai/project/skills/nama-skill/` berisi `SKILL.md`.

Jangan mengedit aturan wings langsung di `AGENTS.md`, karena akan tertimpa saat sync berikutnya. Wings hanya mengganti bagian di antara dua penanda ini:

```
<!-- wings:start -->
...
<!-- wings:end -->
```

Tulisanmu di luar penanda tidak disentuh.

## 6. Prinsip wings

**Hasilnya selalu sama.** Dua developer dengan kode proyek dan versi package yang sama mendapat file yang sama persis. Wings tidak mengajukan pertanyaan, tidak mengambil data dari internet, dan tidak memakai AI untuk membuat aturan.

**Bisa diperiksa di CI.** `mix wings.sync --check` tidak mengubah file. Perintah ini gagal jika ada yang lupa menjalankan sync.

**Tidak membuat ulang yang sudah ada.** Aturan Phoenix diambil dari Phoenix. Dokumentasi dibaca lewat `mix help` dan HexDocs. Kemampuan agent untuk berinteraksi dengan aplikasi Phoenix yang sedang berjalan diambil dari Tidewave (lihat bagian 9).

---

# Detail untuk pengerjaan

## 7. Isi package wings

Aturan bawaan disimpan per package:

```
priv/ai/
  elixir/
    guidelines/engineering-principles.md
    skills/commit/SKILL.md
    skills/squash-commit/SKILL.md
  phoenix/
    guidelines/core.md.eex        untuk semua versi
    guidelines/1.8.md.eex         hanya untuk Phoenix 1.8.x
    skills/phoenix-best-practices/SKILL.md
  phoenix_live_view/
  ecto/
  credo/
```

File guideline yang namanya bukan versi selalu dipakai. Jika ada beberapa, `core` lebih dulu, lalu sisanya menurut abjad.

Nama skill untuk package diawali topiknya, misalnya `phoenix-best-practices`. Skill umum seperti `commit` memakai nama pendek, karena user memanggilnya dengan `/commit`. Semua skill berakhir di satu folder yang sama, jadi namanya tidak boleh kembar.

File `.md` dipakai apa adanya. File `.md.eex` boleh berisi kondisi, seperti Blade di Laravel:

```
<%= if @packages["ecto"] do %>
Gunakan `Ecto.Multi` untuk beberapa operasi database yang harus berhasil bersama.
<% end %>
```

Blok kondisi harus diawali `<%=`. Dengan `<%`, isinya hilang dari hasil dan EEx hanya memberi peringatan, jadi sync harus menganggap peringatan itu sebagai error.

Data yang tersedia di template:

- `@packages`: package yang aktif beserta versinya. Jika versinya tidak diketahui, isinya `:unknown`.
- `@usage_rules`: aturan resmi yang disertakan, misalnya `"phoenix/elixir"`, supaya aturan wings tidak mengulanginya.

Pembagian kode:

| Modul | Tugas |
|---|---|
| `Mix.Tasks.Wings.Sync` | Menerima perintah dan menampilkan hasil |
| `Wings.Project` | Mencari package yang dipakai dan versinya |
| `Wings.Guidelines` | Mengumpulkan dan menggabungkan guideline |
| `Wings.Skills` | Mengumpulkan skill dan mencari yang sudah tidak dipakai |
| `Wings.Files` | Menulis file, atau hanya memeriksanya untuk `--check` |

## 8. Aturan kerja dan kasus khusus

### Membaca proyek

- Hanya dependency yang tertulis langsung di `mix.exs` yang dihitung. Dependency milik dependency diabaikan.
- Versi dibaca dari `mix.lock`. Jika tidak ada, misalnya dependency dari git, aturan khusus versi dilewati.
- Jika deps belum diunduh, sync berhenti dan meminta `mix deps.get`.
- Proyek umbrella belum didukung. Sync berhenti dengan pesan yang jelas.

### Menggabungkan guideline

- Urutan: Elixir, Phoenix, LiveView, Ecto, Credo, package lain dari `.ai/` menurut abjad, lalu `project`.
- Folder package di `.ai/` hanya dipakai jika package itu ada di `mix.exs`. Folder `elixir` dan `project` selalu dipakai.
- Aturan resmi Phoenix disertakan sesuai isinya: `ecto.md` jika ada Ecto, `liveview.md` jika ada LiveView, `html.md` jika ada `phoenix_html`, dan file lainnya selalu.
- Daftar file resmi dibaca saat sync, karena bisa berubah di versi Phoenix berikutnya.
- Isi aturan resmi tidak dijalankan sebagai EEx, karena memuat contoh kode `<%= ... %>`.
- Aturan resmi juga bisa diganti, misalnya lewat `.ai/phoenix/usage-rules/liveview.md`.
- Phoenix di bawah 1.8 tidak membawa aturan resmi. Sync tetap berjalan dengan aturan wings dan memberi tahu user.
- Jika `core.md` dan `core.md.eex` ada bersamaan di folder `.ai/` yang sama, sync berhenti karena tidak jelas mana yang dipakai.

### Menulis AGENTS.md

| Keadaan | Yang dilakukan wings |
|---|---|
| File belum ada | Membuat file |
| Sudah ada bagian wings | Mengganti isi bagian itu |
| Ada file, belum ada bagian wings | Menambahkannya di akhir |
| Penanda wings rusak atau ganda | Berhenti dengan pesan error |

### Menaikkan batas baca Codex

Codex berhenti membaca `AGENTS.md` setelah 32 KiB, kecuali batasnya dinaikkan. Wings memakai `.codex/config.toml` di proyek:

```toml
project_doc_max_bytes = 131072
```

- File belum ada: wings membuatnya.
- File sudah ada tetapi batasnya belum cukup: wings tidak mengubahnya dan menampilkan baris yang perlu ditambahkan, di atas semua judul `[tabel]`.
- Codex hanya membaca file ini jika proyeknya dipercaya (*trusted*). Sync selalu mengingatkan hal ini saat `AGENTS.md` lebih besar dari 32 KiB.
- Jika `AGENTS.md` melebihi 128 KiB, sync memberi peringatan.

Claude Code membaca seluruh file, tetapi menampilkan peringatan jika ukurannya lebih dari 40.000 karakter pada context window 200K.

### AGENTS.md buatan phx.new

`phx.new` sudah menulis aturan resmi Phoenix ke `AGENTS.md`, di antara penanda `usage-rules`. Agar aturan tidak muncul dua kali:

- Jika bagian itu hanya berisi aturan Phoenix, wings menggantinya dan memberi tahu user. Editan manual di dalam bagian itu ikut hilang.
- Jika bagian itu berisi aturan package lain, berarti proyek memakai tool `usage_rules`. Wings berhenti dan meminta user memilih salah satu.

### Menulis CLAUDE.md

- Belum ada: dibuat dengan isi `@AGENTS.md`.
- Sudah mengimpor `AGENTS.md`, atau berupa symlink ke sana: dibiarkan.
- Ada tetapi belum mengimpor: baris `@AGENTS.md` ditambahkan di antara penanda wings.

### Menulis skill

- Skill bawaan wings **disalin** ke proyek. Symlink ke `deps/` akan rusak di komputer lain, karena `deps/` tidak ikut di-commit.
- Skill dari `.ai/` dibuat sebagai **symlink**, supaya hasil editmu langsung berlaku. Jika sistem tidak mendukung symlink, skill disalin.
- Skill di `.ai/` dengan nama yang sama menggantikan skill bawaan.
- Skill salinan diberi tanda `managed-by: wings` di `metadata`. Wings hanya memperbarui atau menghapus skill bertanda itu dan symlink yang menunjuk ke `.ai/`.
- Jika namanya sama dengan skill yang kamu buat langsung di `.claude/skills` atau `.agents/skills`, wings berhenti dan tidak menimpanya.

### Menjaga hasil tetap sama

- Semua input dibaca dan diperiksa sebelum file pertama ditulis.
- Semua daftar diurutkan. Tidak ada tanggal atau path khusus komputer di hasilnya.
- File yang isinya tidak berubah tidak ditulis ulang.

## 9. Dokumentasi dan Tidewave

### Membaca dokumentasi, untuk semua proyek

Guideline Elixir meminta agent mencari dokumentasi dengan urutan ini. Tidak perlu server atau MCP.

1. **Sudah tahu nama modul atau fungsi dari package atau Elixir:** `mix help Jason.decode/2`. Dokumentasinya dibaca dari package yang terpasang, jadi versinya pasti cocok dan tidak perlu internet.
   - Jangan digabung dengan `compile`. Jika kode proyek sedang error, compile gagal dan dokumentasi package ikut tidak tampil.
   - Jika muncul `Could not load module`, jalankan `mix compile` sekali, lalu ulangi. Agent harus membaca pesannya, karena `mix help` tetap keluar dengan kode sukses.
   - Untuk kode proyek sendiri, baca langsung file sumbernya. Hasil `mix help` bisa basi jika kode belum di-compile ulang.
   - Tersedia sejak Elixir 1.19. Untuk versi sebelumnya: `mix run --no-compile --no-start -e 'require IEx.Helpers; IEx.Helpers.h(Jason.decode/2)'`.
2. **Mencari topik atau halaman panduan:** buka `https://hexdocs.pm/<package>/<versi>/llms.txt`, dengan versi dari `mix.lock`. Isinya daftar halaman dokumentasi dalam format Markdown.
3. **Jika alamat itu tidak ada:** buka `https://hexdocs.pm/<package>/llms.txt`. Isinya untuk versi terbaru, jadi agent harus mencocokkannya lagi dengan `mix help`.

Tidak semua package punya `llms.txt`. Contohnya, Phoenix 1.8.19 punya, tetapi Phoenix 1.8.0 dan Credo tidak.

Internet hanya dipakai agent saat bekerja. `mix wings.sync` tetap berjalan tanpa internet.

### Tidewave, untuk proyek Phoenix

Tidewave memungkinkan agent berinteraksi dengan aplikasi yang sedang berjalan: menjalankan kode, membaca log, membuka dokumentasi, dan mencari lokasi kode. Pemakaiannya opsional.

**Jika Tidewave terpasang**, wings:

- menambahkan guideline cara memakainya;
- mendaftarkan Tidewave di `.mcp.json` untuk Claude Code dan di `.codex/config.toml` untuk Codex, dengan alamat `http://localhost:4000/tidewave/mcp`.

Jika salah satu file konfigurasi itu sudah ada, wings tidak mengubahnya dan hanya menampilkan baris yang perlu ditambahkan. `--check` juga tidak memeriksanya, karena port tiap developer bisa berbeda.

**Jika tidak terpasang**, sync tetap berjalan dan menampilkan cara memasangnya. Wings tidak mengubah `mix.exs` atau `endpoint.ex`.

### Proyek tanpa Phoenix

Wings tidak menyarankan Tidewave di sini, karena harus memasang web server hanya untuk MCP. Agent cukup memakai `mix help` untuk dokumentasi dan `mix run -e '...'` untuk menjalankan kode.

## 10. Rencana pengerjaan

Urutan:

1. Siapkan `mix.exs`: dukung Elixir `~> 1.15` dan lengkapi informasi untuk Hex.
2. Cari package yang dipakai, lalu buat `AGENTS.md` dan `CLAUDE.md`.
3. Buat skill.
4. Tambahkan `--check`.
5. Tambahkan guideline dokumentasi dan hubungkan dengan Tidewave.
6. Lengkapi isi guideline dan skill untuk lima package.

Versi pertama selesai jika:

- Menjalankan sync dua kali tidak mengubah apa pun pada kali kedua.
- Proyek `mix new` hanya mendapat aturan Elixir.
- Proyek `phx.new` mendapat aturan Phoenix, LiveView, dan Ecto, tanpa ada yang muncul dua kali.
- Proyek `phx.new --no-ecto` tidak mendapat aturan Ecto.
- Menambah, mengganti, dan menghapus aturan lewat `.ai/` berfungsi.
- Tulisan dan skill buatan user tidak berubah.
- Skill wings yang tidak dipakai lagi ikut terhapus.
- `--check` gagal jika hasilnya usang, dan tidak menulis file.
- Contoh kode `<%= ... %>` dari aturan Phoenix muncul utuh di `AGENTS.md`.

Belum dikerjakan di versi pertama:

- server MCP buatan sendiri
- proyek umbrella
- agent selain Claude Code dan Codex
- pemasangan otomatis dengan Igniter
- aturan resmi dari package selain Phoenix

Masih perlu diputuskan: guideline dan skill apa yang wajib ada untuk tiap package. Ini baru dibutuhkan di langkah 6.
