# Wings: Spec Awal

Bagian 1 sampai 8 menjelaskan apa itu wings, cara kerjanya, dan cara memakainya. Bagian 9 sampai 14 berisi detail untuk pengerjaan, dan boleh dilewati saat pertama membaca.

| Ingin tahu | Baca |
|---|---|
| Wings itu apa dan hasilnya apa | Bagian 1 dan 2 |
| Apa yang terjadi saat `mix wings.sync` dijalankan | Bagian 3 |
| Kapan harus menjalankannya, dan pemakaiannya di tim dan CI | Bagian 4 |
| Asal, pemilihan, dan cara mengubah aturan | Bagian 5 sampai 7 |
| Arsitektur dan struktur kode di `lib/` | Bagian 9 |
| Aturan rinci dan kasus khusus | Bagian 10 sampai 12 |
| Pengujian dan urutan pengerjaan | Bagian 13 dan 14 |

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

## 3. Cara kerja wings

### Gambaran besar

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
- **Agent tidak pernah memanggil wings.** Agent hanya membaca file hasilnya. Selama file itu sudah di-commit, agent tetap mendapat aturan walaupun wings tidak terpasang di komputer itu.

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

Itu sebabnya guideline harus pendek dan skill boleh panjang: guideline memenuhi context di setiap sesi, sedangkan isi skill hanya dibaca saat dibutuhkan.

## 4. Alur kerja sehari-hari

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

### Di CI

```yaml
- run: mix deps.get
- run: mix wings.sync --check
  env:
    MIX_ENV: dev
```

`MIX_ENV: dev` wajib jika CI memakai `MIX_ENV: test`. Wings dipasang dengan `only: :dev`, jadi perintahnya tidak ditemukan di environment lain.

Sync tidak memerlukan kode proyek yang berhasil di-compile. Mix hanya menyiapkan dependency, lalu menjalankan perintahnya.

### Tampilan perintah

Contoh sync pertama:

```
$ mix wings.sync
Package: elixir, phoenix 1.8.19, phoenix_live_view 1.2.0, ecto 3.13.0

* membuat    CLAUDE.md
* mengubah   AGENTS.md
* membuat    .agents/skills/commit/SKILL.md
* membuat    .claude/skills/commit/SKILL.md
* membuat    .codex/config.toml

Catatan: AGENTS.md lebih besar dari 32 KiB. Codex hanya membacanya penuh jika proyek ini dipercaya (trusted).
```

Contoh pemeriksaan yang gagal, dengan kode keluar 1:

```
$ mix wings.sync --check
** (Mix) File berikut usang. Jalankan mix wings.sync, lalu commit hasilnya:
  AGENTS.md
```

Contoh ini menunjukkan bentuknya. Pesan sebenarnya ditulis dalam bahasa Inggris, sama seperti README.

## 5. Dari mana aturannya berasal?

Dari tiga tempat, digabung dengan urutan ini:

1. **Aturan resmi Phoenix.** Phoenix 1.8 ke atas sudah membawa file aturan buatan timnya di `deps/phoenix/usage-rules/`. Wings membacanya langsung, sehingga selalu cocok dengan versi Phoenix di proyekmu.
2. **Aturan wings.** Kita tulis sendiri untuk melengkapi hal yang belum dibahas aturan resmi.
3. **Aturan kamu.** Kamu tulis di folder `.ai/` di proyekmu. Folder ini opsional.

Aturan resmi Phoenix disertakan penuh di `AGENTS.md`, sama seperti yang dilakukan `phx.new`. Isinya sudah cukup panjang, sekitar 386 baris di Phoenix 1.8.19.

Guideline wings yang paling besar adalah `engineering-principles`, sekitar 54 KB. Isinya sengaja lengkap, disusun untuk BEAM/OTP, dan menganggap setiap proyek sebagai sistem kritis. Akibatnya `AGENTS.md` di proyek `phx.new` berukuran sekitar 73 KB. Secara default, Codex hanya membaca **32 KiB** pertama, jadi wings menaikkan batas itu lewat `.codex/config.toml` (lihat bagian 11). Guideline lain harus pendek, dan penjelasan panjang masuk ke skill.

## 6. Aturan mana yang dipakai?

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

