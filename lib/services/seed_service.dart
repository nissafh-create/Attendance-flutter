import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class SeedService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Populates the official academic structure with Tunisian names:
  /// - 4 Sections
  /// - 19 Classes (TI, DSI, RSI, EMB)
  /// - 10 Professors with specialties
  /// - 60 Students distributed across all classes
  Future<void> seedTunisianAcademicData(UserModel director) async {
    // 1. SECTIONS
    final sections = [
      {'id': 'it', 'name': 'Information Technology'},
      {'id': 'dsi', 'name': 'Development of Information Systems'},
      {'id': 'rsi', 'name': 'Réseaux'},
      {'id': 'emb', 'name': 'Systèmes Embarqués'},
    ];

    for (final sec in sections) {
      await _firestore.collection('sections').doc(sec['id']).set({
        'name': sec['name'],
      }, SetOptions(merge: true));
    }

    // 2. CLASSES (19 classes specified)
    final classSpecs = [
      // 1st year - Information Technology
      {'name': 'ti11', 'year': '1st year', 'section': 'Information Technology'},
      {'name': 'ti12', 'year': '1st year', 'section': 'Information Technology'},
      {'name': 'ti13', 'year': '1st year', 'section': 'Information Technology'},
      {'name': 'ti14', 'year': '1st year', 'section': 'Information Technology'},
      {'name': 'ti15', 'year': '1st year', 'section': 'Information Technology'},
      {'name': 'ti16', 'year': '1st year', 'section': 'Information Technology'},
      // 2nd year - Development of Information Systems
      {'name': 'dsi21', 'year': '2nd year', 'section': 'Development of Information Systems'},
      {'name': 'dsi22', 'year': '2nd year', 'section': 'Development of Information Systems'},
      {'name': 'dsi23', 'year': '2nd year', 'section': 'Development of Information Systems'},
      // 3rd year - Development of Information Systems
      {'name': 'dsi31', 'year': '3rd year', 'section': 'Development of Information Systems'},
      {'name': 'dsi32', 'year': '3rd year', 'section': 'Development of Information Systems'},
      {'name': 'dsi33', 'year': '3rd year', 'section': 'Development of Information Systems'},
      // 2nd year - Réseaux
      {'name': 'rsi21', 'year': '2nd year', 'section': 'Réseaux'},
      {'name': 'rsi22', 'year': '2nd year', 'section': 'Réseaux'},
      // 3rd year - Réseaux
      {'name': 'rsi31', 'year': '3rd year', 'section': 'Réseaux'},
      {'name': 'rsi32', 'year': '3rd year', 'section': 'Réseaux'},
      // 2nd year - Systèmes Embarqués
      {'name': 'emb21', 'year': '2nd year', 'section': 'Systèmes Embarqués'},
      // 3rd year - Systèmes Embarqués
      {'name': 'emb31', 'year': '3rd year', 'section': 'Systèmes Embarqués'},
    ];

    for (final c in classSpecs) {
      final docId = c['name']!;
      await _firestore.collection('classes').doc(docId).set({
        'name': c['name'],
        'year': c['year'],
        'section': c['section'],
      }, SetOptions(merge: true));
    }

    // 3. 10 PROFESSORS (with Tunisian names and real specialties)
    final professors = [
      {
        'id': 'prof_salem',
        'fullName': 'Dr. Mohamed Ben Salem',
        'email': 'm.bensalem@ecole.tn',
        'specialty': 'Développement Web & Mobile',
      },
      {
        'id': 'prof_trabelsi',
        'fullName': 'Mme. Sonia Trabelsi',
        'email': 's.trabelsi@ecole.tn',
        'specialty': 'Bases de Données & Big Data',
      },
      {
        'id': 'prof_gharbi',
        'fullName': 'M. Karim Gharbi',
        'email': 'k.gharbi@ecole.tn',
        'specialty': 'Réseaux Informatiques & Sécurité',
      },
      {
        'id': 'prof_khemir',
        'fullName': 'Dr. Anis Khemir',
        'email': 'a.khemir@ecole.tn',
        'specialty': 'Systèmes Embarqués & IoT',
      },
      {
        'id': 'prof_ayari',
        'fullName': 'Mme. Olfa Ayari',
        'email': 'o.ayari@ecole.tn',
        'specialty': 'Algorithmique & Génie Logiciel',
      },
      {
        'id': 'prof_mezni',
        'fullName': 'M. Yassine Mezni',
        'email': 'y.mezni@ecole.tn',
        'specialty': 'Cloud Computing & DevOps',
      },
      {
        'id': 'prof_bouazizi',
        'fullName': 'Mme. Rim Bouazizi',
        'email': 'r.bouazizi@ecole.tn',
        'specialty': 'Intelligence Artificielle & Data Science',
      },
      {
        'id': 'prof_jaziri',
        'fullName': 'M. Hichem Jaziri',
        'email': 'h.jaziri@ecole.tn',
        'specialty': 'Architecture des Ordinateurs & SE',
      },
      {
        'id': 'prof_mansouri',
        'fullName': 'Mme. Meriem Mansouri',
        'email': 'm.mansouri@ecole.tn',
        'specialty': 'Télécommunications & Protocoles Réseaux',
      },
      {
        'id': 'prof_cherif',
        'fullName': 'M. Tarek Cherif',
        'email': 't.cherif@ecole.tn',
        'specialty': 'Cybersécurité & Cryptographie',
      },
    ];

    for (final p in professors) {
      await _firestore.collection('users').doc(p['id']!).set({
        'fullName': p['fullName'],
        'email': p['email'],
        'role': 'teacher',
        'specialty': p['specialty'],
        'active': true,
        'createdAt': Timestamp.now(),
      }, SetOptions(merge: true));
    }

    // 4. 60 STUDENTS (Authentic Tunisian names distributed across the 19 classes)
    final studentsList = [
      // TI11
      {'name': 'Youssef Dridi', 'email': 'youssef.dridi@etudiant.tn', 'class': 'ti11'},
      {'name': 'Eya Ben Amor', 'email': 'eya.benamor@etudiant.tn', 'class': 'ti11'},
      {'name': 'Aziz Rekik', 'email': 'aziz.rekik@etudiant.tn', 'class': 'ti11'},
      // TI12
      {'name': 'Sarra Chaabane', 'email': 'sarra.chaabane@etudiant.tn', 'class': 'ti12'},
      {'name': 'Ahmed Riahi', 'email': 'ahmed.riahi@etudiant.tn', 'class': 'ti12'},
      {'name': 'Nour Ben Youssef', 'email': 'nour.benyoussef@etudiant.tn', 'class': 'ti12'},
      // TI13
      {'name': 'Fedi Mahjoub', 'email': 'fedi.mahjoub@etudiant.tn', 'class': 'ti13'},
      {'name': 'Mariem Chebbi', 'email': 'mariem.chebbi@etudiant.tn', 'class': 'ti13'},
      {'name': 'Hamza Bouzid', 'email': 'hamza.bouzid@etudiant.tn', 'class': 'ti13'},
      // TI14
      {'name': 'Ines Zouari', 'email': 'ines.zouari@etudiant.tn', 'class': 'ti14'},
      {'name': 'Rayen Jouini', 'email': 'rayen.jouini@etudiant.tn', 'class': 'ti14'},
      {'name': 'Molka Hadded', 'email': 'molka.hadded@etudiant.tn', 'class': 'ti14'},
      // TI15
      {'name': 'Bilel Kammoun', 'email': 'bilel.kammoun@etudiant.tn', 'class': 'ti15'},
      {'name': 'Chiraz Guesmi', 'email': 'chiraz.guesmi@etudiant.tn', 'class': 'ti15'},
      {'name': 'Aymen Sassi', 'email': 'aymen.sassi@etudiant.tn', 'class': 'ti15'},
      // TI16
      {'name': 'Khadija Hammami', 'email': 'khadija.hammami@etudiant.tn', 'class': 'ti16'},
      {'name': 'Skander Trabelsi', 'email': 'skander.trabelsi@etudiant.tn', 'class': 'ti16'},
      {'name': 'Sirine Masmoudi', 'email': 'sirine.masmoudi@etudiant.tn', 'class': 'ti16'},
      // DSI21
      {'name': 'Mohamed Ali Zorgui', 'email': 'mali.zorgui@etudiant.tn', 'class': 'dsi21'},
      {'name': 'Rania Ben Salah', 'email': 'rania.bensalah@etudiant.tn', 'class': 'dsi21'},
      {'name': 'Oussama Mejri', 'email': 'oussama.mejri@etudiant.tn', 'class': 'dsi21'},
      {'name': 'Wiem Jlassi', 'email': 'wiem.jlassi@etudiant.tn', 'class': 'dsi21'},
      // DSI22
      {'name': 'Khalil Belhadj', 'email': 'khalil.belhadj@etudiant.tn', 'class': 'dsi22'},
      {'name': 'Salma Ghrabi', 'email': 'salma.ghrabi@etudiant.tn', 'class': 'dsi22'},
      {'name': 'Mehdi Ben Romdhane', 'email': 'mehdi.benromdhane@etudiant.tn', 'class': 'dsi22'},
      // DSI23
      {'name': 'Hiba Louati', 'email': 'hiba.louati@etudiant.tn', 'class': 'dsi23'},
      {'name': 'Farouk Karoui', 'email': 'farouk.karoui@etudiant.tn', 'class': 'dsi23'},
      {'name': 'Amira Toumi', 'email': 'amira.toumi@etudiant.tn', 'class': 'dsi23'},
      // DSI31
      {'name': 'Seifeddine Oueslati', 'email': 'seif.oueslati@etudiant.tn', 'class': 'dsi31'},
      {'name': 'Chaima Mhadhbi', 'email': 'chaima.mhadhbi@etudiant.tn', 'class': 'dsi31'},
      {'name': 'Nader Baccouche', 'email': 'nader.baccouche@etudiant.tn', 'class': 'dsi31'},
      {'name': 'Ghofrane Snoussi', 'email': 'ghofrane.snoussi@etudiant.tn', 'class': 'dsi31'},
      // DSI32
      {'name': 'Walid Karray', 'email': 'walid.karray@etudiant.tn', 'class': 'dsi32'},
      {'name': 'Dorra Khelifi', 'email': 'dorra.khelifi@etudiant.tn', 'class': 'dsi32'},
      {'name': 'Zied Bousetta', 'email': 'zied.bousetta@etudiant.tn', 'class': 'dsi32'},
      // DSI33
      {'name': 'Tasnim Dakhli', 'email': 'tasnim.dakhli@etudiant.tn', 'class': 'dsi33'},
      {'name': 'Malek Chérif', 'email': 'malek.cherif@etudiant.tn', 'class': 'dsi33'},
      {'name': 'Asma Guellouz', 'email': 'asma.guellouz@etudiant.tn', 'class': 'dsi33'},
      // RSI21
      {'name': 'Amine Mami', 'email': 'amine.mami@etudiant.tn', 'class': 'rsi21'},
      {'name': 'Maram Abid', 'email': 'maram.abid@etudiant.tn', 'class': 'rsi21'},
      {'name': 'Houssem Guiga', 'email': 'houssem.guiga@etudiant.tn', 'class': 'rsi21'},
      // RSI22
      {'name': 'Ghada Ben Fredj', 'email': 'ghada.benfredj@etudiant.tn', 'class': 'rsi22'},
      {'name': 'Wassim Tounsi', 'email': 'wassim.tounsi@etudiant.tn', 'class': 'rsi22'},
      {'name': 'Samar Lassoued', 'email': 'samar.lassoued@etudiant.tn', 'class': 'rsi22'},
      // RSI31
      {'name': 'Ilyes Kchouk', 'email': 'ilyes.kchouk@etudiant.tn', 'class': 'rsi31'},
      {'name': 'Syrine Zaier', 'email': 'syrine.zaier@etudiant.tn', 'class': 'rsi31'},
      {'name': 'Béchir Ferchichi', 'email': 'bechir.ferchichi@etudiant.tn', 'class': 'rsi31'},
      // RSI32
      {'name': 'Manel Ben Hassen', 'email': 'manel.benhassen@etudiant.tn', 'class': 'rsi32'},
      {'name': 'Ayoub Jerbi', 'email': 'ayoub.jerbi@etudiant.tn', 'class': 'rsi32'},
      {'name': 'Ons Maalej', 'email': 'ons.maalej@etudiant.tn', 'class': 'rsi32'},
      // EMB21
      {'name': 'Montassar Ghariani', 'email': 'montassar.ghariani@etudiant.tn', 'class': 'emb21'},
      {'name': 'Sabrine Ben Said', 'email': 'sabrine.bensaid@etudiant.tn', 'class': 'emb21'},
      {'name': 'Chamseddine Arfaoui', 'email': 'chams.arfaoui@etudiant.tn', 'class': 'emb21'},
      {'name': 'Yasmine Ben Mansour', 'email': 'yasmine.benmansour@etudiant.tn', 'class': 'emb21'},
      // EMB31
      {'name': 'Anouar Ben Cheikh', 'email': 'anouar.bencheikh@etudiant.tn', 'class': 'emb31'},
      {'name': 'Nada Rebai', 'email': 'nada.rebai@etudiant.tn', 'class': 'emb31'},
      {'name': 'Taha Khedher', 'email': 'taha.khedher@etudiant.tn', 'class': 'emb31'},
      {'name': 'Ranim Ben Slama', 'email': 'ranim.benslama@etudiant.tn', 'class': 'emb31'},
    ];

    for (int i = 0; i < studentsList.length; i++) {
      final s = studentsList[i];
      final studentId = 'student_${i + 1}';
      await _firestore.collection('users').doc(studentId).set({
        'fullName': s['name'],
        'email': s['email'],
        'role': 'student',
        'classId': s['class'],
        'active': true,
        'createdAt': Timestamp.now(),
      }, SetOptions(merge: true));
    }
  }

  /// Seeds 20 official academic courses assigned to professors
  Future<void> seedOfficialCourses(UserModel director) async {
    final teachersSnap = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .get();

    final teachers = teachersSnap.docs.map((d) => UserModel.fromMap(d.data(), d.id)).toList();

    String getTeacherId(String nameFragment, String defaultId) {
      final found = teachers.where((t) => t.fullName.toLowerCase().contains(nameFragment.toLowerCase())).toList();
      return found.isNotEmpty ? found.first.uid : (teachers.isNotEmpty ? teachers.first.uid : defaultId);
    }

    final coursesList = [
      {'id': 'web_dev', 'name': 'Développement Web Moderne', 'teacher': 'salem', 'classes': ['ti11', 'ti12', 'ti13', 'dsi21']},
      {'id': 'mobile_flutter', 'name': 'Développement Mobile Flutter', 'teacher': 'salem', 'classes': ['dsi21', 'dsi22', 'dsi31']},
      {'id': 'sql_db', 'name': 'Conception de Bases de Données (SQL)', 'teacher': 'trabelsi', 'classes': ['ti11', 'ti12', 'ti14', 'dsi21']},
      {'id': 'nosql_bigdata', 'name': 'Bases de Données Avancées & NoSQL', 'teacher': 'trabelsi', 'classes': ['dsi31', 'dsi32', 'dsi33']},
      {'id': 'network_fund', 'name': 'Fondements des Réseaux Informatiques', 'teacher': 'gharbi', 'classes': ['ti11', 'ti13', 'ti15', 'rsi21']},
      {'id': 'ip_routing', 'name': 'Réseaux Locaux & Routage IP', 'teacher': 'gharbi', 'classes': ['rsi21', 'rsi22', 'rsi31']},
      {'id': 'embedded_intro', 'name': 'Introduction aux Systèmes Embarqués', 'teacher': 'khemir', 'classes': ['ti12', 'emb21']},
      {'id': 'iot_micro', 'name': 'Microcontrôleurs & IoT', 'teacher': 'khemir', 'classes': ['emb21', 'emb31']},
      {'id': 'algo_data', 'name': 'Algorithmique & Structures de Données', 'teacher': 'ayari', 'classes': ['ti11', 'ti12', 'ti13', 'ti14']},
      {'id': 'software_eng', 'name': 'Génie Logiciel & Conception UML', 'teacher': 'ayari', 'classes': ['dsi21', 'dsi22', 'dsi23']},
      {'id': 'cloud_virt', 'name': 'Virtualisation & Cloud Computing', 'teacher': 'mezni', 'classes': ['rsi31', 'rsi32', 'dsi32']},
      {'id': 'devops_ci', 'name': 'DevOps & Intégration Continue', 'teacher': 'mezni', 'classes': ['dsi31', 'dsi33']},
      {'id': 'ai_intro', 'name': 'Introduction à l\'Intelligence Artificielle', 'teacher': 'bouazizi', 'classes': ['dsi22', 'dsi31']},
      {'id': 'ml_mining', 'name': 'Machine Learning & Data Mining', 'teacher': 'bouazizi', 'classes': ['dsi32', 'dsi33']},
      {'id': 'computer_arch', 'name': 'Architecture des Ordinateurs', 'teacher': 'jaziri', 'classes': ['ti15', 'ti16', 'emb21']},
      {'id': 'os_linux', 'name': 'Systèmes d\'Exploitation Linux', 'teacher': 'jaziri', 'classes': ['ti13', 'ti14', 'rsi21']},
      {'id': 'data_transmission', 'name': 'Transmission des Données & Télécoms', 'teacher': 'mansouri', 'classes': ['rsi21', 'rsi22']},
      {'id': 'wireless_5g', 'name': 'Protocoles Réseaux Sans Fil & 5G', 'teacher': 'mansouri', 'classes': ['rsi31', 'rsi32']},
      {'id': 'network_sec', 'name': 'Sécurité des Réseaux & Pare-feu', 'teacher': 'cherif', 'classes': ['rsi22', 'rsi31']},
      {'id': 'crypto_audit', 'name': 'Cryptographie & Audit de Sécurité', 'teacher': 'cherif', 'classes': ['rsi32', 'dsi33']},
    ];

    final batch = _firestore.batch();
    for (final c in coursesList) {
      final docRef = _firestore.collection('courses').doc(c['id'] as String);
      final teacherUid = getTeacherId(c['teacher'] as String, director.uid);
      batch.set(docRef, {
        'name': c['name'],
        'teacherId': teacherUid,
        'classIds': c['classes'],
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }
}
