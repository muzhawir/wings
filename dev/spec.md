# Wings

- [Pengenalan](#pengenalan)
    - [Guideline dan skill](#guideline-dan-skill)
    - [Prinsip wings](#prinsip-wings)
- [Instalasi](#instalasi)
    - [Menyiapkan agent](#menyiapkan-agent)
    - [Memperbarui hasil sync](#memperbarui-hasil-sync)
    - [Memeriksa hasil di CI](#memeriksa-hasil-di-ci)
- [Cara kerja](#cara-kerja)
    - [Langkah demi langkah](#langkah-demi-langkah)
    - [Contoh: proyek dari phx.new](#contoh-proyek-dari-phxnew)
    - [Saat agent bekerja](#saat-agent-bekerja)
- [Guideline](#guideline)
    - [Guideline yang tersedia](#guideline-yang-tersedia)
    - [Guideline resmi Phoenix](#guideline-resmi-phoenix)
    - [Menambah guideline](#menambah-guideline)
    - [Mengganti guideline bawaan](#mengganti-guideline-bawaan)
    - [Menghapus guideline bawaan](#menghapus-guideline-bawaan)
    - [Memakai kondisi di guideline](#memakai-kondisi-di-guideline)
    - [Ukuran guideline](#ukuran-guideline)
- [Skill](#skill)
    - [Skill yang tersedia](#skill-yang-tersedia)
    - [Menambah skill](#menambah-skill)
    - [Mengganti skill bawaan](#mengganti-skill-bawaan)
- [Membaca dokumentasi](#membaca-dokumentasi)
- [Tidewave](#tidewave)
    - [Tool yang tersedia](#tool-yang-tersedia)
    - [Mendaftarkan Tidewave](#mendaftarkan-tidewave)
    - [Proyek tanpa Phoenix](#proyek-tanpa-phoenix)

Detail untuk pengerjaan:

- [Aturan sync](#aturan-sync)
    - [Membaca proyek](#membaca-proyek)
    - [Menggabungkan guideline](#menggabungkan-guideline)
    - [Menulis AGENTS.md](#menulis-agentsmd)
    - [Menulis CLAUDE.md](#menulis-claudemd)
    - [Menulis skill](#menulis-skill)
    - [Menulis konfigurasi agent](#menulis-konfigurasi-agent)
    - [Jika tujuan berupa symlink](#jika-tujuan-berupa-symlink)
    - [Menjaga hasil tetap sama](#menjaga-hasil-tetap-sama)
- [Aturan bawaan](#aturan-bawaan)
    - [Struktur folder aturan](#struktur-folder-aturan)
    - [Penamaan](#penamaan)
    - [Versi skill](#versi-skill)
- [Arsitektur](#arsitektur)
    - [Struktur kode](#struktur-kode)
    - [Data yang mengalir](#data-yang-mengalir)
    - [Fungsi utama](#fungsi-utama)
    - [Penanganan kesalahan](#penanganan-kesalahan)
    - [Catatan teknis](#catatan-teknis)
- [Pengujian](#pengujian)
- [Rencana pengerjaan](#rencana-pengerjaan)
    - [Urutan pengerjaan](#urutan-pengerjaan)
    - [Syarat selesai](#syarat-selesai)
    - [Di luar versi pertama](#di-luar-versi-pertama)
    - [Yang masih perlu diputuskan](#yang-masih-perlu-diputuskan)

## Pengenalan

Coding agent seperti Claude Code dan Codex sering menulis kode Elixir yang kurang tepat. Agent bekerja lebih baik jika diberi aturan tertulis, tetapi menulis dan merawat aturan itu di setiap proyek merepotkan.

Wings mengerjakannya dengan satu perintah, `mix wings.sync`. Wings melihat package apa saja yang dipakai proyekmu, lalu menyiapkan aturan yang cocok untuk agent. Aturannya berasal dari tiga tempat: aturan resmi buatan tim Phoenix, aturan buatan wings, dan aturan yang kamu tulis sendiri.

> [!NOTE]
> Dokumen ini adalah rencana. `mix wings.sync` belum ada, dan semua yang dijelaskan di sini masih bisa berubah.

### Guideline dan skill

Wings menyiapkan dua jenis aturan: **guideline** dan **skill**.

**Guideline** selalu dibaca agent, sejak sesi dimulai. Isinya aturan pendek yang berlaku di seluruh kode, misalnya "jangan pakai `String.to_atom/1` pada input user".

**Skill** hanya dibaca saat dibutuhkan. Isinya panduan panjang untuk satu pekerjaan, misalnya cara menulis tes LiveView.

| | Guideline | Skill |
|---|---|---|
| **Kapan dibaca** | Selalu, di awal sesi | Saat pekerjaannya cocok |
| **Cakupan** | Luas, berlaku di seluruh kode | Sempit, untuk satu pekerjaan |
| **Panjang** | Pendek | Boleh panjang |
| **Contoh** | Larangan memakai `String.to_atom/1` pada input user | Cara menulis tes LiveView |
| **Ditulis ke** | `AGENTS.md` | `.agents/skills/` dan `.claude/skills/` |

Alasan pembagian ini adalah context. Guideline memenuhi context di setiap sesi, sedangkan isi skill baru dimuat saat diperlukan.

### Prinsip wings

**Hasilnya selalu sama.** Dua developer dengan kode proyek dan versi package yang sama mendapat file yang sama persis. Wings tidak mengajukan pertanyaan, tidak mengambil data dari internet, dan tidak memakai AI untuk membuat aturan.

**Bisa diperiksa di CI.** `mix wings.sync --check` tidak mengubah file. Perintah ini gagal jika ada yang lupa menjalankan sync.

**Tidak membuat ulang yang sudah ada.** Aturan Phoenix diambil dari Phoenix. Dokumentasi dibaca lewat `mix help` dan HexDocs. Kemampuan agent untuk berinteraksi dengan aplikasi Phoenix yang sedang berjalan diambil dari [Tidewave](#tidewave).

## Instalasi

Tambahkan wings ke `mix.exs`:

```elixir
def deps do
  [
    {:wings, "~> 0.1", only: :dev, runtime: false}
  ]
end
```

Lalu unduh dependency dan jalankan sync:

```shell
mix deps.get
mix wings.sync
```

Contoh tampilannya di proyek Phoenix baru dari `phx.new`:

```
Package: elixir, phoenix 1.8.19, phoenix_live_view 1.2.0, ecto 3.13.0

* membuat    CLAUDE.md
* mengubah   AGENTS.md
* membuat    .agents/skills/git-commit/SKILL.md
* membuat    .claude/skills/git-commit/SKILL.md
* membuat    .codex/config.toml

Catatan: AGENTS.md lebih besar dari 32 KiB. Codex hanya membacanya penuh jika proyek ini dipercaya (trusted).
```

Contoh ini menunjukkan bentuknya, dan tidak memuat semua skill. Pesan sebenarnya ditulis dalam bahasa Inggris, sama seperti README.

Hasilnya:

```
proyek_kamu/
  AGENTS.md            semua guideline, dibaca Codex
  CLAUDE.md            satu baris: @AGENTS.md
  .agents/skills/      skill untuk Codex
  .claude/skills/      skill untuk Claude Code
  .codex/config.toml   menaikkan batas baca Codex
```

Jika `AGENTS.md` sudah ada, wings hanya mengganti bagian di antara penanda miliknya. Tulisanmu di luar penanda tidak disentuh:

```
<!-- wings:start -->
...
<!-- wings:end -->
```

> [!IMPORTANT]
> Commit semua file hasil sync ke git, supaya satu tim memakai aturan yang sama. Agent tetap mendapat aturan walaupun wings tidak terpasang di komputer itu.

### Menyiapkan agent

Versi pertama mendukung Claude Code dan Codex. Keduanya membaca guideline yang sama, jadi kita hanya merawat satu file.

| Agent | Guideline | Skill | Konfigurasi |
|---|---|---|---|
| Claude Code | `CLAUDE.md`, yang mengimpor `AGENTS.md` | `.claude/skills/` | `.mcp.json`, hanya jika memakai Tidewave |
| Codex | `AGENTS.md` | `.agents/skills/` | `.codex/config.toml` |

**Claude Code** tidak memerlukan langkah tambahan. Baris `@AGENTS.md` di `CLAUDE.md` berarti "baca juga file AGENTS.md".

**Codex** hanya membaca `.codex/config.toml` jika proyeknya dipercaya (*trusted*). Tanpa itu, Codex berhenti membaca `AGENTS.md` setelah 32 KiB. Lihat [Ukuran guideline](#ukuran-guideline).

### Memperbarui hasil sync

Jalankan `mix wings.sync` lagi setiap kali package, versi, atau isi `.ai/` berubah:

```mermaid
flowchart LR
  change["Package, versi, atau .ai/ berubah"] --> sync["mix wings.sync"]
  sync --> review["Periksa git diff"]
  review --> commit["Commit hasilnya"]
  commit --> ci{"CI: mix wings.sync --check"}
  ci -->|lolos| merge["Merge"]
  ci -->|usang| sync
```

| Kejadian | Yang kamu lakukan |
|---|---|
| Pertama kali memasang wings | `mix deps.get`, `mix wings.sync`, lalu commit |
| Menambah atau menghapus package | Jalankan sync lagi. Aturan package itu ikut muncul atau hilang |
| Memperbarui Phoenix | Jalankan sync lagi. Aturan resminya ikut versi baru |
| Memperbarui wings | Jalankan sync lagi, lalu periksa perubahan aturannya di `git diff` |
| Mengubah guideline di `.ai/` | Jalankan sync lagi, karena isinya disalin ke `AGENTS.md` |
| Mengubah isi skill di `.ai/` | Tidak perlu sync, karena skill itu berupa symlink. Di sistem tanpa symlink, jalankan sync lagi |
| Menambah atau menghapus skill di `.ai/` | Jalankan sync lagi |
| Anggota tim baru melakukan clone | Tidak perlu apa-apa, file hasilnya sudah ada di git |

### Memeriksa hasil di CI

Tambahkan `mix wings.sync --check` ke CI, supaya perubahan yang lupa di-sync tidak ikut ter-merge:

```yaml
- run: mix deps.get
- run: mix wings.sync --check
  env:
    MIX_ENV: dev
```

Jika ada file yang usang, perintah ini gagal dengan kode keluar 1 dan menyebut filenya:

```
$ mix wings.sync --check
** (Mix) File berikut usang. Jalankan mix wings.sync, lalu commit hasilnya:
  AGENTS.md
```

> [!NOTE]
> `MIX_ENV: dev` wajib jika CI memakai `MIX_ENV: test`. Wings dipasang dengan `only: :dev`, jadi perintahnya tidak ditemukan di environment lain.

Sync tidak memerlukan kode proyek yang berhasil di-compile. Mix hanya menyiapkan dependency, lalu menjalankan perintahnya.

## Cara kerja

Wings adalah **generator file**. Wings membaca proyekmu, menyusun aturan yang cocok, menulisnya sebagai file biasa, lalu selesai.

```mermaid
flowchart LR
  subgraph input["Yang dibaca"]
    mix["mix.exs dan mix.lock"]
    phx["deps/phoenix/usage-rules/"]
    priv["priv/ai/ di package wings"]
    ai[".ai/ di proyekmu"]
  end
  sync["mix wings.sync"]
  subgraph output["Yang ditulis"]
    agents["AGENTS.md"]
    claude["CLAUDE.md"]
    skills[".claude/skills/ dan .agents/skills/"]
    config[".codex/config.toml dan .mcp.json"]
  end
  mix --> sync
  phx --> sync
  priv --> sync
  ai --> sync
  sync --> agents
  sync --> claude
  sync --> skills
  sync --> config
```

Tiga hal yang perlu diingat:

- **Wings bukan server dan tidak berjalan di latar belakang.** Wings hanya bekerja saat kamu menjalankan perintahnya.
- **Wings tidak ikut ke production.** Package ini dipasang dengan `only: :dev, runtime: false`, dan aplikasimu tidak dijalankan saat sync.
- **Agent tidak pernah memanggil wings.** Agent hanya membaca file hasilnya.

### Langkah demi langkah

Satu kali `mix wings.sync` melewati tiga tahap: membaca, menyusun rencana, lalu menulis.

```mermaid
flowchart TD
  start(["mix wings.sync"]) --> read["1. Kenali proyek: package dan versinya"]
  read --> pick["2. Pilih aturan yang cocok"]
  pick --> merge["3. Ganti aturan bawaan dengan versi dari .ai/"]
  merge --> render["4. Proses template .md.eex"]
  render --> plan["5. Susun rencana: file apa, isinya apa"]
  plan --> valid{"Ada masalah?"}
  valid -->|ya| stop(["Berhenti, tidak ada file yang berubah"])
  valid -->|tidak| mode{"Memakai --check?"}
  mode -->|tidak| write["6. Tulis file yang isinya berbeda"]
  write --> done(["Tampilkan ringkasan"])
  mode -->|ya| diff{"Ada yang berbeda?"}
  diff -->|tidak| ok(["Berhasil"])
  diff -->|ya| fail(["Gagal, tampilkan file yang usang"])
```

1. **Kenali proyek.** Wings membaca daftar dependency dari `mix.exs` dan versinya dari `mix.lock`.
2. **Pilih aturan.** Tiap package yang dikenal punya satu folder aturan. Folder yang package-nya tidak kamu pakai dilewati.
3. **Terapkan perubahanmu.** File di `.ai/` dengan path yang sama menggantikan aturan bawaan. File dengan path baru ditambahkan.
4. **Proses template.** File `.md.eex` boleh berisi kondisi, misalnya "tampilkan hanya jika ada Ecto". File `.md` dipakai apa adanya.
5. **Susun rencana.** Wings membandingkan hasilnya dengan file yang sudah ada, dan memeriksa semua masalah di tahap ini.
6. **Tulis.** File baru ditulis setelah seluruh rencana lolos pemeriksaan. File yang isinya sama tidak disentuh.

Rencana disusun lengkap sebelum file pertama ditulis. Jadi kesalahan pada aturanmu tidak meninggalkan proyek dalam keadaan setengah jadi.

### Contoh: proyek dari phx.new

| Tahap | Hasil |
|---|---|
| Dependency yang ditemukan | `phoenix`, `phoenix_html`, `phoenix_live_view`, `ecto_sql`, dan lainnya |
| Folder aturan yang aktif | `elixir`, `phoenix`, `phoenix_live_view`, `ecto` |
| Aturan resmi Phoenix yang ikut | `elixir.md`, `phoenix.md`, `ecto.md`, `html.md`, `liveview.md` |
| Dilewati | `credo`, karena tidak ada di `mix.exs` |

Susunan `AGENTS.md` yang dihasilkan:

```
(tulisan dari phx.new di luar penanda usage-rules, tidak disentuh)

<!-- wings:start -->
aturan elixir              dari wings
aturan resmi phoenix       dari deps/phoenix/usage-rules/
aturan phoenix             dari wings
aturan phoenix_live_view   dari wings
aturan ecto                dari wings
aturan proyekmu            dari .ai/project/guidelines/
<!-- wings:end -->
```

### Saat agent bekerja

Setelah hasil sync ada di proyek, agent memakainya tanpa bantuan wings:

```mermaid
sequenceDiagram
  actor Dev as Developer
  participant Agent as Claude Code atau Codex
  participant Rules as AGENTS.md
  participant Skill as Folder skills
  Dev->>Agent: Membuka sesi di proyek
  Agent->>Rules: Membaca semua guideline
  Agent->>Skill: Membaca nama dan deskripsi tiap skill
  Dev->>Agent: "Buatkan tes untuk halaman ini"
  Agent->>Skill: Membaca isi skill yang cocok
  Agent-->>Dev: Kode yang mengikuti aturan
```

## Guideline

Guideline adalah file aturan yang digabung menjadi satu di `AGENTS.md` dan dibaca agent di setiap sesi. Isinya kebiasaan penting, larangan, dan pola yang berlaku untuk package yang kamu pakai.

Guideline digabung dari tiga sumber, dengan urutan ini:

1. **Aturan resmi Phoenix**, dibaca langsung dari Phoenix yang terpasang.
2. **Aturan wings**, untuk melengkapi hal yang belum dibahas aturan resmi.
3. **Aturan kamu**, dari folder `.ai/` di proyekmu. Folder ini opsional.

### Guideline yang tersedia

Wings memilih guideline dari daftar dependency di `mix.exs`. Lima package ini adalah cakupan versi pertama:

| Package | Dipakai jika proyek punya | Folder aturan | Keadaan sekarang |
|---|---|---|---|
| Elixir | apa pun | `elixir` | `engineering-principles` sudah ada |
| Phoenix | `phoenix` | `phoenix` | Belum ditulis |
| LiveView | `phoenix_live_view` | `phoenix_live_view` | Belum ditulis |
| Ecto | `ecto` atau `ecto_sql` | `ecto` | Belum ditulis |
| Credo | `credo` | `credo` | Belum ditulis |

Contoh:

- Proyek dari `mix new` hanya mendapat aturan Elixir.
- Proyek dari `phx.new` mendapat aturan Elixir, Phoenix, LiveView, dan Ecto.

Guideline bernama `core` berlaku untuk semua versi package. Guideline bernama versi, misalnya `1.8`, hanya dipakai jika versi package di proyekmu cocok.

### Guideline resmi Phoenix

Phoenix 1.8 ke atas sudah membawa file aturan buatan timnya di `deps/phoenix/usage-rules/`. Wings membacanya langsung, sehingga selalu cocok dengan versi Phoenix di proyekmu. Isinya disertakan penuh di `AGENTS.md`, sama seperti yang dilakukan `phx.new`.

| File | Disertakan jika proyek punya |
|---|---|
| `ecto.md` | Ecto |
| `liveview.md` | LiveView |
| `html.md` | `phoenix_html` |
| File lainnya, misalnya `elixir.md` dan `phoenix.md` | Phoenix |

Phoenix di bawah 1.8 tidak membawa aturan resmi. Sync tetap berjalan dengan aturan wings dan memberi tahu user.

### Menambah guideline

Untuk menambah aturan khusus proyek, buat file `.md` atau `.md.eex` di `.ai/project/guidelines/`, lalu jalankan `mix wings.sync`. Contoh:

```
.ai/project/guidelines/uang.md

Simpan nilai uang sebagai integer sen, jangan pernah float.
```

Untuk menambah aturan tentang satu package, pakai folder dengan nama package itu. Aturannya hanya ikut selama package itu tertulis di `mix.exs`, dan package-nya tidak harus termasuk lima package di atas. Contoh untuk Oban:

```
.ai/oban/guidelines/core.md
```

> [!WARNING]
> Jangan mengedit aturan wings langsung di `AGENTS.md`, karena akan tertimpa saat sync berikutnya.

### Mengganti guideline bawaan

Guideline bawaan diganti dengan membuat file di path yang sama. Wings memakai file milikmu, bukan bawaannya. Akhiran `.eex` tidak ikut dibandingkan, jadi `core.md` juga menggantikan `core.md.eex`.

Contoh, untuk mengganti aturan Credo milik wings:

```
priv/ai/credo/guidelines/core.md.eex     aturan bawaan, di dalam package wings
.ai/credo/guidelines/core.md             aturan kamu, ini yang dipakai
```

Aturan resmi Phoenix juga bisa diganti dengan cara yang sama:

```
deps/phoenix/usage-rules/liveview.md     aturan resmi
.ai/phoenix/usage-rules/liveview.md      aturan kamu, ini yang dipakai
```

### Menghapus guideline bawaan

Buat file pengganti yang isinya kosong. Contoh, untuk menghapus aturan Credo milik wings, kosongkan `.ai/credo/guidelines/core.md`.

### Memakai kondisi di guideline

File `.md` dipakai apa adanya. File `.md.eex` boleh berisi kondisi, seperti Blade di Laravel:

```
<%= if @packages["ecto"] do %>
Gunakan `Ecto.Multi` untuk beberapa operasi database yang harus berhasil bersama.
<% end %>
```

Data yang tersedia di template:

| Data | Isi |
|---|---|
| `@packages` | Folder aturan yang aktif beserta versi package-nya. Jika versinya tidak diketahui, isinya `:unknown` |
| `@usage_rules` | Aturan resmi yang disertakan, misalnya `"phoenix/elixir"`, supaya aturan wings tidak mengulanginya |

Kunci `@packages` adalah nama folder aturan. Jadi `@packages["ecto"]` juga terisi di proyek yang hanya menulis `ecto_sql`, seperti proyek dari `phx.new`. Versinya diambil dari entri `ecto` di `mix.lock`.

> [!WARNING]
> Blok kondisi harus diawali `<%=`. Dengan `<%`, isinya hilang dari hasil dan EEx hanya memberi peringatan. Data yang salah ketik, misalnya `@package`, juga hanya memberi peringatan. Karena itu, sync menganggap semua peringatan EEx sebagai error.

Template menjalankan kode Elixir, termasuk yang ada di `.ai/`. Risikonya sama dengan `mix.exs`: hanya jalankan sync di proyek yang kamu percaya.

### Ukuran guideline

Guideline memenuhi context di setiap sesi, jadi isinya harus pendek. Penjelasan panjang masuk ke skill.

| Bagian `AGENTS.md` di proyek `phx.new` | Ukuran |
|---|---|
| `engineering-principles` | sekitar 21 KB |
| Aturan resmi Phoenix 1.8.19 | sekitar 19 KB, 386 baris |
| Total | sekitar 40 KB |

`engineering-principles` ditulis seperti [konstitusi Claude](https://www.anthropic.com/constitution): prosa yang menjelaskan nilai dan alasannya, ditambah sedikit batasan keras yang tidak boleh dilanggar. Isinya hanya prinsip Elixir dan Erlang/OTP, tanpa contoh kode dan tanpa daftar aturan rinci. Aturan rinci dan contoh kode ada di skill `elixir-best-practices`, `elixir-security`, dan `elixir-performance`, sedangkan aturan khusus Ecto dan Phoenix ada di skill package-nya. Guideline ini menyebut kapan skill itu wajib dibaca.

Tiap agent menangani file besar dengan cara berbeda:

- **Codex** secara default hanya membaca **32 KiB** pertama. Wings menaikkan batas itu lewat `.codex/config.toml`. Lihat [Menulis konfigurasi agent](#menulis-konfigurasi-agent).
- **Claude Code** membaca seluruh file, tetapi menampilkan peringatan jika ukurannya lebih dari 40.000 karakter pada context window 200K.

## Skill

[Skill](https://agentskills.io/home) adalah folder berisi `SKILL.md`, yaitu panduan untuk satu jenis pekerjaan. Di awal sesi, agent hanya membaca nama dan deskripsinya; Codex 0.176.0 ke atas secara default hanya membaca namanya. Isinya baru dibaca saat pekerjaannya cocok, atau saat kamu memanggilnya langsung, misalnya `/git-commit` di Claude Code.

Skill dipilih dengan cara yang sama seperti guideline: dari package yang ada di `mix.exs`. Skill di folder `elixir` dipasang di semua proyek.

### Skill yang tersedia

| Skill | Package | Kegunaan | Keadaan sekarang |
|---|---|---|---|
| `git-commit` | Elixir | Menulis pesan commit dengan gaya kernel Linux dan membuat commit-nya | Sudah ada |
| `git-pull-request` | Elixir | Membuat, memperbarui, atau (jika diminta) me-merge PR/MR lewat `gh` atau `glab`. Seluruh branch diringkas menjadi satu commit di branch `pr/...`, sehingga tombol squash merge langsung memakai pesannya | Sudah ada |
| `explain` | Elixir | Menjelaskan kode, alur, atau konsep dengan bahasa sederhana | Sudah ada |
| `review-anti-patterns` | Elixir | Meninjau kode Elixir terhadap katalog anti-pattern dan memperbaiki temuan dari perubahan task | Sudah ada |
| `elixir-best-practices` | Elixir | Aturan rinci di balik `engineering-principles`: OTP, penulisan kode, data, tes, dan rilis | Sudah ada |
| `elixir-security` | Elixir | Aturan keamanan: input, izin akses, data rahasia, dan kode pihak ketiga | Sudah ada |
| `elixir-performance` | Elixir | Aturan performa: batas, biaya kode, pengukuran, dan cache | Sudah ada |
| `ecto-best-practices` | Ecto | Aturan query, constraint, transaksi, migration, dan tes database | Sudah ada |
| `phoenix-best-practices` | Phoenix | Panduan menulis kode Phoenix | Sudah ada |

Skill untuk package lain belum ditentukan. Lihat [Yang masih perlu diputuskan](#yang-masih-perlu-diputuskan).

### Menambah skill

Buat folder `.ai/project/skills/nama-skill/` berisi `SKILL.md`, lalu jalankan `mix wings.sync`. Contoh:

```
.ai/project/skills/deploy/SKILL.md
```

```markdown
---
name: deploy
description: Langkah merilis aplikasi ke server. Pakai saat user meminta deploy atau rollback.
---

# Deploy

1. Pastikan CI di branch `main` lolos.
2. ...
```

`name` dan `description` wajib ada, dan `name` harus sama dengan nama foldernya. Jangan menulis titik dua yang diikuti spasi di `description` tanpa tanda kutip, karena YAML-nya menjadi tidak sah. Dari `description` agent tahu kapan skill itu dipakai, jadi tulis juga kegunaan dan saat memakainya. Folder skill boleh berisi file lain, misalnya `references/`. Format lengkapnya ada di [spesifikasi Agent Skills](https://agentskills.io/specification).

Skill dari `.ai/` dipasang sebagai symlink, jadi hasil editmu langsung berlaku tanpa sync ulang.

### Mengganti skill bawaan

Skill bawaan diganti dengan membuat skill bernama sama di `.ai/`. Berbeda dengan guideline, yang dibandingkan adalah nama skill, bukan path-nya.

Contoh, untuk mengganti skill `git-commit` milik wings:

```
.ai/project/skills/git-commit/SKILL.md
```

## Membaca dokumentasi

Guideline Elixir meminta agent mencari dokumentasi dengan urutan ini, supaya yang dibaca cocok dengan versi package yang terpasang. Tidak perlu server atau MCP, dan ini berlaku untuk semua proyek.

1. **Sudah tahu nama modul atau fungsi dari package atau Elixir:** `mix help Jason.decode/2`. Dokumentasinya dibaca dari package yang terpasang, jadi versinya pasti cocok dan tidak perlu internet.
2. **Mencari topik atau halaman panduan:** buka `https://hexdocs.pm/<package>/<versi>/llms.txt`, dengan versi dari `mix.lock`. Isinya daftar halaman dokumentasi dalam format Markdown.
3. **Jika alamat itu tidak ada:** buka `https://hexdocs.pm/<package>/llms.txt`. Isinya untuk versi terbaru, jadi agent harus mencocokkannya lagi dengan `mix help`.

Hal yang perlu disebut guideline tentang `mix help`:

- Jangan digabung dengan `compile`. Jika kode proyek sedang error, compile gagal dan dokumentasi package ikut tidak tampil.
- Jika muncul `Could not load module`, jalankan `mix compile` sekali, lalu ulangi. Agent harus membaca pesannya, karena `mix help` tetap keluar dengan kode sukses.
- Untuk kode proyek sendiri, baca langsung file sumbernya. Hasil `mix help` bisa basi jika kode belum di-compile ulang.
- Tersedia sejak Elixir 1.19. Untuk versi sebelumnya: `mix run --no-compile --no-start -e 'require IEx.Helpers; IEx.Helpers.h(Jason.decode/2)'`.

Tidak semua package punya `llms.txt`. Contohnya, Phoenix 1.8.19 punya, tetapi Phoenix 1.8.0 dan Credo tidak.

> [!NOTE]
> Internet hanya dipakai agent saat bekerja. `mix wings.sync` tetap berjalan tanpa internet.

## Tidewave

[Tidewave](https://github.com/tidewave-ai/tidewave_phoenix) adalah server MCP (Model Context Protocol) untuk proyek Phoenix. Lewat Tidewave, agent bisa berinteraksi dengan aplikasi yang sedang berjalan. Pemakaiannya opsional, dan wings tidak membuat server MCP sendiri.

### Tool yang tersedia

Tool ini disediakan Tidewave, bukan wings. Yang paling berguna untuk agent:

| Tool | Kegunaan |
|---|---|
| `project_eval` | Menjalankan kode Elixir di dalam aplikasi |
| `get_logs` | Membaca log aplikasi |
| `get_docs` | Membuka dokumentasi modul atau fungsi, sesuai versi yang terpasang |
| `get_source_location` | Mencari lokasi kode sebuah modul atau fungsi |

### Mendaftarkan Tidewave

**Jika Tidewave terpasang**, wings menambahkan guideline cara memakainya dan mendaftarkan alamatnya di konfigurasi tiap agent.

Claude Code, di `.mcp.json`:

```json
{
  "mcpServers": {
    "tidewave": {
      "type": "http",
      "url": "http://localhost:4000/tidewave/mcp"
    }
  }
}
```

Codex, di `.codex/config.toml`:

```toml
[mcp_servers.tidewave]
url = "http://localhost:4000/tidewave/mcp"
```

Jika salah satu file itu sudah ada, wings tidak mengubahnya dan hanya menampilkan baris yang perlu ditambahkan. `--check` juga tidak memeriksanya, karena port tiap developer bisa berbeda.

**Jika Tidewave tidak terpasang**, sync tetap berjalan dan menampilkan cara memasangnya. Wings tidak mengubah `mix.exs` atau `endpoint.ex`.

### Proyek tanpa Phoenix

Wings tidak menyarankan Tidewave di sini, karena harus memasang web server hanya untuk MCP. Agent cukup memakai `mix help` untuk dokumentasi dan `mix run -e '...'` untuk menjalankan kode.

---

# Detail untuk pengerjaan

Bagian di atas menjelaskan wings dari sisi pemakai. Bagian di bawah berisi aturan rinci, struktur kode, dan rencana untuk mengerjakannya.

## Aturan sync

Bagian ini berisi aturan rinci dan kasus khusus, diurutkan seperti jalannya sync: membaca proyek, menggabungkan guideline, lalu menulis tiap file.

### Membaca proyek

- Hanya dependency yang tertulis langsung di `mix.exs` yang dihitung. Dependency milik dependency diabaikan.
- Versi dibaca dari `mix.lock`. Jika tidak ada, misalnya dependency dari git, aturan khusus versi dilewati.
- Jika deps belum diunduh, sync berhenti dan meminta `mix deps.get`.
- Proyek umbrella belum didukung. Sync berhenti dengan pesan yang jelas.

### Menggabungkan guideline

Urutan package: Elixir, Phoenix, LiveView, Ecto, Credo, package lain dari `.ai/` menurut abjad, lalu `project`.

Urutan di dalam satu package:

1. Aturan resmi.
2. Aturan wings. File `core` lebih dulu, lalu sisanya menurut abjad.
3. File tambahan dari `.ai/`.

File pengganti menempati posisi file yang digantikannya.

Aturan untuk folder `.ai/`:

- Folder package hanya dipakai jika package itu ada di `mix.exs`. Folder `elixir` dan `project` selalu dipakai.
- Jika `core.md` dan `core.md.eex` ada bersamaan di folder yang sama, sync berhenti karena tidak jelas mana yang dipakai.

Aturan untuk aturan resmi Phoenix:

- Semua aturan resmi, termasuk `ecto.md` dan `liveview.md`, berada di kelompok Phoenix.
- Daftar filenya dibaca saat sync, karena bisa berubah di versi Phoenix berikutnya.
- Isinya tidak dijalankan sebagai EEx, karena memuat contoh kode `<%= ... %>`.

### Menulis AGENTS.md

```mermaid
flowchart TD
  start{"AGENTS.md sudah ada?"} -->|belum| create["Buat file"]
  start -->|sudah| symlink{"Berupa symlink?"}
  symlink -->|ya| stop0(["Berhenti"])
  symlink -->|tidak| marker{"Penanda wings?"}
  marker -->|rusak atau ganda| stop1(["Berhenti"])
  marker -->|ada satu pasang| usage{"Ada bagian usage-rules?"}
  marker -->|tidak ada| usage
  usage -->|berisi package lain| stop2(["Berhenti"])
  usage -->|hanya aturan Phoenix| remove["Hapus bagian itu dan beri tahu user"]
  usage -->|tidak ada| put["Ganti bagian wings, atau tambahkan di akhir"]
  remove --> put
```

| Keadaan | Yang dilakukan wings |
|---|---|
| File belum ada | Membuat file |
| Sudah ada bagian wings | Mengganti isi bagian itu |
| Ada file, belum ada bagian wings | Menambahkannya di akhir |
| Penanda wings rusak atau ganda | Berhenti dengan pesan error |
| `AGENTS.md` berupa symlink | Berhenti dengan pesan error |

#### AGENTS.md buatan phx.new

`phx.new` sudah menulis aturan resmi Phoenix ke `AGENTS.md`, di antara penanda `usage-rules`. Bentuknya di proyek Phoenix 1.8.16:

```
<!-- usage-rules-start -->
<!-- phoenix:elixir-start -->
...
<!-- phoenix:elixir-end -->
<!-- phoenix:phoenix-start -->
...
<!-- phoenix:phoenix-end -->
<!-- usage-rules-end -->
```

Agar aturan tidak muncul dua kali:

- Jika bagian itu hanya berisi aturan Phoenix, wings menggantinya dan memberi tahu user. Editan manual di dalam bagian itu ikut hilang.
- Jika bagian itu berisi aturan package lain, berarti proyek memakai tool `usage_rules`. Wings berhenti dan meminta user memilih salah satu.

### Menulis CLAUDE.md

| Keadaan | Yang dilakukan wings |
|---|---|
| File belum ada | Membuat file dengan isi `@AGENTS.md` |
| Sudah mengimpor `AGENTS.md`, atau berupa symlink ke sana | Dibiarkan |
| Ada, tetapi belum mengimpor | Menambahkan baris `@AGENTS.md` di antara penanda wings |

### Menulis skill

| Asal skill | Cara dipasang | Alasan |
|---|---|---|
| Bawaan wings | **Disalin**, beserta semua file di foldernya | Symlink ke `deps/` akan rusak di komputer lain, karena `deps/` tidak ikut di-commit |
| `.ai/` di proyek | **Symlink** | Hasil editmu langsung berlaku |

- Jika sistem tidak mendukung symlink, skill dari `.ai/` disalin. Sync dan `--check` menerima kedua bentuk di semua sistem, selama isi salinannya sama dengan yang akan ditulis sync. Dengan begitu, tim yang memakai sistem berbeda tidak saling mengubah hasilnya.
- Skill di `.ai/` dengan nama yang sama menggantikan skill bawaan.
- Skill salinan diberi tanda `managed-by: wings` di `metadata`. Wings hanya memperbarui atau menghapus skill bertanda itu dan symlink yang menunjuk ke `.ai/`.
- Jika namanya sama dengan skill yang kamu buat langsung di `.claude/skills` atau `.agents/skills`, wings berhenti dan tidak menimpanya.

### Menulis konfigurasi agent

Wings membuat `.codex/config.toml` untuk menaikkan batas baca Codex:

```toml
project_doc_max_bytes = 131072
```

- File belum ada: wings membuatnya.
- File sudah ada tetapi batasnya belum cukup: wings tidak mengubahnya dan menampilkan baris yang perlu ditambahkan, di atas semua judul `[tabel]`.
- Codex hanya membaca file ini jika proyeknya dipercaya (*trusted*). Sync selalu mengingatkan hal ini saat `AGENTS.md` lebih besar dari 32 KiB.
- Jika `AGENTS.md` melebihi 128 KiB, sync memberi peringatan.

Jika Tidewave terpasang, wings juga mendaftarkannya di file ini dan di `.mcp.json`. Lihat [Mendaftarkan Tidewave](#mendaftarkan-tidewave).

### Jika tujuan berupa symlink

Sync berhenti jika `AGENTS.md`, `.claude/skills`, atau `.agents/skills` di proyek itu berupa symlink. Menulis ke sana bisa mengubah file lain tanpa disadari. Pesannya menyebut symlink dan targetnya, lalu meminta user menggantinya dengan file atau folder biasa.

- Aturan ini berlaku di semua proyek, tetapi biasanya tidak terasa, karena `AGENTS.md` buatan wings adalah file biasa.
- Yang terkena adalah proyek yang membuat symlink sendiri, misalnya `AGENTS.md` yang menunjuk ke `CLAUDE.md`.
- Symlink skill di dalam folder itu yang menunjuk ke `.ai/` tetap boleh, karena wings sendiri yang membuatnya.
- `CLAUDE.md` yang berupa symlink ke `AGENTS.md` juga tetap boleh.

> [!NOTE]
> Repo wings juga terkena, karena `AGENTS.md` di sini menunjuk ke `priv/ai/`. Jadi sync tidak dijalankan di repo wings.

### Menjaga hasil tetap sama

- Semua input dibaca dan diperiksa sebelum file pertama ditulis.
- Semua daftar diurutkan. Tidak ada tanggal atau path khusus komputer di hasilnya.
- File yang isinya tidak berubah tidak ditulis ulang.

## Aturan bawaan

Aturan bawaan adalah guideline dan skill yang ikut di dalam package wings. Bagian ini untuk yang menulis atau mengubahnya.

### Struktur folder aturan

Aturan bawaan disimpan per package:

```
priv/ai/
  elixir/
    guidelines/engineering-principles.md
    skills/git-commit/SKILL.md
    skills/git-pull-request/SKILL.md
    skills/git-pull-request/scripts/wrap.exs
    skills/explain/SKILL.md
    skills/explain/references/evidence.md
    skills/review-anti-patterns/SKILL.md
    skills/review-anti-patterns/references/code.md
    skills/review-anti-patterns/references/design.md
    skills/review-anti-patterns/references/process.md
    skills/review-anti-patterns/references/macro.md
    skills/review-anti-patterns/references/LICENSE
    skills/elixir-best-practices/SKILL.md
    skills/elixir-best-practices/references/planning.md
    skills/elixir-best-practices/references/otp.md
    skills/elixir-best-practices/references/code.md
    skills/elixir-best-practices/references/data.md
    skills/elixir-best-practices/references/testing.md
    skills/elixir-best-practices/references/operations.md
    skills/elixir-security/SKILL.md
    skills/elixir-performance/SKILL.md
  phoenix/
    guidelines/core.md.eex        untuk semua versi
    guidelines/1.8.md.eex         hanya untuk Phoenix 1.8.x
    skills/phoenix-best-practices/SKILL.md
    skills/phoenix-best-practices/references/principles.md
    skills/phoenix-best-practices/references/web.md
    skills/phoenix-best-practices/references/contexts.md
    skills/phoenix-best-practices/references/security.md
    skills/phoenix-best-practices/references/realtime.md
    skills/phoenix-best-practices/references/testing.md
    skills/phoenix-best-practices/references/operations.md
    skills/phoenix-best-practices/references/LICENSE
  phoenix_live_view/
  ecto/
    skills/ecto-best-practices/SKILL.md
  credo/
```

Folder `elixir`, `phoenix`, dan `ecto` sudah ada; guideline Phoenix dan folder lain menunjukkan susunan yang direncanakan.

### Penamaan

**Guideline.** File yang namanya bukan versi selalu dipakai. File yang namanya versi, misalnya `1.8.md.eex`, hanya dipakai jika versi package cocok.

**Skill.** Nama skill diawali topiknya, misalnya `phoenix-best-practices`. Semua skill soal Git diawali `git-`, misalnya `git-commit` dan `git-pull-request`. Skill umum lain memakai nama pendek, karena user memanggilnya langsung, misalnya `/explain`. Semua skill berakhir di satu folder yang sama, jadi namanya tidak boleh kembar.

**Skill yang butuh setting di luar proyek.** Setting tiap developer berbeda, jadi skill memeriksanya sebelum mengubah apa pun. Jika belum cocok, skill menampilkan pemberitahuan yang mencolok berisi keadaan sekarang, setting yang disarankan, dan akibatnya jika dibiarkan. Skill tetap berjalan dengan perilaku default jika developer tidak mengikutinya, dan tidak pernah mengubah setting itu sendiri. Contohnya setting squash di `git-pull-request`.

**Skill yang hanya boleh dipanggil user.** Tiap agent punya pengaturan sendiri, jadi keduanya harus ditulis. Untuk Claude Code, tulis `disable-model-invocation: true` di `SKILL.md`. Untuk Codex, tulis `policy.allow_implicit_invocation: false` di `agents/openai.yaml`. Saat ini belum ada skill bawaan yang memakainya.

### Versi skill

Tiap skill bawaan punya `version` dan `updated-at` di `metadata`, supaya terlihat seberapa sering isinya berubah:

```yaml
metadata:
    version: "1.0.0"
    updated-at: "2026-12-30"
```

Versi ini milik skill itu sendiri, terpisah dari versi package wings. Draft dimulai dari `0.0.1`, dan `1.0.0` berarti sudah siap dipakai. Setiap perubahan isi menaikkan versinya:

| Angka yang naik | Kapan |
|---|---|
| Terakhir | Perbaikan kalimat, aturannya tetap sama |
| Tengah | Aturan baru atau aturan yang berubah |
| Pertama | Cara memakainya berubah, misalnya nama atau argumennya |

## Arsitektur

Kode dipisah menurut tahap, supaya aturan yang rumit bisa dites tanpa menulis file.

```mermaid
flowchart TD
  task["Mix.Tasks.Wings.Sync"] --> sync["Wings.Sync"]
  subgraph baca["Tahap baca"]
    project["Wings.Project"]
  end
  subgraph susun["Tahap susun rencana, tidak menulis apa pun"]
    guidelines["Wings.Guidelines"]
    template["Wings.Template"]
    skills["Wings.Skills"]
    agentfiles["Wings.AgentFiles"]
    section["Wings.Section"]
  end
  subgraph tulis["Tahap tulis"]
    files["Wings.Files"]
  end
  sync --> project
  sync --> guidelines
  sync --> skills
  sync --> agentfiles
  guidelines --> template
  agentfiles --> section
  task --> files
```

Panah berarti "memanggil". Hanya `Wings.Files` yang boleh mengubah disk, dan hanya task yang mencetak ke terminal. Tidak ada GenServer atau proses lain, karena wings bekerja sekali jalan dan tidak menyimpan state.

### Struktur kode

```
lib/
  mix/tasks/wings.sync.ex     Mix.Tasks.Wings.Sync
  wings.ex                    Wings, hanya dokumentasi (Wings.hello/0 dihapus)
  wings/
    sync.ex                   Wings.Sync
    plan.ex                   Wings.Plan
    project.ex                Wings.Project
    guidelines.ex             Wings.Guidelines
    template.ex               Wings.Template
    skills.ex                 Wings.Skills
    agent_files.ex            Wings.AgentFiles
    section.ex                Wings.Section
    files.ex                  Wings.Files
priv/ai/                      aturan bawaan
test/
  mix/tasks/wings.sync_test.exs
  wings/*_test.exs            satu file per modul
  fixtures/                   contoh proyek dan usage-rules
```

| Modul | Tugas | Tidak mengerjakan |
|---|---|---|
| `Mix.Tasks.Wings.Sync` | Membaca opsi, menampilkan hasil, menentukan kode keluar | Memilih aturan |
| `Wings.Sync` | Menjalankan tahap secara berurutan dan menghasilkan satu rencana | Menulis file |
| `Wings.Plan` | Struct berisi daftar tindakan dan catatan | Logika |
| `Wings.Project` | Mencari package yang dipakai, versinya, dan lokasinya | Memilih aturan |
| `Wings.Guidelines` | Mengumpulkan guideline dari tiga sumber, mengganti, dan mengurutkan | Menyentuh `AGENTS.md` |
| `Wings.Template` | Memproses `.md.eex` dan mengubah peringatan menjadi error | Mencari file |
| `Wings.Skills` | Mengumpulkan skill dan mencari yang sudah tidak dipakai | Menghapus file |
| `Wings.AgentFiles` | Menentukan isi `AGENTS.md`, `CLAUDE.md`, `.codex/config.toml`, dan `.mcp.json` | Menulis file |
| `Wings.Section` | Mencari dan mengganti teks di antara penanda | Membaca file |
| `Wings.Files` | Membandingkan rencana dengan disk dan menulis perbedaannya | Memutuskan isi file |

### Data yang mengalir

```mermaid
flowchart LR
  root["Folder proyek"] -->|Wings.Project| p["%Wings.Project{}"]
  p -->|Wings.Guidelines| g["Teks guideline"]
  p -->|Wings.Skills| s["Tindakan untuk skill"]
  g -->|Wings.AgentFiles| a["Tindakan untuk file agent"]
  s --> plan["%Wings.Plan{}"]
  a --> plan
  plan -->|Wings.Files| disk["File di disk"]
```

`Wings.Project` berisi hasil tahap baca:

```elixir
%Wings.Project{
  root: "/path/ke/proyek",
  packages: %{"phoenix" => "1.8.19", "ecto" => "3.13.0"},
  dep_paths: %{"phoenix" => "/path/ke/proyek/deps/phoenix"}
}
```

`Wings.Plan` berisi hasil tahap susun rencana:

```elixir
%Wings.Plan{
  actions: [
    {:write, "AGENTS.md", "isi file"},
    {:create, ".codex/config.toml", "isi file"},
    {:link, ".claude/skills/deploy", "../../.ai/project/skills/deploy"},
    {:delete, ".claude/skills/skill-lama"}
  ],
  notices: ["pesan untuk user"]
}
```

| Tindakan | Arti | Diperiksa `--check` |
|---|---|---|
| `:write` | Isi file harus sama persis | Ya |
| `:link` | Harus berupa symlink ke target itu, atau salinan yang isinya sama | Ya |
| `:delete` | Tidak boleh ada lagi | Ya |
| `:create` | Dibuat hanya jika belum ada, untuk file konfigurasi agent | Tidak |

Path di dalam rencana selalu relatif terhadap folder proyek. `Wings.Files` menolak path yang keluar dari folder itu.

### Fungsi utama

```elixir
# Wings.Sync
@spec plan(Path.t()) :: {:ok, Wings.Plan.t()} | {:error, String.t()}

# Wings.Project
@spec load(Path.t()) :: {:ok, Wings.Project.t()} | {:error, String.t()}

# Wings.Guidelines
@spec build(Wings.Project.t()) :: {:ok, String.t()} | {:error, String.t()}

# Wings.Template
@spec render(Path.t(), keyword()) :: {:ok, String.t()} | {:error, String.t()}

# Wings.Section: menerima isi file, isi baru, mengembalikan isi file yang sudah diganti
@spec put(String.t(), String.t()) :: {:ok, String.t()} | {:error, String.t()}

# Wings.Files
@spec pending(Wings.Plan.t(), Path.t()) :: [Wings.Plan.action()]
@spec apply!([Wings.Plan.action()], Path.t()) :: :ok
```

Sync biasa dan `--check` memakai `plan/1` dan `pending/2` yang sama. Bedanya hanya di akhir: sync memanggil `apply!/2`, sedangkan `--check` gagal jika masih ada tindakan selain `:create`. Dengan begitu, keduanya tidak mungkin berbeda pendapat tentang file mana yang usang.

### Penanganan kesalahan

- **Kesalahan yang bisa diperbaiki user**, misalnya penanda rusak atau template salah, dikembalikan sebagai `{:error, pesan}`. Task menampilkannya dengan `Mix.raise/1`, dan kode keluarnya 1. Pesan menyebut file yang bermasalah dan cara memperbaikinya.
- **Kegagalan saat menulis**, misalnya disk penuh, menghentikan sync di tempat. Tiap file ditulis ke file sementara lalu di-rename, jadi tidak ada file yang terpotong. Sebagian file mungkin sudah baru dan sebagian masih lama. Jalankan sync lagi untuk melanjutkan, dan `--check` akan gagal sampai semuanya selesai.

### Catatan teknis

- Daftar dependency diambil dari `Mix.Project.config()[:deps]`, bukan dari `Mix.Project.deps_paths/1`. Fungsi kedua hanya berisi dependency untuk `MIX_ENV` yang sedang aktif, sehingga package dengan `only: :test` akan terlewat. `deps_paths/1` hanya dipakai untuk mencari lokasi Phoenix.
- `Mix.Dep.Lock` adalah modul internal Mix, jadi tidak dipakai. `mix.lock` dibaca sebagai data dengan `Code.string_to_quoted/2`, tanpa menjalankannya. Opsi `emit_warnings: false` diperlukan, karena tanpanya muncul satu peringatan untuk tiap package. Opsi itu baru ada sejak Elixir 1.16, jadi hasilnya di 1.15 harus dites lewat CI.
- Peringatan EEx ditangkap dengan `Code.with_diagnostics/2`, yang tersedia sejak Elixir 1.15. Perilakunya sudah dicoba di Elixir 1.20.5 dan harus dites juga di 1.15 lewat CI.
- `nimble_options` tetap menjadi dependency walaupun belum ada kode yang memakainya.

## Pengujian

| Yang dites | Caranya |
|---|---|
| `Wings.Section`, `Wings.Template` | Teks masuk, teks keluar, termasuk penanda rusak dan peringatan EEx |
| `Wings.Project`, `Wings.Guidelines`, `Wings.Skills`, `Wings.AgentFiles` | Proyek contoh di `tmp_dir` ExUnit, lalu periksa hasilnya |
| `Wings.Files` | Tulis ke `tmp_dir`, lalu baca kembali. Path yang keluar dari proyek harus ditolak |
| `Mix.Tasks.Wings.Sync` | Jalankan perintah utuh, termasuk sync dua kali dan `--check` |

Tes memakai salinan kecil `usage-rules` di `test/fixtures/`, jadi tidak memerlukan internet. CI menjalankannya di versi Elixir tertua yang didukung dan versi untuk development.

Setiap [syarat selesai](#syarat-selesai) harus punya minimal satu tes.

## Rencana pengerjaan

### Urutan pengerjaan

1. Siapkan `mix.exs`: dukung Elixir `~> 1.15` dan lengkapi informasi untuk Hex.
2. Cari package yang dipakai, lalu buat `AGENTS.md` dan `CLAUDE.md`. Modul: `Project`, `Template`, `Guidelines`, `Section`, `AgentFiles`, `Plan`, `Sync`, `Files`, dan task.
3. Buat skill. Modul: `Skills`.
4. Tambahkan `--check`.
5. Tambahkan guideline dokumentasi dan hubungkan dengan Tidewave.
6. Lengkapi isi guideline dan skill untuk lima package.

### Syarat selesai

Versi pertama selesai jika:

- Menjalankan sync dua kali tidak mengubah apa pun pada kali kedua.
- Proyek `mix new` hanya mendapat aturan Elixir.
- Proyek `phx.new` mendapat aturan Phoenix, LiveView, dan Ecto, tanpa ada yang muncul dua kali.
- Proyek `phx.new --no-ecto` tidak mendapat aturan Ecto.
- Menambah, mengganti, dan menghapus aturan lewat `.ai/` berfungsi.
- Tulisan dan skill buatan user tidak berubah.
- Skill wings yang tidak dipakai lagi ikut terhapus.
- `--check` gagal jika hasilnya usang, dan tidak menulis file.
- `--check` menerima skill dari `.ai/` yang berupa salinan, dan gagal jika isi salinannya usang.
- Sync berhenti tanpa mengubah file jika `AGENTS.md` atau folder skill berupa symlink.
- Contoh kode `<%= ... %>` dari aturan Phoenix muncul utuh di `AGENTS.md`.

### Di luar versi pertama

- server MCP buatan sendiri
- proyek umbrella
- agent selain Claude Code dan Codex
- pemasangan otomatis dengan Igniter
- aturan resmi dari package selain Phoenix

### Yang masih perlu diputuskan

| Pertanyaan | Dibutuhkan di |
|---|---|
| Guideline dan skill apa yang wajib ada untuk tiap package? | Langkah 6 |
| Di urutan mana guideline Tidewave ditulis di `AGENTS.md`, dan di folder mana disimpan? | Langkah 5 |
| Bagaimana cara menghapus skill bawaan? File kosong baru ditetapkan untuk guideline | Langkah 3 |
