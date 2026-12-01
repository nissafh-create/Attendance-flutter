# AI Compte Rendu

- **IDE:** Antigravity
- **AI Assistant / Models:** Gemini & Claude Sonnet (via Google Antigravity)
- **Project:** School Attendance Management Platform (`attendance_app`)
- **Repository:** `https://github.com/nissafh-create/Attendance-flutter`

---

## Part 1 — Initial Contexts & Setup Summary

### Context 1: Full Platform Specification
- **Prompt Summary:** Requested rebuilding the Flutter + Firebase application to match the complete School Attendance Management specification (three roles: Student, Teacher, Director; Firestore collections; attendance validation rules; claim escalation workflow; and audit logging).
- **Solution:** Built the full multi-role Flutter architecture with Firebase Auth, Cloud Firestore services, Material 3 pastel role themes, dashboards, and audit logging.

### Context 2: AI Assistant Integration (Groq)
- **Prompt Summary:** Requested adding an AI chat assistant accessible to all three roles via Groq LLM, strictly read-only, answering in French from role-scoped Firestore data, and logging queries to the audit trail.
- **Solution:** Implemented `AiService` and `AiContextBuilder` to build compact JSON context per role, query the Groq API, and record every query in `auditLogs`.

### Context 3: Repository & Firebase Configuration
- **Prompt Summary:** Requested pushing all code to GitHub (`nissafh-create/Attendance-flutter`) and configuring Firebase project `attendance-flutter-e2399` and `.env` for Groq, while troubleshooting a login 400 error caused by a trailing space in the Firebase email and browser storage warnings.
- **Solution:** Configured `firebase_options.dart`, `firestore.rules`, and `.env`, pushed the repository to `main`, and resolved the login 400 error by identifying the malformed email string in Firebase Auth.

---

## Part 2 — Chronological Prompts & Solutions

1. **Prompt:** *"Why is the option to add the student's class disabled in the admin dashboard?"*
   - **Solution:** Enabled the class dropdown selector when adding or editing students in the Director user management dialog so classes load dynamically from Firestore.

2. **Prompt:** *"Do not generate class names automatically; ask me for the class names and collection fields first. When adding classes, what do you mean by class—the student's level or the room—and why is an academic year field needed?"*
   - **Solution:** Clarified that "class" refers to the student cohort/group (`ti11`–`ti16`, etc.), removed the unnecessary academic year field, and implemented a `sections` collection/dropdown (`Information Technology`, etc.).

3. **Prompt:** *"Here are the class specifications: `ti11` to `ti16`, year `1st year`, section `Information Technology` (as a dropdown). Please create them along with the professors and students."*
   - **Solution:** Built the `SeedService` academic structure with 4 sections, 18 classes (`ti11`–`ti16`, `dsi`, `rsi`, `emb`), 10 professors, and 58 students.

4. **Prompt:** *"Are you sure you added the professors and students? I reloaded the app and they are not appearing."*
   - **Solution:** Diagnosed a Firestore permission error caused by missing security rules for `sections` and deployed updated `firestore.rules` allowing authenticated access.

5. **Prompt:** *"Can you make it so that in the Users list, the Director is always pinned to the top?"*
   - **Solution:** Updated the user list sorting logic in `DirectorUsersScreen` to pin Director accounts to the top with a purple highlight card and an `"Épinglé"` badge.

6. **Prompt:** *"Please remove the temporary seed/load button since the data is added, add filtering by year and section in the Timetable section, and give each user role a specific icon instead of initials."*
   - **Solution:** Removed the temporary seed UI button, replaced user avatar initials with role-specific icons (Director, Teacher, Student), and started adding class filters.

7. **Prompt:** *"There are compilation errors in the code."*
   - **Solution:** Fixed the `escalateClaim` method signature mismatch in `TeacherClaimsScreen` and added the missing `AppTheme` import in `StudentHistoryScreen`.

8. **Prompt:** *"I tried logging in as the Director again and got 'Profil introuvable dans Firestore'. Also, you seeded users with manual Firestore IDs without creating them in Firebase Authentication—can you fix that and set `'00114477'` as the password for all users?"*
   - **Solution:** Created real Firebase Auth accounts with password `"00114477"` for the Director, all 10 professors, and all 58 students, and synchronized every Firestore `/users/{uid}` document ID with its real Auth UID.

9. **Prompt:** *"In the Director dashboard, the Director user is appearing twice."*
   - **Solution:** Deleted the stale legacy Director document in Firestore so only the active Auth-linked Director profile remained.

10. **Prompt:** *"In class filtering, filtering by Information Technology shows no `ti*` classes. Please use dropdown menus for section and year, increase the top margin above the timetable filters, log the seeded additions in the Audit Journal, and add 20 academic courses."*
    - **Solution:** Added side-by-side Year and Section dropdowns with case-insensitive matching, increased spacing (`20px`) above session filters, seeded 20 official courses mapped to professors' UIDs, and wrote corresponding entries in `auditLogs`.

11. **Prompt:** *"I got an error when trying to use the AI assistant."* *(Groq returned 404 model decommissioned)*
    - **Solution:** Replaced the decommissioned `llama-3.3-70b-versatile` model in `AiService` with active Groq models (`qwen/qwen3.8-27b` and `openai/gpt-oss-120b` fallback).

12. **Prompt:** *"Since you already added the 20 courses, the button to load courses in the UI is unnecessary."*
    - **Solution:** Removed the redundant load-courses button from the Courses tab in `DirectorTimetableScreen`.

13. **Prompt:** *"When I opened the classes list, there is a horizontal overflow error beside the icons. Please fix it."*
    - **Solution:** Wrapped long text titles and user/teacher names next to icons in `Expanded` or `Flexible` widgets with `TextOverflow.ellipsis` across all list views.

14. **Prompt:** *"When adding a new course, only the professor is selected and not the classes. Also, why can't the AI answer questions about total absences or which teacher teaches the most classes? Please also make the timetable fully interactive per Section 16 specs, and seed realistic student absences, claims, and matching audit logs."*
    - **Solution:** Added multi-class `FilterChip` selection to the Add Course dialog, seeded 296 attendance records, 4 claims, and matching audit logs, enriched `AiContextBuilder` with totals and teacher workload, and built the reusable `InteractiveTimetable` widget (weekly/daily views, week/date navigation, role-based quick actions, hover tooltips, and default landing screen for students and teachers).

15. **Prompt:** *"Can you create a `compte rendu` folder containing a simple `AI Compte Rendu` Markdown file (with IDE/AI version, context summary, and polished prompts with 1–2 sentence solutions) and an `App Overview` Markdown file?"*
    - **Solution:** Created the `compte rendu/` folder containing `ai_compte_rendu.md` and `app_overview.md` with concise, structured documentation.