## 7. Mengubah aturan sesuai kebutuhanmu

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

## 8. Prinsip wings

**Hasilnya selalu sama.** Dua developer dengan kode proyek dan versi package yang sama mendapat file yang sama persis. Wings tidak mengajukan pertanyaan, tidak mengambil data dari internet, dan tidak memakai AI untuk membuat aturan.

**Bisa diperiksa di CI.** `mix wings.sync --check` tidak mengubah file. Perintah ini gagal jika ada yang lupa menjalankan sync.

**Tidak membuat ulang yang sudah ada.** Aturan Phoenix diambil dari Phoenix. Dokumentasi dibaca lewat `mix help` dan HexDocs. Kemampuan agent untuk berinteraksi dengan aplikasi Phoenix yang sedang berjalan diambil dari Tidewave (lihat bagian 12).

---

# Detail untuk pengerjaan

## 9. Arsitektur dan struktur kode

### Tiga tahap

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

### Struktur folder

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
priv/ai/                      aturan bawaan (lihat bagian 10)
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

```elixir
%Wings.Project{
  root: "/path/ke/proyek",
  packages: %{"phoenix" => "1.8.19", "ecto" => "3.13.0"},
  dep_paths: %{"phoenix" => "/path/ke/proyek/deps/phoenix"}
}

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

### Jika terjadi kesalahan

- **Kesalahan yang bisa diperbaiki user**, misalnya penanda rusak atau template salah, dikembalikan sebagai `{:error, pesan}`. Task menampilkannya dengan `Mix.raise/1`, dan kode keluarnya 1. Pesan menyebut file yang bermasalah dan cara memperbaikinya.
- **Kegagalan saat menulis**, misalnya disk penuh, menghentikan sync di tempat. Tiap file ditulis ke file sementara lalu di-rename, jadi tidak ada file yang terpotong. Sebagian file mungkin sudah baru dan sebagian masih lama. Jalankan sync lagi untuk melanjutkan, dan `--check` akan gagal sampai semuanya selesai.

### Catatan teknis

- Daftar dependency diambil dari `Mix.Project.config()[:deps]`, bukan dari `Mix.Project.deps_paths/1`. Fungsi kedua hanya berisi dependency untuk `MIX_ENV` yang sedang aktif, sehingga package dengan `only: :test` akan terlewat. `deps_paths/1` hanya dipakai untuk mencari lokasi Phoenix.
- `Mix.Dep.Lock` adalah modul internal Mix, jadi tidak dipakai. `mix.lock` dibaca sebagai data dengan `Code.string_to_quoted/2`, tanpa menjalankannya. Opsi `emit_warnings: false` diperlukan, karena tanpanya muncul satu peringatan untuk tiap package. Opsi itu baru ada sejak Elixir 1.16, jadi hasilnya di 1.15 harus dites lewat CI.
- Peringatan EEx ditangkap dengan `Code.with_diagnostics/2`, yang tersedia sejak Elixir 1.15. Perilakunya sudah dicoba di Elixir 1.20.5 dan harus dites juga di 1.15 lewat CI.
- `nimble_options` tetap menjadi dependency walaupun belum ada kode yang memakainya.
- Template `.md.eex` menjalankan kode Elixir, termasuk yang ada di `.ai/`. Risikonya sama dengan `mix.exs`: hanya jalankan sync di proyek yang kamu percaya.

## 10. Isi package wings

Aturan bawaan disimpan per package:

```
priv/ai/
  elixir/
    guidelines/engineering-principles.md
    skills/commit/SKILL.md
    skills/commit-squash/SKILL.md
    skills/explain/SKILL.md
    skills/explain/references/evidence.md
  phoenix/
    guidelines/core.md.eex        untuk semua versi
    guidelines/1.8.md.eex         hanya untuk Phoenix 1.8.x
    skills/phoenix-best-practices/SKILL.md
  phoenix_live_view/
  ecto/
  credo/
