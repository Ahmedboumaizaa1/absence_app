import 'package:flutter/material.dart';

import '../models/models.dart';
import 'widgets.dart';

enum _AssistantLanguage { english, french, tunisian }

class _ChatMessage {
  const _ChatMessage(this.text, {required this.isUser});

  final String text;
  final bool isUser;
}

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, required this.role});

  final Role role;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  _AssistantLanguage _language = _AssistantLanguage.english;
  final List<_ChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _messages.add(_ChatMessage(_intro, isUser: false));
  }

  String get _intro => switch ((_language, widget.role)) {
        (_AssistantLanguage.english, Role.student) =>
          'Hi! I can help with your attendance, timetable and absence claims. I don’t have access to your university’s official or live information.',
        (_AssistantLanguage.english, Role.teacher) =>
          'Hi! I can help with class attendance, session validation and student claims. I don’t have access to your university’s official or live information.',
        (_AssistantLanguage.english, Role.director) =>
          'Hi! I can help with attendance indicators, escalated disputes and the audit log. I don’t have access to your university’s official or live information.',
        (_AssistantLanguage.french, Role.student) =>
          'Bonjour ! Je peux vous aider avec votre assiduité, votre emploi du temps et les réclamations d’absence. Je n’ai pas accès aux informations officielles ou en temps réel de votre université.',
        (_AssistantLanguage.french, Role.teacher) =>
          'Bonjour ! Je peux vous aider avec l’appel, la validation des séances et le traitement des réclamations. Je n’ai pas accès aux informations officielles ou en temps réel de votre université.',
        (_AssistantLanguage.french, Role.director) =>
          'Bonjour ! Je peux vous aider avec les indicateurs d’assiduité, les litiges transmis et le journal d’audit. Je n’ai pas accès aux informations officielles ou en temps réel de votre université.',
        (_AssistantLanguage.tunisian, Role.student) =>
          'عسلامة! نجم نعاونك في الحضور، emploi du temps والاعتراض على الغياب. ما عنديش accès للمعلومات الرسمية والمحيّنة متاع جامعتك.',
        (_AssistantLanguage.tunisian, Role.teacher) =>
          'عسلامة! نجم نعاونك في تسجيل الحضور، تثبيت الحصص ومراجعة مطالب الطلبة. ما عنديش accès للمعلومات الرسمية والمحيّنة متاع جامعتك.',
        (_AssistantLanguage.tunisian, Role.director) =>
          'عسلامة! نجم نعاونك في مؤشرات الحضور، النزاعات وسجلّ التدقيق. ما عنديش accès للمعلومات الرسمية والمحيّنة متاع جامعتك.',
      };

  String get _disclaimer => switch (_language) {
        _AssistantLanguage.english =>
          'General guidance only · Check your university’s official sources',
        _AssistantLanguage.french =>
          'Conseils généraux · Vérifiez les sources officielles de votre université',
        _AssistantLanguage.tunisian =>
          'معلومات عامة · ثبّت من المصادر الرسمية متاع جامعتك',
      };

  List<String> get _suggestions => switch ((_language, widget.role)) {
        (_AssistantLanguage.english, Role.student) => const [
            'Where can I see my attendance?',
            'Where can I see my timetable?',
            'How do I contest an absence?',
          ],
        (_AssistantLanguage.english, Role.teacher) => const [
            'How do I mark attendance?',
            'How do I validate a session?',
            'How do I handle student claims?',
          ],
        (_AssistantLanguage.english, Role.director) => const [
            'How do I review attendance statistics?',
            'How do I make a final dispute decision?',
            'Where can I review the audit log?',
          ],
        (_AssistantLanguage.french, Role.student) => const [
            'Où voir mon assiduité ?',
            'Où voir mon emploi du temps ?',
            'Comment contester une absence ?',
          ],
        (_AssistantLanguage.french, Role.teacher) => const [
            'Comment faire l’appel ?',
            'Comment valider une séance ?',
            'Comment traiter les réclamations ?',
          ],
        (_AssistantLanguage.french, Role.director) => const [
            'Comment consulter les statistiques ?',
            'Comment trancher un litige ?',
            'Où consulter le journal d’audit ?',
          ],
        (_AssistantLanguage.tunisian, Role.student) => const [
            'Win nal9a assiduité mte3i ?',
            'Win nal9a emploi du temps ?',
            'Kifech na3mel réclamation ?',
          ],
        (_AssistantLanguage.tunisian, Role.teacher) => const [
            'Kifech nsajjel el 7dhour ?',
            'Kifech nvalidi séance ?',
            'Kifech nراجع réclamations ?',
          ],
        (_AssistantLanguage.tunisian, Role.director) => const [
            'Win nal9a statistiques el 7dhour ?',
            'Kifech nقرر fi litige ?',
            'Win nal9a journal d’audit ?',
          ],
      };

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _selectLanguage(_AssistantLanguage language) {
    setState(() {
      _language = language;
      if (_messages.length == 1 && !_messages.single.isUser) {
        _messages[0] = _ChatMessage(_intro, isUser: false);
      }
    });
  }

  void _send([String? suggestion]) {
    final question = (suggestion ?? _controller.text).trim();
    if (question.isEmpty) return;

    setState(() {
      _messages
        ..add(_ChatMessage(question, isUser: true))
        ..add(_ChatMessage(_answerFor(question), isUser: false));
      _controller.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _answerFor(String question) {
    final text = _normalize(question);
    final topic = _topicFor(text);
    final roleAnswer = _roleAnswerFor(topic);
    if (roleAnswer != null) return roleAnswer;

    return switch ((_language, topic)) {
      (_AssistantLanguage.english, 'registration') =>
        'Registration rules and deadlines vary by university and program. Check your university’s admissions page or student office for the required documents and dates.',
      (_AssistantLanguage.french, 'registration') =>
        'Les conditions et dates d’inscription varient selon l’université et la formation. Consultez la page des admissions ou le service de scolarité pour connaître les pièces et délais requis.',
      (_AssistantLanguage.tunisian, 'registration') =>
        'شروط وآجال الترسيم يختلفوا من جامعة لاختصاص. شوف الموقع الرسمي متاع الجامعة ولا اسأل مصلحة شؤون الطلبة على الوثائق والآجال.',
      (_AssistantLanguage.english, 'timetable') =>
        'In this app, open “Emploi du temps” to see your classes. For room changes or the official academic calendar, check your university’s announcements.',
      (_AssistantLanguage.french, 'timetable') =>
        'Dans cette application, ouvrez « Emploi du temps » pour consulter vos cours. Pour les changements de salle ou le calendrier officiel, vérifiez les annonces de votre université.',
      (_AssistantLanguage.tunisian, 'timetable') =>
        'في التطبيق هذا، ادخل لـ « Emploi du temps » باش تشوف الكور متاعك. تبديلات القاعات والروزنامة الرسمية تلقاهم في إعلانات الجامعة.',
      (_AssistantLanguage.english, 'exams') =>
        'Exam dates and rules are set by each university and program. Check the official exam calendar and contact your department if anything is unclear.',
      (_AssistantLanguage.french, 'exams') =>
        'Les dates et règles des examens sont fixées par chaque université et formation. Consultez le calendrier officiel et contactez votre département en cas de doute.',
      (_AssistantLanguage.tunisian, 'exams') =>
        'مواعيد وقوانين الامتحانات تحددهم الجامعة والاختصاص. شوف روزنامة الامتحانات الرسمية واسأل القسم متاعك كان فما حاجة موش واضحة.',
      (_AssistantLanguage.english, 'fees') =>
        'Tuition, fees and scholarship eligibility depend on your university and personal situation. Please confirm amounts and deadlines with the official finance or student-aid office.',
      (_AssistantLanguage.french, 'fees') =>
        'Les frais et les critères de bourse dépendent de l’université et de votre situation. Confirmez les montants et délais auprès du service financier ou social officiel.',
      (_AssistantLanguage.tunisian, 'fees') =>
        'المعاليم وشروط المنحة يتبدلوا حسب الجامعة والوضعية متاعك. ثبّت في المبالغ والآجال مع المصلحة المالية ولا الاجتماعية الرسمية.',
      (_AssistantLanguage.english, 'attendance') =>
        'You can review attendance in “Mon assiduité”. If an absence is incorrect, open its details and submit a claim; your teacher reviews it and it may be escalated to the director.',
      (_AssistantLanguage.french, 'attendance') =>
        'Consultez « Mon assiduité » pour suivre vos présences. Si une absence est incorrecte, ouvrez son détail et déposez une réclamation ; l’enseignant l’examinera et elle pourra être transmise à la direction.',
      (_AssistantLanguage.tunisian, 'attendance') =>
        'تنجم تتابع الحضور متاعك في « Mon assiduité ». كان الغياب موش صحيح، افتح التفاصيل وقدّم réclamation؛ الأستاذ يراجعها وتنجم توصل للإدارة.',
      (_AssistantLanguage.english, 'claim') =>
        'In this app, open “Mon assiduité”, find the relevant absence and choose “Contester”. Add a short explanation. Your teacher reviews the claim; rejected claims can be escalated to the director.',
      (_AssistantLanguage.french, 'claim') =>
        'Dans l’application, ouvrez « Mon assiduité », trouvez l’absence concernée et choisissez « Contester ». Ajoutez une explication. L’enseignant examine la demande ; un refus peut être transmis à la direction.',
      (_AssistantLanguage.tunisian, 'claim') =>
        'في التطبيق، امشي لـ « Mon assiduité »، اختار الغياب واضغط « Contester » واكتب السبب. الأستاذ يراجع المطلب؛ كان يرفضو تنجم تصعّد الموضوع للإدارة.',
      (_AssistantLanguage.english, 'contact') =>
        'For official answers, contact your department’s student office or use the contact details on your university’s official website. I don’t have access to a university directory.',
      (_AssistantLanguage.french, 'contact') =>
        'Pour une réponse officielle, contactez la scolarité de votre département ou consultez les coordonnées sur le site officiel de votre université. Je n’ai pas accès à son annuaire.',
      (_AssistantLanguage.tunisian, 'contact') =>
        'باش تاخو إجابة رسمية، كلم مصلحة شؤون الطلبة متاع قسمك ولا شوف أرقام الاتصال في الموقع الرسمي للجامعة. ما عنديش دليل اتصال بالجامعة.',
      (_AssistantLanguage.english, _) =>
        'I can help with general questions about registration, timetables, exams, fees, attendance and student services. I don’t know your university’s official policies or live updates, so please verify important details with the university.',
      (_AssistantLanguage.french, _) =>
        'Je peux vous renseigner de façon générale sur les inscriptions, les cours, les examens, les frais, l’assiduité et les services étudiants. Je ne connais pas les règles officielles ni les mises à jour de votre université ; vérifiez les informations importantes auprès de celle-ci.',
      (_AssistantLanguage.tunisian, _) =>
        'نجم نعاونك بمعلومات عامة على الترسيم، الكور، الامتحانات، المعاليم والحضور. ما نعرفش القوانين الرسمية ولا الأخبار المحيّنة متاع جامعتك؛ ثبّت المعلومات المهمة من الجامعة.',
    };
  }

  String? _roleAnswerFor(String topic) =>
      switch ((widget.role, _language, topic)) {
        (Role.teacher, _AssistantLanguage.english, 'attendance') =>
          'Open “Emploi du temps”, choose the class session, record each student’s attendance and validate the session when the roll call is complete.',
        (Role.teacher, _AssistantLanguage.french, 'attendance') =>
          'Ouvrez « Emploi du temps », choisissez la séance, saisissez la présence de chaque étudiant puis validez la séance une fois l’appel terminé.',
        (Role.teacher, _AssistantLanguage.tunisian, 'attendance') =>
          'ادخل لـ « Emploi du temps »، اختار الحصة، سجّل حضور الطلبة وبعد ثبّت الحصة كي تكمل.',
        (Role.teacher, _AssistantLanguage.english, 'validation') =>
          'Open the class from “Emploi du temps”, review the attendance entries and choose “Valider la séance” to confirm the roll call.',
        (Role.teacher, _AssistantLanguage.french, 'validation') =>
          'Ouvrez le cours dans « Emploi du temps », vérifiez les présences puis choisissez « Valider la séance » pour confirmer l’appel.',
        (Role.teacher, _AssistantLanguage.tunisian, 'validation') =>
          'افتح الكور من « Emploi du temps »، راجع الحضور واضغط « Valider la séance » باش تثبّت تسجيل الحضور.',
        (Role.teacher, _AssistantLanguage.english, 'claim') =>
          'Open “Réclamations” to review a student’s claim. You can accept it or reject it with a note; rejected claims may be escalated to the director.',
        (Role.teacher, _AssistantLanguage.french, 'claim') =>
          'Ouvrez « Réclamations » pour examiner la demande. Vous pouvez l’accepter ou la rejeter avec une note ; un refus peut être transmis à la direction.',
        (Role.teacher, _AssistantLanguage.tunisian, 'claim') =>
          'ادخل لـ « Réclamations » وراجع المطلب. تنجم تقبلو ولا ترفضو مع ملاحظة؛ الرفض ينجم يتصعّد للمدير.',
        (Role.director, _AssistantLanguage.english, 'statistics') =>
          'Open “Tableau de bord” to review attendance indicators and students who have reached the absence alert threshold.',
        (Role.director, _AssistantLanguage.french, 'statistics') =>
          'Ouvrez « Tableau de bord » pour consulter les indicateurs d’assiduité et les étudiants ayant atteint le seuil d’alerte.',
        (Role.director, _AssistantLanguage.tunisian, 'statistics') =>
          'ادخل لـ « Tableau de bord » باش تشوف مؤشرات الحضور والطلبة اللي وصلوا لحدّ الغيابات.',
        (Role.director, _AssistantLanguage.english, 'claim') =>
          'Open “Litiges” to review cases escalated to you. Record your final decision there; it closes the dispute.',
        (Role.director, _AssistantLanguage.french, 'claim') =>
          'Ouvrez « Litiges » pour examiner les dossiers transmis à la direction et y enregistrer votre décision finale.',
        (Role.director, _AssistantLanguage.tunisian, 'claim') =>
          'ادخل لـ « Litiges » باش تراجع الملفات اللي تصعّدتلك وتسجّل القرار النهائي.',
        (Role.director, _AssistantLanguage.english, 'audit') =>
          'Open “Journal” to review the audit history of attendance changes, claims and decisions.',
        (Role.director, _AssistantLanguage.french, 'audit') =>
          'Ouvrez « Journal » pour consulter l’historique des modifications de présence, des réclamations et des décisions.',
        (Role.director, _AssistantLanguage.tunisian, 'audit') =>
          'ادخل لـ « Journal » باش تراجع تاريخ تغييرات الحضور، المطالب والقرارات.',
        _ => null,
      };

  static String _topicFor(String text) {
    if (_containsAny(text, [
      'admission',
      'enroll',
      'enrol',
      'registration',
      'register',
      'inscription',
      'inscrire',
      'n9ayed',
      'nsajjel',
      'nsejjel',
      'تسجيل',
      'ترسيم',
    ])) {
      return 'registration';
    } else if (_containsAny(text, [
      'timetable',
      'schedule',
      'class',
      'course',
      'emploi du temps',
      'horaire',
      'cours',
      'planning',
      'wa9t',
      'وقتاش',
      'جدول',
    ])) {
      return 'timetable';
    } else if (_containsAny(text, [
      'exam',
      'examen',
      'revision',
      'test',
      'imtihan',
      'امتحان',
    ])) {
      return 'exams';
    } else if (_containsAny(text, [
      'validate',
      'validation',
      'valider',
      'validez',
      'nvalidi',
      'confirm',
      'confirmer',
    ])) {
      return 'validation';
    } else if (_containsAny(text, [
      'statistic',
      'statistics',
      'statistique',
      'statistiques',
      'dashboard',
      'indicator',
      'indicateur',
      'indicateurs',
      'taux',
    ])) {
      return 'statistics';
    } else if (_containsAny(text, [
      'audit',
      'journal',
      'log',
      'historique',
    ])) {
      return 'audit';
    } else if (_containsAny(text, [
      'fee',
      'tuition',
      'scholarship',
      'bourse',
      'frais',
      'payment',
      'cost',
      'مصاريف',
      'منحة',
    ])) {
      return 'fees';
    } else if (_containsAny(text, [
      'claim',
      'claims',
      'appeal',
      'contest',
      'contester',
      'contestation',
      'complaint',
      'reclamation',
      'reclamations',
      'reclamer',
      'dispute',
      'disputes',
      'litige',
      'litiges',
      'اعتراض',
    ])) {
      return 'claim';
    } else if (_containsAny(text, [
      'attendance',
      'absence',
      'absent',
      'late',
      'present',
      'assiduite',
      'retard',
      'presence',
      'appel',
      'ghiyeb',
      '7dhour',
      'غياب',
      'حضور',
    ])) {
      return 'attendance';
    } else if (_containsAny(text, [
      'contact',
      'help',
      'support',
      'office',
      'secretariat',
      'administration',
      'email',
      'وين',
      'شكون',
    ])) {
      return 'contact';
    }
    return 'unknown';
  }

  static bool _containsAny(String text, List<String> terms) =>
      terms.any((term) {
        if (RegExp(r'[\u0600-\u06FF]').hasMatch(term)) {
          return text.contains(term);
        }
        return RegExp(
          '(^|[^a-z0-9])${RegExp.escape(term)}([^a-z0-9]|\$)',
        ).hasMatch(text);
      });

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll('é', 'e')
      .replaceAll('è', 'e')
      .replaceAll('ê', 'e')
      .replaceAll('à', 'a')
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('ï', 'i')
      .replaceAll('ô', 'o')
      .replaceAll('ù', 'u')
      .replaceAll('û', 'u')
      .replaceAll('ç', 'c');

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assistant universitaire'),
      ),
      body: SafeArea(
        child: AppContent(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            children: [
              SegmentedButton<_AssistantLanguage>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: _AssistantLanguage.english,
                    label: Text('English'),
                  ),
                  ButtonSegment(
                    value: _AssistantLanguage.french,
                    label: Text('Français'),
                  ),
                  ButtonSegment(
                    value: _AssistantLanguage.tunisian,
                    label: Text('تونسي'),
                  ),
                ],
                selected: {_language},
                onSelectionChanged: (selection) =>
                    _selectLanguage(selection.first),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _disclaimer,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final suggestion in _suggestions)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ActionChip(
                          label: Text(suggestion),
                          onPressed: () => _send(suggestion),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    return Align(
                      alignment: message.isUser
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 500),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: message.isUser
                              ? colors.primaryContainer
                              : colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(message.text),
                      ),
                    );
                  },
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: switch (_language) {
                          _AssistantLanguage.english => 'Ask a question…',
                          _AssistantLanguage.french => 'Posez votre question…',
                          _AssistantLanguage.tunisian => 'اسأل على اللي تحب…',
                        },
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Envoyer',
                    onPressed: () => _send(),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
