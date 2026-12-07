# Loopin Engineering Knowledge Base 🚀

Selamat datang di **Loopin Software Engineering Knowledge Base**!

Dokumentasi ini bukan cuma kumpulan catatan teori atau definisi Wikipedia yang kaku. Ini adalah **kurikulum mentoring software engineering komprehensif** yang dibedah langsung dari **codebase nyata project Loopin** (aplikasi marketplace pakaian *preloved* berbasis Flutter & Supabase).

Di sini, lu bakal belajar dari hal paling mendasar (fundamental variabel, OOP, clean architecture) sampai level arsitektur kelas industri (SOLID principles, state management reaktif, database engineering, hingga automated testing). Semuanya ditulis dengan gaya santai, lugas, profesional, dan berbasis bukti kode nyata (*real code evidence*).

---

## 🗺️ Peta Kurikulum (Learning Modules)

| Modul | Nama Modul & Topik Pembahasan | File Dokumen |
|---|---|---|
| **00** | **Engineering Learning Roadmap**<br>Urutan belajar, target kompetensi, estimasi waktu, & mindset engineer. | [`00-learning-roadmap.md`](./00-learning-roadmap.md) |
| **01** | **Programming Fundamentals**<br>Variabel, konstanta, data types, scoping, collection, dan null-safety di Dart. | [`01-programming-fundamentals.md`](./01-programming-fundamentals.md) |
| **02** | **Object-Oriented Programming (OOP)**<br>Class, object, encapsulation, inheritance, polymorphism, abstraction, composition. | [`02-object-oriented-programming.md`](./02-object-oriented-programming.md) |
| **03** | **Application Architecture**<br>Layered architecture, Clean Architecture, Separation of Concerns, coupling & cohesion. | [`03-application-architecture.md`](./03-application-architecture.md) |
| **04** | **State Management (Riverpod)**<br>Reactivity, `Notifier`/`AsyncNotifier`, UI lifecycle, single source of truth. | [`04-state-management.md`](./04-state-management.md) |
| **05** | **SOLID Principles**<br>SRP, OCP, LSP, ISP, DIP dibedah per butir dengan audit implementasi nyata di Loopin. | [`05-solid-principles.md`](./05-solid-principles.md) |
| **06** | **Design Patterns**<br>Repository, Factory, Singleton, Observer, Strategy, Adapter, Builder, Dependency Injection. | [`06-design-patterns.md`](./06-design-patterns.md) |
| **07** | **Data Modeling & Database Engineering**<br>Entity vs Model, serialisasi JSON/PostgreSQL, relational schema, validasi data. | [`07-data-modeling-database.md`](./07-data-modeling-database.md) |
| **08** | **Asynchronous Programming**<br>Event loop, `Future`, `Stream`, `async/await`, error propagation, & race conditions. | [`08-asynchronous-programming.md`](./08-asynchronous-programming.md) |
| **09** | **Application & Data Flow**<br>Bedah end-to-end data flow (UI → Provider → Repository → Database → UI) pada 3 fitur utama. | [`09-application-data-flow.md`](./09-application-data-flow.md) |
| **10** | **Error Handling & Validation**<br>Hierarki `AppException`, defensive programming, safe failure, feedback UX. | [`10-error-handling-validation.md`](./10-error-handling-validation.md) |
| **11** | **Testing & Quality Assurance**<br>Unit testing, widget testing, mocking, static analysis (`dart analyze`), CI readiness. | [`11-testing-quality.md`](./11-testing-quality.md) |
| **12** | **UI Architecture & Lifecycle**<br>Component-based UI, widget tree rendering, declarative routing (`go_router`), UX guards. | [`12-ui-architecture-lifecycle.md`](./12-ui-architecture-lifecycle.md) |
| **13** | **Advanced Software Engineering**<br>Maintainability, scalability, security (RLS), architectural trade-offs, engineering decision. | [`13-advanced-engineering.md`](./13-advanced-engineering.md) |
| **14** | **Engineering Glossary**<br>Kamus istilah teknis software engineering dengan analogi dan kaitan langsung ke Loopin. | [`14-engineering-glossary.md`](./14-engineering-glossary.md) |
| **15** | **Engineering Practice & Assessment**<br>Kumpulan tantangan praktikum (Beginner, Intermediate, Advanced) + kunci pembahasan. | [`15-practice-assessment.md`](./15-practice-assessment.md) |

---

## 🎯 Cara Menggunakan Knowledge Base Ini

1. **Ikuti Jalur Belajar:**  
   Buka [`00-learning-roadmap.md`](./00-learning-roadmap.md) untuk memahami peta belajar dan milestone kemampuan yang bakal lu capai.
2. **Jangan Sekadar Baca:**  
   Buka file kode asli Loopin di editor berdampingan dengan dokumen. Setiap modul mencantumkan nomor baris dan path file asli di folder `lib/` atau `test/`.
3. **Pahami "Mengapa", Bukan Cuma "Bagaimana":**  
   Fokus pada *engineering trade-offs*. Mengapa tim arsitek Loopin memilih cara A dan bukan cara B? Masalah apa yang diselesaikan?
4. **Kerjakan Latihan di Modul 15:**  
   Uji kemampuan analisismu secara mandiri sebelum melangkah ke project berikutnya.

*Happy learning, and welcome to the mindset of a professional Software Engineer!* 💻🔥