```

File guideline yang namanya bukan versi selalu dipakai. Jika ada beberapa, `core` lebih dulu, lalu sisanya menurut abjad.

Nama skill diawali topiknya, misalnya `phoenix-best-practices`. Skill umum memakai nama pendek, karena user memanggilnya langsung, misalnya `/commit`. Skill turunannya memakai awalan yang sama, misalnya `/commit-squash`. Semua skill berakhir di satu folder yang sama, jadi namanya tidak boleh kembar.

Tiap skill bawaan punya `version` dan `updated-at` di `metadata`, supaya terlihat seberapa sering isinya berubah. Versi ini milik skill itu sendiri, terpisah dari versi package wings. Draft dimulai dari `0.0.1`, dan `1.0.0` berarti sudah siap dipakai. Setiap perubahan isi menaikkan versinya:

- **Angka terakhir**: perbaikan kalimat, aturannya tetap sama.
- **Angka tengah**: aturan baru atau aturan yang berubah.
- **Angka pertama**: cara memakainya berubah, misalnya nama atau argumennya.

File `.md` dipakai apa adanya. File `.md.eex` boleh berisi kondisi, seperti Blade di Laravel:

```
<%= if @packages["ecto"] do %>
Gunakan `Ecto.Multi` untuk beberapa operasi database yang harus berhasil bersama.
<% end %>
```

Blok kondisi harus diawali `<%=`. Dengan `<%`, isinya hilang dari hasil dan EEx hanya memberi peringatan. Data yang salah ketik, misalnya `@package`, juga hanya memberi peringatan. Karena itu, sync menganggap semua peringatan EEx sebagai error.

Data yang tersedia di template:

- `@packages`: folder aturan yang aktif beserta versi package-nya. Jika versinya tidak diketahui, isinya `:unknown`. Kuncinya adalah nama folder, jadi `@packages["ecto"]` juga terisi di proyek yang hanya menulis `ecto_sql`, seperti proyek dari `phx.new`. Versinya diambil dari entri `ecto` di `mix.lock`.
- `@usage_rules`: aturan resmi yang disertakan, misalnya `"phoenix/elixir"`, supaya aturan wings tidak mengulanginya.

## 11. Aturan kerja dan kasus khusus

### Membaca proyek

- Hanya dependency yang tertulis langsung di `mix.exs` yang dihitung. Dependency milik dependency diabaikan.
- Versi dibaca dari `mix.lock`. Jika tidak ada, misalnya dependency dari git, aturan khusus versi dilewati.
- Jika deps belum diunduh, sync berhenti dan meminta `mix deps.get`.
- Proyek umbrella belum didukung. Sync berhenti dengan pesan yang jelas.

### Menggabungkan guideline

- Urutan: Elixir, Phoenix, LiveView, Ecto, Credo, package lain dari `.ai/` menurut abjad, lalu `project`.
- Di dalam satu package: aturan resmi, aturan wings, lalu file tambahan dari `.ai/`. File pengganti menempati posisi file yang digantikannya.
- Semua aturan resmi Phoenix, termasuk `ecto.md` dan `liveview.md`, berada di kelompok Phoenix.
- Folder package di `.ai/` hanya dipakai jika package itu ada di `mix.exs`. Folder `elixir` dan `project` selalu dipakai.
- Aturan resmi Phoenix disertakan sesuai isinya: `ecto.md` jika ada Ecto, `liveview.md` jika ada LiveView, `html.md` jika ada `phoenix_html`, dan file lainnya selalu.
- Daftar file resmi dibaca saat sync, karena bisa berubah di versi Phoenix berikutnya.
- Isi aturan resmi tidak dijalankan sebagai EEx, karena memuat contoh kode `<%= ... %>`.
- Aturan resmi juga bisa diganti, misalnya lewat `.ai/phoenix/usage-rules/liveview.md`.
- Phoenix di bawah 1.8 tidak membawa aturan resmi. Sync tetap berjalan dengan aturan wings dan memberi tahu user.
- Jika `core.md` dan `core.md.eex` ada bersamaan di folder `.ai/` yang sama, sync berhenti karena tidak jelas mana yang dipakai.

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

### Jika tujuan berupa symlink

Sync berhenti jika `AGENTS.md`, `.claude/skills`, atau `.agents/skills` di proyek itu berupa symlink. Menulis ke sana bisa mengubah file lain tanpa disadari. Pesannya menyebut symlink dan targetnya, lalu meminta user menggantinya dengan file atau folder biasa.

- Aturan ini berlaku di semua proyek, tetapi biasanya tidak terasa, karena `AGENTS.md` buatan wings adalah file biasa.
- Yang terkena adalah proyek yang membuat symlink sendiri, misalnya `AGENTS.md` yang menunjuk ke `CLAUDE.md`. Repo wings juga terkena, karena `AGENTS.md` di sini menunjuk ke `priv/ai/`. Jadi sync tidak dijalankan di repo wings.
- Symlink skill di dalam folder itu yang menunjuk ke `.ai/` tetap boleh, karena wings sendiri yang membuatnya.
- `CLAUDE.md` yang berupa symlink ke `AGENTS.md` juga tetap boleh.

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

- Skill bawaan wings **disalin** ke proyek, beserta semua file di foldernya. Symlink ke `deps/` akan rusak di komputer lain, karena `deps/` tidak ikut di-commit.
- Skill dari `.ai/` dibuat sebagai **symlink**, supaya hasil editmu langsung berlaku. Jika sistem tidak mendukung symlink, skill disalin. Sync dan `--check` menerima kedua bentuk di semua sistem, selama isi salinannya sama dengan yang akan ditulis sync. Dengan begitu, tim yang memakai sistem berbeda tidak saling mengubah hasilnya.
- Skill di `.ai/` dengan nama yang sama menggantikan skill bawaan.
- Skill salinan diberi tanda `managed-by: wings` di `metadata`. Wings hanya memperbarui atau menghapus skill bertanda itu dan symlink yang menunjuk ke `.ai/`.
- Jika namanya sama dengan skill yang kamu buat langsung di `.claude/skills` atau `.agents/skills`, wings berhenti dan tidak menimpanya.

### Menjaga hasil tetap sama

- Semua input dibaca dan diperiksa sebelum file pertama ditulis.
- Semua daftar diurutkan. Tidak ada tanggal atau path khusus komputer di hasilnya.
- File yang isinya tidak berubah tidak ditulis ulang.

## 12. Dokumentasi dan Tidewave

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

## 13. Pengujian

| Yang dites | Caranya |
|---|---|
| `Wings.Section`, `Wings.Template` | Teks masuk, teks keluar, termasuk penanda rusak dan peringatan EEx |
| `Wings.Project`, `Wings.Guidelines`, `Wings.Skills`, `Wings.AgentFiles` | Proyek contoh di `tmp_dir` ExUnit, lalu periksa hasilnya |
| `Wings.Files` | Tulis ke `tmp_dir`, lalu baca kembali. Path yang keluar dari proyek harus ditolak |
| `Mix.Tasks.Wings.Sync` | Jalankan perintah utuh, termasuk sync dua kali dan `--check` |

Tes memakai salinan kecil `usage-rules` di `test/fixtures/`, jadi tidak memerlukan internet. CI menjalankannya di versi Elixir tertua yang didukung dan versi untuk development.

Setiap syarat selesai di bagian 14 harus punya minimal satu tes.

## 14. Rencana pengerjaan

Urutan:

1. Siapkan `mix.exs`: dukung Elixir `~> 1.15` dan lengkapi informasi untuk Hex.
2. Cari package yang dipakai, lalu buat `AGENTS.md` dan `CLAUDE.md`. Modul: `Project`, `Template`, `Guidelines`, `Section`, `AgentFiles`, `Plan`, `Sync`, `Files`, dan task.
3. Buat skill. Modul: `Skills`.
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
- `--check` menerima skill dari `.ai/` yang berupa salinan, dan gagal jika isi salinannya usang.
- Sync berhenti tanpa mengubah file jika `AGENTS.md` atau folder skill berupa symlink.
- Contoh kode `<%= ... %>` dari aturan Phoenix muncul utuh di `AGENTS.md`.

Belum dikerjakan di versi pertama:

- server MCP buatan sendiri
- proyek umbrella
- agent selain Claude Code dan Codex
- pemasangan otomatis dengan Igniter
- aturan resmi dari package selain Phoenix

Masih perlu diputuskan: guideline dan skill apa yang wajib ada untuk tiap package. Ini baru dibutuhkan di langkah 6.
