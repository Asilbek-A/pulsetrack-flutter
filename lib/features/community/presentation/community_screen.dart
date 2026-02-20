import 'package:flutter/material.dart';
import 'community_feed_screen.dart';
import '../../territories/presentation/territory_leaderboard_screen.dart';
import '../../territories/presentation/my_territories_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Empty data - will be loaded from API
  final List<Map<String, dynamic>> _teams = [];
  final List<Map<String, dynamic>> _leaderboard = [];
  final List<Map<String, dynamic>> _challenges = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        elevation: 0,
        title: const Text('Community'),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF10141A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF151A26)),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                indicator: BoxDecoration(
                  color: const Color(0xFF00E0FF).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                labelColor: const Color(0xFF00E0FF),
                unselectedLabelColor: Colors.grey,
                labelPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                tabs: const [
                  Tab(text: 'Feed'),
                  Tab(text: 'Territory'),
                  Tab(text: 'Teams'),
                  Tab(text: 'Leaderboard'),
                  Tab(text: 'Challenges'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          const CommunityFeedScreen(),
          _TerritoryTab(),
          _TeamsTab(teams: _teams, onCreateTeam: _createTeam, onJoinTeam: _joinTeam),
          _LeaderboardTab(leaderboard: _leaderboard),
          _ChallengesTab(challenges: _challenges),
        ],
      ),
    );
  }

  void _createTeam() {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF10141A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Yangi team yaratish'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Team nomi',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                setState(() {
                  _teams.add({
                    'name': nameController.text,
                    'members': 1,
                    'avgRecovery': 0,
                    'rank': _teams.length + 1,
                  });
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${nameController.text} team yaratildi!')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E0FF),
            ),
            child: const Text('Yaratish'),
          ),
        ],
      ),
    );
  }

  void _joinTeam() {
    final codeController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF10141A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Teamga qo\'shilish'),
        content: TextField(
          controller: codeController,
          decoration: const InputDecoration(
            labelText: 'Invite code',
            border: OutlineInputBorder(),
            hintText: 'ABC123',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Teamga qo\'shilish so\'rovi yuborildi!')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E0FF),
            ),
            child: const Text('Qo\'shilish'),
          ),
        ],
      ),
    );
  }
}

class _TeamsTab extends StatelessWidget {
  const _TeamsTab({
    required this.teams,
    required this.onCreateTeam,
    required this.onJoinTeam,
  });

  final List<Map<String, dynamic>> teams;
  final VoidCallback onCreateTeam;
  final VoidCallback onJoinTeam;

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Action buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onCreateTeam,
                  icon: const Icon(Icons.add),
                  label: const Text('Team yaratish'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E0FF),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onJoinTeam,
                  icon: const Icon(Icons.group_add),
                  label: const Text('Qo\'shilish'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          const Text(
            'SIZNING TEAMLARINGIZ',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),

          if (teams.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: const [
                  Icon(Icons.groups, size: 48, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Hali teamingiz yo\'q',
                    style: TextStyle(color: Colors.grey),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Yangi team yarating yoki mavjudiga qo\'shiling',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...teams.map((team) => _TeamCard(team: team)),
        ],
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.team});

  final Map<String, dynamic> team;

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: const Color(0xFF00E0FF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '#${team['rank']}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00E0FF),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team['name'],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${team['members']} a\'zo • O\'rtacha Recovery: ${team['avgRecovery']}%',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }
}

class _LeaderboardTab extends StatelessWidget {
  const _LeaderboardTab({required this.leaderboard});

  final List<Map<String, dynamic>> leaderboard;

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top 3
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (leaderboard.length > 1)
                  _TopUser(
                    user: leaderboard[1],
                    rank: 2,
                    size: 60,
                  ),
                if (leaderboard.isNotEmpty)
                  _TopUser(
                    user: leaderboard[0],
                    rank: 1,
                    size: 80,
                    isFirst: true,
                  ),
                if (leaderboard.length > 2)
                  _TopUser(
                    user: leaderboard[2],
                    rank: 3,
                    size: 60,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'FULL LEADERBOARD',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),

          ...leaderboard.asMap().entries.map((entry) {
            final index = entry.key;
            final user = entry.value;
            return _LeaderboardItem(
              rank: index + 1,
              user: user,
            );
          }),
        ],
      ),
    );
  }
}

class _TopUser extends StatelessWidget {
  const _TopUser({
    required this.user,
    required this.rank,
    required this.size,
    this.isFirst = false,
  });

