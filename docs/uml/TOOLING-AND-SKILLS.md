# Tooling and Skills Evaluation for Loopin Architecture Diagramming

Dokumen ini mencatat hasil evaluasi tool discovery dan skill selection untuk visualisasi arsitektur UML Loopin sesuai standar Phase 1.

---

## 1. Skill Discovery Process

Menggunakan `npx skills find uml`, ditemukan kandidat skill populer dalam ekosistem agent skills:
1. `cathrynlavery/diagram-design@diagram-design` (22.1K installs) — Best practice design system untuk diagram.
2. `markdown-viewer/skills@uml` (3.9K installs) — Format spesifikasi PlantUML dan Mermaid.
3. `melodic-software/claude-code-plugins@plantuml-syntax` (204 installs) — Sintaksis PlantUML 2.5.

Karena lingkungan eksekusi kita sudah memiliki runtime **Node.js v24.19.0**, **Java OpenJDK 17**, dan CLI **`npx`**, kita dapat menjalankan compiler rendering resmi tanpa mengotori dependency project Flutter Loopin (`pubspec.yaml` tetap bersih 100% read-only).

---

## 2. Diagramming Stack Selection

| Teknologi | Peran & Penggunaan di Loopin | Renderer / Engine CLI | Format Output |
|---|---|---|---|
| **PlantUML (`.puml`)** | Standar UML 2.5 Formal:<br>- Use Case Diagram<br>- Activity Diagram<br>- Class Diagram (Domain, Application, Data, Full Architecture)<br>- Sequence Diagram<br>- State Machine Diagram<br>- Component Diagram<br>- Package Diagram<br>- Deployment Diagram<br>- Object Diagram | `npx -y node-plantuml generate <file.puml> -o <file.png>` | `.puml` (source)<br>`.png` (rendered)<br>`.svg` (vector) |
| **Mermaid (`.mmd`)** | Visualisasi Arsitektur & Pelengkap Markdown:<br>- System Architecture Overview (C4 Level 1 & 2)<br>- Data Flow Diagram (DFD)<br>- Entity-Relationship Diagram (ERD)<br>- Dependency Graph | `npx -y @mermaid-js/mermaid-cli -i <file.mmd> -o <file.svg>` | `.mmd` (source)<br>`.svg` (vector)<br>`.png` (preview) |

---

## 3. Visual Design System

Mengikuti panduan Phase 5:
- **Clean & Minimal:** Tanpa ornamen dekoratif berlebihan.
- **Palet Warna Profesional:**
  - Background: Neutral Light (`#F8F9FA` / `#FFFFFF`).
  - Dark text: `#1E293B` / `#0F172A`.
  - Subtle Blue: Komponen Struktural / Presentation UI (`#2563EB`, `#DBEAFE`).
  - Muted Green: Persistence / Database (`#16A34A`, `#DCFCE7`).
  - Muted Purple: State Management & Business Logic (`#7C3AED`, `#EDE9FE`).
  - Muted Orange: External Services & Supabase Cloud (`#EA580C`, `#FFEDD5`).
  - Muted Red: Exception & Error Handling Flow (`#DC2626`, `#FEE2E2`).
- **Typography:** Font sans-serif bersih (*Inter / Helvetica / Arial*), ukuran label proporsional dan tidak berhimpitan.
