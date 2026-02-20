import 'package:flutter/material.dart';
import '../../../core/services/territory_service.dart';

class TerritoryLeaderboardScreen extends StatefulWidget {
  const TerritoryLeaderboardScreen({super.key});

  @override
  State<TerritoryLeaderboardScreen> createState() => _TerritoryLeaderboardScreenState();
}

class _TerritoryLeaderboardScreenState extends State<TerritoryLeaderboardScreen> {
  final TerritoryService _territoryService = TerritoryService();
  List<dynamic> _leaderboard = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    setState(() => _isLoading = true);
    
    try {
      final leaderboard = await _territoryService.getLeaderboard();
      
      if (mounted) {
        setState(() {
          _leaderboard = leaderboard;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading leaderboard: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            backgroundColor: const Color(0xFF10141A),
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'TERRITORY KINGS',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF00E0FF).withOpacity(0.3),
                      const Color(0xFF9C27B0).withOpacity(0.3),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 80,
                      left: 20,
                      child: Icon(
                        Icons.emoji_events,
                        size: 100,
                        color: Colors.white.withOpacity(0.1),
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      right: 20,
                      child: Icon(
                        Icons.map,
                        size: 80,
                        color: Colors.white.withOpacity(0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Content
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else if (_leaderboard.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.map_outlined, size: 80, color: Colors.grey.shade700),
                    const SizedBox(height: 16),
                    Text(
                      'Hali territoriya yo\'q',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Birinchi bo\'lib territoriya egalla!',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index == 0 && _leaderboard.length >= 3) {
                      // Top 3 podium
                      return _buildPodium();
                    }
                    
                    final leaderIndex = index == 0 ? 0 : index + 2;
                    if (leaderIndex >= _leaderboard.length) return const SizedBox.shrink();
                    
                    final user = _leaderboard[leaderIndex];
                    return _buildLeaderboardItem(user, leaderIndex + 1);
                  },
                  childCount: _leaderboard.length >= 3 
                      ? _leaderboard.length - 2 
                      : _leaderboard.length + 1,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPodium() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF10141A),
            const Color(0xFF1A1A1A),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF00E0FF), width: 2),
      ),
      child: Column(
        children: [
          const Text(
            '🏆 TOP 3 TERRITORY KINGS 🏆',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: Color(0xFF00E0FF),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 2nd place
              if (_leaderboard.length > 1)
                _buildPodiumPlace(_leaderboard[1], 2, 80, Colors.grey),
              
              // 1st place
              if (_leaderboard.isNotEmpty)
                _buildPodiumPlace(_leaderboard[0], 1, 100, const Color(0xFFFFD700)),
              
              // 3rd place
              if (_leaderboard.length > 2)
                _buildPodiumPlace(_leaderboard[2], 3, 70, const Color(0xFFCD7F32)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumPlace(dynamic user, int rank, double height, Color color) {
    final territoryCount = (user['territoryCount'] as num).toInt();
    final colorName = user['colorName'] ?? 'Unknown';
    final firstName = user['firstName'] ?? 'User';
    
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Center(
            child: Text(
              '#$rank',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          firstName,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          colorName,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 80,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color,
                color.withOpacity(0.6),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.map, color: Colors.white, size: 24),
              const SizedBox(height: 4),
              Text(
                territoryCount.toString(),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                'cells',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLeaderboardItem(dynamic user, int rank) {
    final territoryCount = (user['territoryCount'] as num).toInt();
    final totalDistance = ((user['totalDistance'] as num?)?.toDouble() ?? 0) / 1000;
    final colorName = user['colorName'] ?? 'Unknown';
    final firstName = user['firstName'] ?? 'User';
    final lastName = user['lastName'] ?? '';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: rank <= 10 
              ? const Color(0xFF00E0FF).withOpacity(0.3)
              : const Color(0xFF1A1A1A),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Rank
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: rank <= 10 
                  ? const Color(0xFF00E0FF).withOpacity(0.2)
                  : Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                '#$rank',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: rank <= 10 ? const Color(0xFF00E0FF) : Colors.grey,
                ),
              ),
            ),
          ),
          
          const SizedBox(width: 16),
          
          // User info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$firstName $lastName',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: Color(0xFF9C27B0), // Default color
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      colorName,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.map, size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '$territoryCount cells',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Stats
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${totalDistance.toStringAsFixed(1)} km',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00E0FF),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Total distance',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

