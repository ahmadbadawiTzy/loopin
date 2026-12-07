# MODULE 00 — Engineering Learning Roadmap 🗺️

Selamat datang di modul pembuka. Sebagai calon Software Engineer atau Software Architect handal, hal pertama yang harus lu miliki bukan sekadar kemampuan menghafal sintaksis bahasa pemrograman, melainkan **peta berpikir (mental model)** yang terstruktur.

Di modul ini, kita bakal membedah bagaimana kurikulum pembelajaran ini dirancang, urutan logisnya, target kompetensi di tiap level, dan bagaimana lu bisa memanfaatkan codebase nyata **Loopin** sebagai laboratorium eksperimen lu.

---

## 1. Peta Kurikulum & Tahapan Belajar (Learning Path)

Kurikulum ini disusun secara **progresif** (dari fondasi mekanis komputer, abstraksi OOP, perancangan arsitektur, hingga implementasi riil dan pengujian). Jangan lompat-lompat kalau fondasi lu belum kokoh!

```mermaid
flowchart TD
    subgraph Phase 1: Fondasi Bahasa & Paradigma
        M01[01. Programming Fundamentals] --> M02[02. Object-Oriented Programming]
    end

    subgraph Phase 2: Struktur & Arsitektur
        M02 --> M03[03. Application Architecture]
        M03 --> M05[05. SOLID Principles]
        M03 --> M06[06. Design Patterns]
    end

    subgraph Phase 3: Data & Reaktivitas
        M03 --> M04[04. State Management]
        M04 --> M07[07. Data Modeling & Database]
        M07 --> M08[08. Asynchronous Programming]
        M08 --> M09[09. Application & Data Flow]
    end

    subgraph Phase 4: Kualitas & Ketahanan
        M09 --> M10[10. Error Handling & Validation]
        M10 --> M11[11. Testing & QA]
        M09 --> M12[12. UI Architecture & Lifecycle]
    end

    subgraph Phase 5: Tingkat Lanjut & Evaluasi
        M11 --> M13[13. Advanced Engineering & Trade-offs]
        M12 --> M13
        M13 --> M14[14. Engineering Glossary]
        M13 --> M15[15. Practice & Assessment]
    end
```

---

## 2. Rincian Modul & Target Kompetensi

| Level | Modul | Fokus Inti | Kompetensi yang Lu Kuasai | Estimasi Waktu |
|---|---|---|---|---|
| **Fondasi (Level 1)** | **M01: Fundamentals**<br>**M02: OOP** | Variabel, Type System, Null Safety, Class, Inheritance, Encapsulation, Polymorphism. | Mampu membaca kode Dart dengan lancar, paham cara kerja memori, pointer objek, dan pembagian tanggung jawab objek di Loopin. | 4 - 6 Hari |
| **Arsitektur (Level 2)** | **M03: Architecture**<br>**M05: SOLID**<br>**M06: Patterns** | Layered Architecture, Clean Architecture, Dependency Rule, 5 Prinsip SOLID, Repository, Factory, Singleton. | Mampu merancang struktur folder dan file aplikasi yang modular, scalable, dan tidak saling membelenggu (*low coupling, high cohesion*). | 6 - 8 Hari |
| **Data & State (Level 3)** | **M04: State Management**<br>**M07: Database Modeling**<br>**M08: Async & Concurrency** | Riverpod Reaktif, Single Source of Truth, PostgreSQL/Supabase, DTO, Streams, Futures, Race Conditions. | Paham bagaimana data mengalir dari backend cloud sampai dirender ke layar tanpa lag atau glitch, serta menguasai paradigma pemrograman reaktif. | 7 - 10 Hari |
| **Alur & Ketahanan (Level 4)** | **M09: Data Flow**<br>**M10: Error Handling**<br>**M11: Testing & QA**<br>**M12: UI Lifecycle** | Trace End-to-End fitur (Login, Checkout, Moderasi), Custom Exceptions, Defensive Coding, Unit & Widget Testing. | Mampu menelusuri bug rumit di sistem, mencegah aplikasi crash di tangan user, dan menulis automated test suite layaknya QA/Senior Dev. | 6 - 8 Hari |
| **Senior Mindset (Level 5)** | **M13: Advanced Eng.**<br>**M14: Glossary**<br>**M15: Assessment** | Security (RLS), Technical Debt, Trade-offs, Benchmarking, Bedah Soal Studi Kasus Nyata. | Mampu mengambil keputusan teknis berbobot (*engineering trade-offs*), mengevaluasi kode tim lain, dan siap menghadapi technical interview. | 5 - 7 Hari |

**Total Estimasi Belajar:** ~4 sampai 6 minggu (dengan komitmen 1-2 jam per hari praktek membaca dan menelusuri kode Loopin).

---

## 3. Prasyarat Belajar (Prerequisites)

Untuk bisa menyerap isi modul ini secara maksimal, lu sebaiknya:
1. Pernah menulis kode dasar (bahasa apa pun: Python, C++, Java, JavaScript, atau Dart).
2. Paham konsep dasar if-else, looping, dan fungsi.
3. Memiliki aplikasi teks editor (VS Code / Android Studio) dengan codebase Loopin yang terbuka di samping modul ini.
4. Memiliki rasa ingin tahu tinggi: tidak puas hanya melihat "aplikasi jalan", tapi penasaran *"kenapa kodenya ditulis begini dan bukan begitu?"*.

---

## 4. Mindset Belajar: "Code Reader First, Code Writer Second"

Banyak pemula gagal jadi engineer handal karena terlalu cepat mengetik kode tanpa memahami arsitektur. Faktanya di dunia kerja profesional:
> **80% waktu seorang Software Engineer dihabiskan untuk membaca, menelusuri, dan menganalisis kode yang sudah ada, sedangkan menulis kode baru hanya memakan 20% waktu.**

Sepanjang modul ini:
- Lu **DILARANG** sekadar membaca teori tanpa mengecek file yang dirujuk.
- Setiap kali ada tautan file (misalnya: `lib/features/catalog/data/catalog_repository.dart`), buka file aslinya di editor lu.
- Pasang breakpoint atau baca alur eksekusinya baris per baris.
- Tanyakan pada diri sendiri: *"Kalau baris ini gue hapus atau gue ubah, efek berantai apa yang bakal terjadi pada UI atau database?"*

Jika lu siap, mari kita mulai perjalanan engineering ini dari **[MODULE 01 — Programming Fundamentals](./01-programming-fundamentals.md)**! 🚀