  final Map<String, dynamic> user;
  final int rank;
  final double size;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (isFirst)
          const Icon(Icons.emoji_events, color: Color(0xFFFFD700), size: 24),
        const SizedBox(height: 4),
        CircleAvatar(
          radius: size / 2,
          backgroundColor: isFirst
              ? const Color(0xFFFFD700)
              : (rank == 2 ? const Color(0xFFC0C0C0) : const Color(0xFFCD7F32)),
          child: Text(
            user['avatar'],
            style: TextStyle(
              fontSize: size / 2.5,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          user['name'],
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        Text(
          '${user['recovery']}%',
          style: TextStyle(
            fontSize: 12,
            color: _getRecoveryColor(user['recovery']),
          ),
        ),
      ],
    );
  }

  Color _getRecoveryColor(int score) {
    if (score >= 70) return const Color(0xFF00D47E);
    if (score >= 40) return const Color(0xFFFFC857);
    return const Color(0xFFFF4B5C);
  }
}

class _LeaderboardItem extends StatelessWidget {
  const _LeaderboardItem({
    required this.rank,
    required this.user,
  });

  final int rank;
  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '#$rank',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: rank <= 3 ? const Color(0xFF00E0FF) : Colors.grey,
              ),
            ),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFF00E0FF).withOpacity(0.2),
            child: Text(
              user['avatar'],
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF00E0FF),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              user['name'],
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${user['recovery']}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _getRecoveryColor(user['recovery']),
                ),
              ),
              Text(
                'Strain: ${user['strain']}',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getRecoveryColor(int score) {
    if (score >= 70) return const Color(0xFF00D47E);
    if (score >= 40) return const Color(0xFFFFC857);
    return const Color(0xFFFF4B5C);
  }
}

class _TerritoryTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF00E0FF).withOpacity(0.2),
                  const Color(0xFF9C27B0).withOpacity(0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF00E0FF), width: 2),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.map,
                  size: 60,
                  color: Color(0xFF00E0FF),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TERRITORY WARS',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Yuguring, hudud egallang, eng kuchli bo\'ling!',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade400,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // My Territories Button
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const MyTerritoriesScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E0FF),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.map),
            label: const Text(
              'MENING TERRITORIYALARIM',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Leaderboard Button
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const TerritoryLeaderboardScreen(),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF00E0FF)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.emoji_events, color: Color(0xFF00E0FF)),
            label: const Text(
              'TERRITORY LEADERBOARD',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: Color(0xFF00E0FF),
              ),
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Info Section
          const Text(
            'QANDAY ISHLAYDI?',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.2,
              color: Colors.grey,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 16),
          
          _InfoCard(
            icon: Icons.directions_run,
            title: '1. Yuguring',
            description: 'Tashqarida yuguring va GPS tracking yoqing',
            color: const Color(0xFF00E0FF),
          ),
          
          const SizedBox(height: 12),
          
          _InfoCard(
            icon: Icons.map,
            title: '2. Hudud Egallang',
            description: 'Yugurilgan hududlar sizning rangingizda belgilanadi',
            color: Colors.green,
          ),
          
          const SizedBox(height: 12),
          
          _InfoCard(
            icon: Icons.military_tech,
            title: '3. Mudofaa Qiling',
            description: 'Boshqa foydalanuvchilar sizning hududingizdan o\'tsa, uni olishlari mumkin!',
            color: Colors.orange,
          ),
          
          const SizedBox(height: 12),
          
          _InfoCard(
            icon: Icons.emoji_events,
            title: '4. Lider Bo\'ling',
            description: 'Eng ko\'p territoriyaga ega bo\'lib, leaderboard\'da birinchi o\'rinni egallang',
            color: const Color(0xFFFFD700),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengesTab extends StatelessWidget {
  const _ChallengesTab({required this.challenges});

  final List<Map<String, dynamic>> challenges;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'FAOL CHALLENGELAR',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.2,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
          ...challenges.map((challenge) => _ChallengeCard(challenge: challenge)),
        ],
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.challenge});

  final Map<String, dynamic> challenge;

  @override
  Widget build(BuildContext context) {
    final cardColor = Theme.of(context).cardColor;
    final progress = challenge['progress'] as double;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E0FF).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.emoji_events,
                  color: Color(0xFF00E0FF),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge['title'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${challenge['daysLeft']} days remaining • ${challenge['participants']} ishtirokchi',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            challenge['description'],
            style: const TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey.shade800,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress >= 1.0
                          ? const Color(0xFF00D47E)
                          : const Color(0xFF00E0FF),
                    ),
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${(progress * 100).toInt()}%',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

