# App Overview — School Attendance Management Platform

A centralized, real-time Flutter + Firebase platform for tracking student attendance, handling absence claims, managing school timetables, and querying academic insights via an AI assistant.

---

## Tech Stack
- **Frontend:** Flutter (Web & Mobile responsive UI, Material 3 pastel theme)
- **Authentication:** Firebase Authentication (Email & Password, UID-linked roles)
- **Database:** Cloud Firestore (real-time streams, role-based security rules, immutable audit logs)
- **AI Assistant:** Groq LLM API (`qwen/qwen3.8-27b` with fallback)

---

## Roles & Core Functionalities

### 1. Student (`Élève`)
- **Interactive Timetable (Landing Screen):** View weekly grid or swipeable daily schedule, navigate weeks or jump to today, distinguish ongoing/next/past sessions, self-declare **Présent / Absent** on the day of class, or open a claim directly if marked absent.
- **Home & History:** View overall attendance rate, counts (present, absent, late, excused), and detailed per-course session history.
- **Claims (`Réclamations`):** Submit absence justifications and track status updates from teachers or the director.
- **AI Assistant:** Ask natural-language questions scoped strictly to personal attendance and claims.

### 2. Teacher (`Enseignant`)
- **Interactive Timetable (Landing Screen):** View weekly or daily teaching schedule, filter by class, see live attendance counts per session, or mark all students present in one tap.
- **Attendance Sheet (`Feuille d'appel`):** Record `Présent`, `Absent`, `En retard`, or `Excusé` per student, review student self-declarations, and validate the sheet (writes to audit logs).
- **Claims Review:** Accept (automatically converts absence to `excused`), reject, or escalate student claims to the Director.
- **AI Assistant:** Query statistics for assigned courses, classes, and pending claims.

### 3. Director (`Directeur`)
- **Dashboard (`Tableau de bord`):** View school-wide KPIs (total students, escalated claims, overall absence rates per class via bar charts, and students exceeding the absence warning threshold).
- **Users Management:** Create, search, filter, edit, or deactivate Student, Teacher, and Director accounts with role-specific icons and a pinned Director card.
- **Timetable, Classes & Courses:**
  - **Interactive Timetable:** Filter by class, teacher, or room; tap an empty slot to add a session; tap any session to view attendance summary, session audit history, edit/move, or delete it.
  - **Classes & Filières:** Browse and filter classes using Year and Section dropdowns, or add new cohorts.
  - **Courses:** Create courses linked to a responsible professor and multiple assigned classes.
- **Escalated Claims:** Arbitrate final decisions on claims escalated by teachers.
- **Audit Journal (`Journal d'audit`):** Read-only, write-once chronological log of all attendance validations, self-declarations, claim decisions, and timetable/user edits.
- **AI Assistant:** Query global school metrics, teacher workloads, class attendance rates, and absence trends.
