import 'package:flutter/material.dart';
import '../components/custom_bottom_nav_bar.dart';
import 'professional_summary_screen.dart';

/// "Build My CV" tile for the CV section (peach card with the hammer).
/// It only draws the card; what happens on tap is up to the caller.
/// Put it inside an Expanded when it sits in a Row.
class BuildMyCvCard extends StatelessWidget {
  final VoidCallback onTap;

  const BuildMyCvCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        height: 136,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF79009).withValues(alpha: 0.22),
            width: 1.5,
          ),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('🔨', style: TextStyle(fontSize: 24)),
            Spacer(),
            Text(
              'Build My CV',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            SizedBox(height: 3),
            Text(
              'AI-assisted CV builder',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: Color(0xFF667085),
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Build My CV: FRONTEND ONLY.
/// No Firebase and no network, and it never writes anything back.
///
/// Every section starts with what the user already has in their profile
/// (passed in through the constructor). The user can edit, delete or add
/// entries, but only inside this screen: nothing is saved to the profile,
/// and the next time the screen is opened it starts from the profile again.
///
/// Optional hooks for the backend:
///   onSave           Save CV   (gets every field as a map)
///   onDownload       download icon
///   onAiSuggestions  AI tips for a section. Return a list of tips and they
///                    replace the built-in ones; throw or return an empty
///                    list and the built-in tips are shown instead.
class BuildMyCvScreen extends StatefulWidget {
  final String fullName;
  final String email;
  final String phone;
  final String location;
  final String linkedin;
  final String github;
  final String professionalSummary;

  final List<String> skills;
  final List<String> educationItems;
  final List<String> projectItems;
  final List<String> experienceItems;
  final List<String> certificationItems;

  /// Older single-string way to pass education (one entry per line).
  /// Only used when [educationItems] is empty.
  final String education;

  final void Function(Map<String, dynamic> data)? onSave;
  final VoidCallback? onDownload;
  final Future<List<String>> Function(String section)? onAiSuggestions;

  const BuildMyCvScreen({
    super.key,
    this.fullName = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.linkedin = '',
    this.github = '',
    this.professionalSummary = '',
    this.skills = const [],
    this.educationItems = const [],
    this.projectItems = const [],
    this.experienceItems = const [],
    this.certificationItems = const [],
    this.education = '',
    this.onSave,
    this.onDownload,
    this.onAiSuggestions,
  });

  @override
  State<BuildMyCvScreen> createState() => _BuildMyCvScreenState();
}

class _BuildMyCvScreenState extends State<BuildMyCvScreen> {
  static const List<String> _tabs = [
    'Personal Info',
    'Professional Summary',
    'Education',
    'Skills',
    'Projects',
    'Experience',
    'Certifications',
  ];

  // Tab indexes
  static const int _personal = 0;
  static const int _summaryTab = 1;
  static const int _educationTab = 2;
  static const int _skillsTab = 3;
  static const int _projectsTab = 4;
  static const int _experienceTab = 5;
  static const int _certsTab = 6;

  /// Built-in tips shown by "AI Suggestions for This Section".
  static const Map<String, List<String>> _tips = {
    'Personal Info': [
      'Use a professional email address, for example name@gmail.com.',
      'Add your LinkedIn URL. Recruiters check it first.',
      'Add your GitHub link if you have projects to show.',
      'Write your city and country so you match local jobs.',
    ],
    'Education': [
      'Write the full degree name and the university.',
      'Add your graduation year, or the expected year.',
      'List relevant courses: Data Structures, Databases, Cloud Computing.',
      'Mention honors, hackathons or academic awards.',
    ],
    'Skills': [
      'Separate skills with commas: Python, Flutter, Firebase, Git.',
      'Put the skills from the job post you want first.',
      'Remove generic skills such as MS Office or Windows.',
      'Keep it to 8 to 12 skills you can really talk about.',
    ],
    'Projects': [
      'Say what you built and why it matters.',
      'Add numbers: "cut load time by 35%" or "500 active users".',
      'Name the tools you used (Flutter, Firebase, REST API).',
      'Add a GitHub or live demo link if you have one.',
    ],
    'Experience': [
      'Start with a strong verb: Built, Led, Improved, Automated.',
      'Say the team size and how you worked (Agile, 5 people).',
      'Describe results, not just daily tasks.',
      'Add the dates, even for short internships.',
    ],
    'Certifications': [
      'List certificates from known providers: Google, AWS, Meta, Coursera.',
      'Add the year you finished.',
      'Put the most relevant certificate first.',
    ],
  };

  // Text for the list sections (Education, Projects, Experience, Certifications)
  static const Map<int, String> _entryHints = {
    _educationTab: 'e.g. BSc Computer Science — University Name (2025)',
    _projectsTab: 'e.g. Job Portal App — what you built and the result',
    _experienceTab: 'e.g. Software Intern at Company Name · 6 months',
    _certsTab: 'e.g. Google IT Support Certificate — Coursera (2024)',
  };
  static const Map<int, String> _addLabels = {
    _educationTab: 'Add education',
    _projectsTab: 'Add project',
    _experienceTab: 'Add experience',
    _certsTab: 'Add certification',
  };
  static const Map<int, String> _emptyTexts = {
    _educationTab:
    'No education in your profile yet. Add it in your Profile, or add one here for this CV only.',
    _projectsTab:
    'No projects in your profile yet. Add them in your Profile, or add one here for this CV only.',
    _experienceTab:
    'No experience in your profile yet. Add it in your Profile, or add one here for this CV only.',
    _certsTab:
    'No certifications in your profile yet. Add them in your Profile, or add one here for this CV only.',
  };
  static const Map<int, String> _entryExamples = {
    _educationTab: 'BSc Computer Science — University Name (2025)',
    _projectsTab:
    'Job Portal App — Built a Flutter app with Firebase login and real-time job listings. Cut load time by 30% with caching.',
    _experienceTab: 'Software Intern at Company Name · 6 months (2024)',
    _certsTab: 'Google IT Support Certificate — Coursera (2024)',
  };

  int _active = 0;
  bool _loadingAi = false;

  // Personal Info and Skills are single fields
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _location;
  late final TextEditingController _linkedin;
  late final TextEditingController _github;
  late final TextEditingController _summary;
  late final TextEditingController _skills;

  // The other sections are lists of entries, one text box per entry
  late List<TextEditingController> _education;
  late List<TextEditingController> _projects;
  late List<TextEditingController> _experience;
  late List<TextEditingController> _certs;

  // Controllers of deleted entries, disposed together with the screen
  final List<TextEditingController> _removed = [];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.fullName);
    _email = TextEditingController(text: widget.email);
    _phone = TextEditingController(text: widget.phone);
    _location = TextEditingController(text: widget.location);
    _linkedin = TextEditingController(text: widget.linkedin);
    _github = TextEditingController(text: widget.github);
    _summary = TextEditingController(text: widget.professionalSummary);
    _skills = TextEditingController(text: widget.skills.join(', '));

    var edu = widget.educationItems;
    if (edu.isEmpty && widget.education.trim().isNotEmpty) {
      edu = widget.education.split('\n');
    }
    _education = _entriesFrom(edu);
    _projects = _entriesFrom(widget.projectItems);
    _experience = _entriesFrom(widget.experienceItems);
    _certs = _entriesFrom(widget.certificationItems);
  }

  List<TextEditingController> _entriesFrom(List<String> items) => items
      .where((s) => s.trim().isNotEmpty)
      .map((s) => TextEditingController(text: s))
      .toList();

  @override
  void dispose() {
    for (final c in [
      _name, _email, _phone, _location, _linkedin, _github, _summary, _skills,
    ]) {
      c.dispose();
    }
    for (final list in [_education, _projects, _experience, _certs]) {
      for (final c in list) {
        c.dispose();
      }
    }
    for (final c in _removed) {
      c.dispose();
    }
    super.dispose();
  }

  List<TextEditingController>? _listFor(int index) {
    switch (index) {
      case _educationTab:
        return _education;
      case _projectsTab:
        return _projects;
      case _experienceTab:
        return _experience;
      case _certsTab:
        return _certs;
      default:
        return null;
    }
  }

  String _t(TextEditingController c) => c.text.trim();

  List<String> _lines(List<TextEditingController> list) =>
      list.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList();

  List<String> _skillList() => _t(_skills)
      .split(RegExp(r'[,\n]'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Map<String, dynamic> _data() => {
    'fullName': _t(_name),
    'email': _t(_email),
    'phone': _t(_phone),
    'location': _t(_location),
    'linkedin': _t(_linkedin),
    'github': _t(_github),
    'professionalSummary': _t(_summary),
    'skills': _skillList(),
    'educationItems': _lines(_education),
    'projectItems': _lines(_projects),
    'experienceItems': _lines(_experience),
    'certificationItems': _lines(_certs),
  };

  // ── Entries: add / remove (this screen only) ──────────────────────────────
  void _addEntry(int index, {String text = ''}) {
    final list = _listFor(index);
    if (list == null) return;
    setState(() => list.add(TextEditingController(text: text)));
  }

  void _removeEntry(int index, TextEditingController c) {
    final list = _listFor(index);
    if (list == null) return;
    setState(() {
      list.remove(c);
      _removed.add(c);
    });
  }

  // ── "Insert Example" (generic text, not a real person) ────────────────────
  List<MapEntry<TextEditingController, String>> _fieldExamples(int index) {
    if (index == _personal) {
      return [
        MapEntry(_name, 'Alex Morgan'),
        MapEntry(_email, 'xyz@gmail.com'),
        MapEntry(_phone, '+977 98XXXXXXXX'),
        MapEntry(_location, 'City, Country'),
        MapEntry(_linkedin, 'linkedin.com/in/yourname'),
        MapEntry(_github, 'github.com/yourname'),
      ];
    }
    if (index == _skillsTab) {
      return [MapEntry(_skills, 'Python, Flutter, Firebase, Git, REST API')];
    }
    return [];
  }

  /// Single-field sections: fills only the empty fields, so nothing typed is lost.
  /// List sections: adds one example entry that can be edited or deleted.
  void _insertExample(int index) {
    final fields = _fieldExamples(index);
    if (fields.isNotEmpty) {
      for (final e in fields) {
        if (e.key.text.trim().isEmpty) e.key.text = e.value;
      }
      setState(() {});
    } else {
      _addEntry(index, text: _entryExamples[index] ?? '');
    }
  }

  // ── AI Suggestions ────────────────────────────────────────────────────────
  Future<void> _openSuggestions() async {
    if (_loadingAi) return;
    final index = _active;
    final section = _tabs[index];
    var tips = _tips[section] ?? const <String>[];

    final fetch = widget.onAiSuggestions;
    if (fetch != null) {
      setState(() => _loadingAi = true);
      try {
        final fromBackend = await fetch(section);
        if (fromBackend.isNotEmpty) tips = fromBackend;
      } catch (_) {
        // keep the built-in tips
      }
      if (!mounted) return;
      setState(() => _loadingAi = false);
    }
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: Color(0xFF5B6CFF), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'AI Suggestions: $section',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0B1220),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Tips to make this section stronger for recruiters.',
                style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
              ),
              const SizedBox(height: 14),
              for (final tip in tips)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.tips_and_updates_outlined,
                          size: 16, color: Color(0xFF16B8A6)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tip,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _insertExample(index);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Example added to this CV only. Replace it with your own details.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_note_rounded,
                      size: 20, color: Colors.white),
                  label: const Text(
                    'Insert Example',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B6CFF),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Form pieces ───────────────────────────────────────────────────────────
  Widget _tabBar() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = index == _active;
          return InkWell(
            onTap: () => setState(() => _active = index),
            borderRadius: BorderRadius.circular(100),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF0B1220) : Colors.white,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF0B1220)
                      : const Color(0xFFE5E7EB),
                  width: 1.5,
                ),
              ),
              child: Text(
                _tabs[index],
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : const Color(0xFF475467),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 14.5, color: Color(0xFF9CA3AF)),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(const Color(0xFFE5E7EB)),
      enabledBorder: border(const Color(0xFFE5E7EB)),
      focusedBorder: border(const Color(0xFF16B8A6)),
    );
  }

  Widget _field(
      String hint,
      TextEditingController c, {
        int lines = 1,
        TextInputType? type,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: type,
        minLines: lines,
        maxLines: lines,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 14.5, color: Color(0xFF111827)),
        decoration: _decoration(hint),
      ),
    );
  }

  Widget _entryRow(int index, TextEditingController c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              key: ObjectKey(c),
              controller: c,
              minLines: 1,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 14.5, color: Color(0xFF111827)),
              decoration: _decoration(_entryHints[index] ?? ''),
            ),
          ),
          IconButton(
            tooltip: 'Remove from this CV',
            icon: const Icon(Icons.delete_outline_rounded,
                size: 22, color: Color(0xFF9CA3AF)),
            onPressed: () => _removeEntry(index, c),
          ),
        ],
      ),
    );
  }

  Widget _entryList(int index) {
    final list = _listFor(index) ?? <TextEditingController>[];
    return Column(
      children: [
        if (list.isEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Text(
              _emptyTexts[index] ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: Color(0xFF9CA3AF),
              ),
            ),
          )
        else
          for (final c in list) _entryRow(index, c),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => _addEntry(index),
              icon: const Icon(Icons.add_rounded,
                  size: 20, color: Color(0xFF16B8A6)),
              label: Text(
                _addLabels[index] ?? 'Add',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF16B8A6),
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: const Color(0xFFE6F9F7),
                side: const BorderSide(color: Color(0xFFA7F3E4)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _formFields() {
    switch (_active) {
      case _personal:
        return [
          _field('Full name', _name),
          _field('Email (e.g. xyz@gmail.com)', _email,
              type: TextInputType.emailAddress),
          _field('Phone', _phone, type: TextInputType.phone),
          _field('Location (City, Country)', _location),
          _field('LinkedIn URL', _linkedin, type: TextInputType.url),
          _field('GitHub URL', _github, type: TextInputType.url),
        ];
      case _summaryTab:
        return [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final updated = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProfessionalSummaryScreen(
                        initialSummary: _summary.text,
                        fullName: _name.text,
                        targetRole: 'Software Developer',
                        skills: _skillList(),
                        experienceItems: _lines(_experience),
                        projectItems: _lines(_projects),
                        educationItems: _lines(_education),
                      ),
                    ),
                  );
                  if (updated != null) {
                    setState(() {
                      _summary.text = updated;
                    });
                  }
                },
                icon: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                label: const Text(
                  '✨ Generate / Edit Professional Summary with AI',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF79009),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
          ),
          _field('Professional Summary (edit or type here)', _summary, lines: 6),
        ];
      case _skillsTab:
        return [
          _field('Skills, separated by commas (e.g. Python, Flutter, Git)',
              _skills,
              lines: 3),
        ];
      default:
        return [_entryList(_active)];
    }
  }

  Widget _sectionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0F2F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _tabs[_active],
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B1220),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Taken from your profile. Edit it here for this CV only: your profile stays unchanged.',
            style: TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF667085)),
          ),
          const SizedBox(height: 14),
          ..._formFields(),
        ],
      ),
    );
  }

  Widget _aiButton() {
    return InkWell(
      onTap: _openSuggestions,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: const Color(0xFFEEF0FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFC7CDFF), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_loadingAi)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF5B6CFF),
                ),
              )
            else
              const Icon(Icons.auto_awesome, size: 16, color: Color(0xFF5B6CFF)),
            const SizedBox(width: 8),
            const Text(
              'AI Suggestions for This Section',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF3B4FD6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Live Preview ──────────────────────────────────────────────────────────
  Widget _previewLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: Color(0xFF16B8A6),
      ),
    );
  }

  /// Real text in [style], or a muted italic placeholder when it is empty.
  Widget _value(String text, String placeholder, TextStyle style) {
    if (text.isNotEmpty) return Text(text, style: style);
    return Text(
      placeholder,
      style: style.copyWith(
        color: const Color(0xFFB0B7C3),
        fontStyle: FontStyle.italic,
        fontWeight: FontWeight.w400,
      ),
    );
  }

  Widget _divider() => const Divider(height: 22, color: Color(0xFFF0F2F5));

  /// One Text per entry, with a small gap between them.
  List<Widget> _entryTexts(List<String> lines, TextStyle style) => [
    for (int i = 0; i < lines.length; i++)
      Padding(
        padding: EdgeInsets.only(bottom: i == lines.length - 1 ? 0 : 5),
        child: Text(lines[i], style: style),
      ),
  ];

  Widget _livePreview() {
    const bold13 = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Color(0xFF111827),
    );
    const grey13 = TextStyle(
      fontSize: 13,
      height: 1.4,
      color: Color(0xFF667085),
    );
    const dark125 = TextStyle(
      fontSize: 12.5,
      height: 1.4,
      color: Color(0xFF374151),
    );

    final contact =
    [_t(_email), _t(_location)].where((s) => s.isNotEmpty).join(' · ');
    final edu = _lines(_education);
    final skills = _skillList().join(' · ');
    final projects = _lines(_projects);
    final experience = _lines(_experience);
    final certs = _lines(_certs);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1220),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              gradient: const LinearGradient(
                colors: [Color(0xFF16B8A6), Color(0xFF5B6CFF)],
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, size: 12, color: Colors.white),
                SizedBox(width: 5),
                Text(
                  'Live Preview',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _value(
                  _t(_name),
                  'Your Name',
                  const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0B1220),
                  ),
                ),
                const SizedBox(height: 3),
                _value(
                  contact,
                  'xyz@gmail.com · City, Country',
                  const TextStyle(fontSize: 12.5, color: Color(0xFF667085)),
                ),
                _divider(),
                _previewLabel('EDUCATION'),
                const SizedBox(height: 4),
                if (edu.isEmpty)
                  _value('', 'Degree — University', bold13)
                else
                  ..._entryTexts(edu, bold13),
                _divider(),
                _previewLabel('SKILLS'),
                const SizedBox(height: 4),
                _value(skills, 'Skill 1 · Skill 2 · Skill 3', grey13),
                if (projects.isNotEmpty) ...[
                  _divider(),
                  _previewLabel('PROJECTS'),
                  const SizedBox(height: 4),
                  ..._entryTexts(projects, dark125),
                ],
                if (experience.isNotEmpty) ...[
                  _divider(),
                  _previewLabel('EXPERIENCE'),
                  const SizedBox(height: 4),
                  ..._entryTexts(experience, dark125),
                ],
                if (certs.isNotEmpty) ...[
                  _divider(),
                  _previewLabel('CERTIFICATIONS'),
                  const SizedBox(height: 4),
                  ..._entryTexts(certs, dark125),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionRow() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: () => widget.onSave?.call(_data()),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B1220),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Save CV',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        InkWell(
          onTap: widget.onDownload,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFE6F9F7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFA7F3E4)),
            ),
            child: const Icon(
              Icons.download_rounded,
              size: 22,
              color: Color(0xFF16B8A6),
            ),
          ),
        ),
      ],
    );
  }

  // ── Screen ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111827)),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Build My CV',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B1220),
              ),
            ),
            Text(
              'AI-assisted CV builder',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF667085)),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _tabBar(),
            const SizedBox(height: 16),
            _sectionCard(),
            const SizedBox(height: 14),
            _aiButton(),
            const SizedBox(height: 16),
            _livePreview(),
            const SizedBox(height: 16),
            _actionRow(),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: -1),
    );
  }
}