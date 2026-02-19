import 'package:flutter/material.dart';
import '../../../core/auth_token_storage.dart';
import '../../../core/services/user_service.dart';
import '../../territories/presentation/my_territories_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserService _userService = UserService();
  
  // User data
  String userName = 'Loading...';
  String userEmail = '';
  int age = 0;
  double height = 0;
  double weight = 0;
  String gender = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    
    try {
      final profile = await _userService.getProfile();
      
      if (profile != null && mounted) {
        final birthDate = profile['birthDate'] != null 
            ? DateTime.parse(profile['birthDate']) 
            : null;
        final calculatedAge = birthDate != null 
            ? DateTime.now().year - birthDate.year 
            : 0;

        setState(() {
          userName = '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}'.trim();
          userEmail = profile['email'] ?? 'admin@pulsetrack.com';
          age = calculatedAge;
          height = (profile['heightCm'] ?? 175).toDouble();
          weight = (profile['weightKg'] ?? 70).toDouble();
          gender = profile['gender'] ?? 'Erkak';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading profile: $e');
      if (mounted) {
        setState(() {
          userName = 'User';
          userEmail = '';
          age = 0;
          height = 0;
          weight = 0;
          gender = '';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Profile'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showSettings(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF00E0FF).withOpacity(0.5), width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: const Color(0xFF1A1F2A),
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w300,
                          color: Colors.white,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    userEmail,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => _editProfile(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF00E0FF)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text('Profilni tahrirlash'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Body Stats
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TANA KO\'RSATKICHLARI',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.2,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          icon: Icons.calendar_today,
                          label: 'Yosh',
                          value: '$age yosh',
                        ),
                      ),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.straighten,
                          label: 'Bo\'y',
                          value: '${height.toInt()} sm',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          icon: Icons.monitor_weight,
                          label: 'Vazn',
                          value: '${weight.toInt()} kg',
                        ),
                      ),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.person,
                          label: 'Jins',
                          value: gender,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Menu Items
            Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.watch,
                    title: 'Qurilmalar',
                    subtitle: 'Ulangan: PulseTrack Band',
                    onTap: () => _showDevices(context),
                  ),
                  _MenuDivider(),
                  _MenuTile(
                    icon: Icons.notifications,
                    title: 'Bildirishnomalar',
                    subtitle: 'Push, email sozlamalari',
                    onTap: () => _showNotificationSettings(context),
                  ),
                  _MenuDivider(),
                  _MenuTile(
                    icon: Icons.bar_chart,
                    title: 'Statistika',
                    subtitle: 'Haftalik/Oylik ko\'rsatkichlar',
                    onTap: () => _showStatistics(context),
                  ),
                  _MenuDivider(),
                  _MenuTile(
                    icon: Icons.map,
                    title: 'Mening Territoriyalarim',
                    subtitle: 'Egallangan hududlar va statistika',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const MyTerritoriesScreen(),
                        ),
                      );
                    },
                  ),
                  _MenuDivider(),
                  _MenuTile(
                    icon: Icons.flag,
                    title: 'Maqsadlar',
                    subtitle: 'Kunlik, haftalik maqsadlar',
                    onTap: () => _showGoals(context),
                  ),
                  _MenuDivider(),
                  _MenuTile(
                    icon: Icons.download,
                    title: 'Ma\'lumotlarni eksport',
                    subtitle: 'CSV, PDF formatida yuklab olish',
                    onTap: () => _exportData(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Support & Info
            Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.help_outline,
                    title: 'Yordam',
                    subtitle: 'FAQ, qo\'llanma',
                    onTap: () => _showHelp(context),
                  ),
                  _MenuDivider(),
                  _MenuTile(
                    icon: Icons.info_outline,
                    title: 'Ilova haqida',
                    subtitle: 'Versiya 1.0.0',
                    onTap: () => _showAbout(context),
                  ),
                  _MenuDivider(),
                  _MenuTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Maxfiylik siyosati',
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Logout
            Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: _MenuTile(
                icon: Icons.logout,
                title: 'Chiqish',
                titleColor: const Color(0xFFEF4444),
                onTap: () => _logout(context),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  void _editProfile(BuildContext context) {
    final nameController = TextEditingController(text: userName);
    final heightController = TextEditingController(text: height.toString());
    final weightController = TextEditingController(text: weight.toString());
    final ageController = TextEditingController(text: age.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF10141A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Profilni tahrirlash',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Ism',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Yosh',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: heightController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Bo\'y (sm)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: weightController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Vazn (kg)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    userName = nameController.text;
                    age = int.tryParse(ageController.text) ?? age;
                    height = double.tryParse(heightController.text) ?? height;
                    weight = double.tryParse(weightController.text) ?? weight;
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profil yangilandi!')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E0FF),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Saqlash'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sozlamalar',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.language),
              title: const Text('Til'),
              subtitle: const Text('O\'zbek'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                _showLanguageSelector(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.palette),
              title: const Text('Mavzu'),
              subtitle: const Text('Qorong\'u'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {},
            ),
            ListTile(
              leading: const Icon(Icons.straighten),
              title: const Text('O\'lchov birliklari'),
              subtitle: const Text('Metrik (kg, sm)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSelector(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF10141A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Tilni tanlang'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('O\'zbek'),
              leading: const Icon(Icons.check, color: Color(0xFF00E0FF)),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              title: const Text('Русский'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              title: const Text('English'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showDevices(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Qurilmalar',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF000000),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00E0FF).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.watch, color: Color(0xFF00E0FF)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PulseTrack Band',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF00D47E),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'Ulangan',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF00D47E),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    '85%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00E0FF),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.battery_std, size: 16, color: Color(0xFF00E0FF)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.add),
                label: const Text('Yangi qurilma qo\'shish'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotificationSettings(BuildContext context) {
    bool pushEnabled = true;
    bool emailEnabled = false;
    bool sleepReminder = true;
    bool recoveryAlert = true;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bildirishnomalar',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              SwitchListTile(
                title: const Text('Push bildirishnomalar'),
                value: pushEnabled,
                activeColor: const Color(0xFF00E0FF),
                onChanged: (v) => setModalState(() => pushEnabled = v),
              ),
              SwitchListTile(
                title: const Text('Email bildirishnomalar'),
                value: emailEnabled,
                activeColor: const Color(0xFF00E0FF),
                onChanged: (v) => setModalState(() => emailEnabled = v),
              ),
              const Divider(),
              SwitchListTile(
                title: const Text('Uyqu eslatmasi'),
                subtitle: const Text('Yotish vaqti yaqinlashganda'),
                value: sleepReminder,
                activeColor: const Color(0xFF00E0FF),
                onChanged: (v) => setModalState(() => sleepReminder = v),
              ),
              SwitchListTile(
                title: const Text('Recovery ogohlantirish'),
                subtitle: const Text('Recovery past bo\'lganda'),
                value: recoveryAlert,
                activeColor: const Color(0xFF00E0FF),
                onChanged: (v) => setModalState(() => recoveryAlert = v),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStatistics(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Statistika sahifasi tez orada!')),
    );
  }

  void _showGoals(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Maqsadlar',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            _GoalTile(
              icon: Icons.bolt,
              title: 'Kunlik Strain',
              current: 12.5,
              target: 14.0,
              unit: '',
            ),
            const SizedBox(height: 12),
            _GoalTile(
              icon: Icons.bedtime,
              title: 'Uyqu davomiyligi',
              current: 7.5,
              target: 8.0,
              unit: 'soat',
            ),
            const SizedBox(height: 12),
            _GoalTile(
              icon: Icons.local_fire_department,
              title: 'Kunlik kaloriya',
              current: 2100,
              target: 2500,
              unit: 'kcal',
            ),
          ],
        ),
      ),
    );
  }

  void _exportData(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF10141A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Ma\'lumotlarni eksport'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.table_chart, color: Color(0xFF10B981)),
              title: const Text('CSV format'),
              subtitle: const Text('Excel uchun'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('CSV yuklab olinmoqda...')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Color(0xFFEF4444)),
              title: const Text('PDF format'),
              subtitle: const Text('Hisobot ko\'rinishida'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PDF yuklab olinmoqda...')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showHelp(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Yordam sahifasi tez orada!')),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'PulseTrack',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(
        Icons.favorite,
        color: Color(0xFF00E0FF),
        size: 48,
      ),
      children: [
        const Text(
          'PulseTrack - sog\'liqingizni kuzatuvchi ilova. '
          'Uyqu, tiklanish, yuklama va boshqa ko\'rsatkichlarni real vaqtda kuzating.',
        ),
      ],
    );
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF10141A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Chiqish'),
        content: const Text('Haqiqatan ham chiqmoqchimisiz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor'),
          ),
          ElevatedButton(
            onPressed: () async {
              await AuthTokenStorage.instance.deleteToken();
              if (context.mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
                // Restart app or navigate to login
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            child: const Text('Chiqish'),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0E14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1A1F2A), width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF00E0FF).withOpacity(0.12),
            ),
            child: Icon(icon, color: const Color(0xFF00E0FF), size: 18),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.grey,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.titleColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconClr = titleColor ?? const Color(0xFF00E0FF);
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: iconClr.withOpacity(0.12),
        ),
        child: Icon(icon, color: iconClr, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: titleColor,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            )
          : null,
      trailing: Icon(Icons.chevron_right, color: Colors.grey.shade700, size: 20),
      onTap: onTap,
    );
  }
}

class _MenuDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      indent: 56,
      endIndent: 16,
      color: Color(0xFF1A1F2E),
    );
  }
}

class _GoalTile extends StatelessWidget {
  const _GoalTile({
    required this.icon,
    required this.title,
    required this.current,
    required this.target,
    required this.unit,
  });

  final IconData icon;
  final String title;
  final double current;
  final double target;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final progress = (current / target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0E14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1A1F2A), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF00E0FF).withOpacity(0.12),
                ),
                child: Icon(icon, color: const Color(0xFF00E0FF), size: 16),
              ),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 13)),
              const Spacer(),
              Text(
                '${current.toStringAsFixed(1)} / ${target.toStringAsFixed(1)} $unit',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey.shade800,
              valueColor: AlwaysStoppedAnimation<Color>(
                progress >= 1.0 ? const Color(0xFF00D47E) : const Color(0xFF00E0FF),
              ),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}
