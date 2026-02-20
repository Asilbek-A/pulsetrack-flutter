import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/api_client.dart';

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  String _feedFilter = 'all'; // 'all', 'friends', 'mine'
  final ApiClient _apiClient = ApiClient.instance;
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() => _isLoading = true);
    
    try {
      final response = await _apiClient.dio.get(
        '/posts',
        queryParameters: {'privacy': _feedFilter == 'mine' ? 'mine' : 'public'},
      );
      
      if (mounted) {
        final posts = (response.data as List).map((post) {
          return {
            'id': post['id'],
            'userName': '${post['user']?['firstName'] ?? 'User'} ${post['user']?['lastName'] ?? ''}',
            'userAvatar': '👤',
            'timestamp': DateTime.parse(post['createdAt']),
            'workoutType': post['workoutType'] ?? 'Exercise',
            'distance': (post['distance'] ?? 0).toDouble(),
            'durationSeconds': post['durationSeconds'] ?? 0,
            'avgSpeed': (post['avgSpeed'] ?? 0).toDouble(),
            'avgHR': post['avgHeartRate'] ?? 0,
            'calories': (post['calories'] ?? 0).toDouble(),
            'strain': (post['strain'] ?? 0).toDouble(),
            'likes': post['likesCount'] ?? 0,
            'comments': post['commentsCount'] ?? 0,
            'hasLiked': false,
          };
        }).toList();
        
        setState(() {
          _posts = posts;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading posts: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _posts = []; // Empty list on error, no mock data
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filter row with icon on the right
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        label: 'Barchasi',
                        isSelected: _feedFilter == 'all',
                        onTap: () {
                          setState(() => _feedFilter = 'all');
                          _loadPosts();
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'Do\'stlar',
                        isSelected: _feedFilter == 'friends',
                        onTap: () {
                          setState(() => _feedFilter = 'friends');
                          _loadPosts();
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'Mening postlarim',
                        isSelected: _feedFilter == 'mine',
                        onTap: () {
                          setState(() => _feedFilter = 'mine');
                          _loadPosts();
                        },
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: () => _showFilterOptions(),
              ),
            ],
          ),
        ),
        
        // Posts Feed
        Expanded(
          child: _buildFeed(),
        ),
      ],
    );
  }

  Widget _buildFeed() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    
    if (_posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.fitness_center, size: 80, color: Colors.grey.shade700),
            const SizedBox(height: 16),
            Text(
              'Hali post yo\'q',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Birinchi mashqingizni yakunlang va natijani bo\'lishing!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPosts,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: _posts.length,
        itemBuilder: (context, index) {
          final post = _posts[index];
          return _PostCard(
            post: post,
            onLike: () => _toggleLike(post),
            onComment: () => _openComments(post),
          );
        },
      ),
    );
  }

  Future<void> _toggleLike(Map<String, dynamic> post) async {
    final postId = post['id'];
    final wasLiked = post['hasLiked'] as bool;
    
    // Optimistic update
    setState(() {
      post['hasLiked'] = !wasLiked;
      post['likes'] = (post['likes'] as int) + (wasLiked ? -1 : 1);
    });
    
    try {
      if (wasLiked) {
        // Unlike
        await _apiClient.dio.delete('/posts/$postId/like');
      } else {
        // Like
        await _apiClient.dio.post('/posts/$postId/like');
      }
    } catch (e) {
      print('Error toggling like: $e');
      // Revert on error
      if (mounted) {
        setState(() {
          post['hasLiked'] = wasLiked;
          post['likes'] = (post['likes'] as int) + (wasLiked ? 1 : -1);
        });
      }
    }
  }

  void _openComments(Map<String, dynamic> post) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scroll) => _CommentsSheet(
          post: post,
          scrollController: scroll,
        ),
      ),
    );
  }

  void _showFilterOptions() {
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
              'Feed sozlamalari',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              title: const Text('Do\'stlarning postlari'),
              value: _feedFilter != 'mine',
              onChanged: (val) {
                setState(() => _feedFilter = val ? 'friends' : 'mine');
                Navigator.pop(context);
              },
            ),
            SwitchListTile(
              title: const Text('Global postlar (barcha)'),
              value: _feedFilter == 'all',
              onChanged: (val) {
                setState(() => _feedFilter = val ? 'all' : 'friends');
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected 
              ? const Color(0xFF00E0FF).withOpacity(0.2)
              : const Color(0xFF10141A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF00E0FF) : const Color(0xFF1A1A1A),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? const Color(0xFF00E0FF) : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final VoidCallback onLike;
  final VoidCallback onComment;

  const _PostCard({
    required this.post,
    required this.onLike,
    required this.onComment,
  });

  @override
  Widget build(BuildContext context) {
    final route = (post['route'] as List?) ?? const [];
    final hasRoute = route.isNotEmpty;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10141A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey.shade800,
                ),
                child: Center(
                  child: Text(
                    post['userAvatar'],
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post['userName'],
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      timeago.format(post['timestamp'], locale: 'en_short'),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => _showPostMenu(context, post),
                child: const Padding(
                  padding: EdgeInsets.all(4.0),
                  child: Icon(
                    Icons.more_vert,
                    color: Colors.grey,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Workout Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF00E0FF).withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.directions_run, size: 14, color: Color(0xFF00E0FF)),
                const SizedBox(width: 6),
                Text(
                  post['workoutType'].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00E0FF),
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Caption / Stats
          Text(
            (post['content'] as String?)?.isNotEmpty == true
                ? post['content'] as String
                : '${_formatDistance((post['distance'] ?? 0).toDouble())} yugurdim! 🔥',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Map preview
          SizedBox(
            height: 180,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: hasRoute
                  ? FlutterMap(
                      options: MapOptions(
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.none,
                        ),
                        initialCenter: _getRouteCenter(route),
                        initialZoom: 16,
                        minZoom: 10,
                        maxZoom: 18,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.pulsetrack.app',
                          maxZoom: 19,
                        ),
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: route
                                  .map((p) => LatLng(
                                      (p['lat'] as num).toDouble(),
                                      (p['lng'] as num).toDouble()))
                                  .toList(),
                              strokeWidth: 4,
                              color: const Color(0xFF00E0FF),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Container(
                      color: Colors.grey.shade900,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.map,
                                size: 48, color: Colors.grey.shade700),
                            const SizedBox(height: 8),
                            Text(
                              'Xarita ko\'rinishi',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Metrics Row
          Row(
            children: [
              _MetricBadge(
                icon: Icons.timer,
                value: _formatDuration(post['durationSeconds'] as int? ?? 0),
              ),
              const SizedBox(width: 12),
              _MetricBadge(
                icon: Icons.favorite,
                value: '${post['avgHR'] ?? 0} bpm',
              ),
              const SizedBox(width: 12),
              _MetricBadge(
                icon: Icons.local_fire_department,
                value: '${(post['calories'] ?? 0).round()} kcal',
              ),
            ],
          ),
          
          if ((post['strain'] ?? 0) > 0) ...[
            const SizedBox(height: 8),
            _MetricBadge(
              icon: Icons.flash_on,
              value: 'Strain: ${(post['strain'] ?? 0).toStringAsFixed(1)}',
            ),
          ],
          
          const Divider(height: 32, color: Color(0xFF1A1A1A)),
          
          // Actions
          Row(
            children: [
              InkWell(
                onTap: onLike,
                child: Row(
                  children: [
                    Icon(
                      post['hasLiked'] ? Icons.favorite : Icons.favorite_border,
                      color: post['hasLiked'] ? Colors.red : Colors.grey,
                      size: 22,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${post['likes']}',
                      style: TextStyle(
                        fontSize: 14,
                        color: post['hasLiked'] ? Colors.red : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              InkWell(
                onTap: onComment,
                child: Row(
                  children: [
                    Icon(Icons.comment_outlined, color: Colors.grey.shade600, size: 22),
                    const SizedBox(width: 6),
                    Text(
                      '${post['comments']}',
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              InkWell(
                onTap: () {},
                child: Icon(Icons.share_outlined, color: Colors.grey.shade600, size: 22),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDistance(double meters) {
    if (meters < 1000) return '${meters.toStringAsFixed(0)} m';
    return '${(meters / 1000).toStringAsFixed(2)} km';
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;
    
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  LatLng _getRouteCenter(List<dynamic> route) {
    double sumLat = 0;
    double sumLng = 0;
    for (final p in route) {
      sumLat += (p['lat'] as num).toDouble();
      sumLng += (p['lng'] as num).toDouble();
    }
    return LatLng(sumLat / route.length, sumLng / route.length);
  }

  void _showPostMenu(BuildContext context, Map<String, dynamic> post) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF10141A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 8, bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade700,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.white),
                title: const Text('Post matnini o\'zgartirish'),
                onTap: () {
                  Navigator.pop(context);
                  // Hozircha faqat Placeholder Snackbar
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Edit post funksiyasi tez orada qo\'shiladi'),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text(
                  'Postni o\'chirish',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Delete post funksiyasi tez orada qo\'shiladi'),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _MetricBadge extends StatelessWidget {
  final IconData icon;
  final String value;

  const _MetricBadge({
    required this.icon,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade400),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CommentsSheet extends StatefulWidget {
  final Map<String, dynamic> post;
  final ScrollController scrollController;

  const _CommentsSheet({
    required this.post,
    required this.scrollController,
  });

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _commentController = TextEditingController();
  final ApiClient _apiClient = ApiClient.instance;
  List<Map<String, dynamic>> _comments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  Future<void> _loadComments() async {
    setState(() => _isLoading = true);
    
    try {
      final postId = widget.post['id'];
      final response = await _apiClient.dio.get('/posts/$postId/comments');
      
      if (mounted) {
        final comments = (response.data as List).map((comment) {
          return {
            'id': comment['id'],
            'userName': '${comment['user']?['firstName'] ?? 'User'} ${comment['user']?['lastName'] ?? ''}',
            'userAvatar': '👤',
            'content': comment['content'] ?? '',
            'timestamp': DateTime.parse(comment['createdAt']),
          };
        }).toList();
        
        setState(() {
          _comments = comments;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading comments: $e');
      if (mounted) {
        setState(() {
          _comments = [];
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;
    
    try {
      final postId = widget.post['id'];
      await _apiClient.dio.post(
        '/posts/$postId/comments',
        data: {'content': _commentController.text.trim()},
      );
      
      _commentController.clear();
      await _loadComments();
      
      // Update post comment count
      if (mounted) {
        widget.post['comments'] = (widget.post['comments'] as int) + 1;
      }
    } catch (e) {
      print('Error adding comment: $e');
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Handle
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade700,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        
        const SizedBox(height: 20),
        
        // Title
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Kommentariyalar (${widget.post['comments']})',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Comments List
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _comments.isEmpty
                  ? Center(
                      child: Text(
                        'Hali izoh yo\'q\nBirinchi bo\'lib izoh qoldiring!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    )
                  : ListView.builder(
                      controller: widget.scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _comments.length,
                      itemBuilder: (context, index) {
                        final comment = _comments[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey.shade800,
                      ),
                      child: Center(
                        child: Text(
                          comment['userAvatar'],
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                comment['userName'],
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                timeago.format(comment['timestamp'], locale: 'en_short'),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            comment['content'],
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        
        // Comment Input
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF000000),
            border: Border(
              top: BorderSide(color: Colors.grey.shade800, width: 1),
            ),
          ),
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: 'Kommentariya qo\'shing...',
                      hintStyle: TextStyle(color: Colors.grey.shade600),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide(color: Colors.grey.shade800),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: _addComment,
                  icon: const Icon(Icons.send, color: Color(0xFF00E0FF)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

