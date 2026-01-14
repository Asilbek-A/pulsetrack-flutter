import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ColorSelectionScreen extends StatefulWidget {
  const ColorSelectionScreen({super.key});

  @override
  State<ColorSelectionScreen> createState() => _ColorSelectionScreenState();
}

class _ColorSelectionScreenState extends State<ColorSelectionScreen> {
  int? _selectedColorIndex;
  
  final List<Map<String, dynamic>> _colors = [
    {
      'name': 'Binafsha',
      'color': const Color(0xFF9C27B0),
      'gradient': const LinearGradient(
        colors: [Color(0xFF9C27B0), Color(0xFF7B1FA2)],
      ),
    },
    {
      'name': 'Ko\'k',
      'color': const Color(0xFF2196F3),
      'gradient': const LinearGradient(
        colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
      ),
    },
    {
      'name': 'Yashil',
      'color': const Color(0xFF4CAF50),
      'gradient': const LinearGradient(
        colors: [Color(0xFF4CAF50), Color(0xFF388E3C)],
      ),
    },
    {
      'name': 'Pushti',
      'color': const Color(0xFFE91E63),
      'gradient': const LinearGradient(
        colors: [Color(0xFFE91E63), Color(0xFFC2185B)],
      ),
    },
    {
      'name': 'Qizil',
      'color': const Color(0xFFF44336),
      'gradient': const LinearGradient(
        colors: [Color(0xFFF44336), Color(0xFFD32F2F)],
      ),
    },
    {
      'name': 'To\'q ko\'k',
      'color': const Color(0xFF00BCD4),
      'gradient': const LinearGradient(
        colors: [Color(0xFF00BCD4), Color(0xFF0097A7)],
      ),
    },
    {
      'name': 'Sariq',
      'color': const Color(0xFFFFC107),
      'gradient': const LinearGradient(
        colors: [Color(0xFFFFC107), Color(0xFFFFA000)],
      ),
    },
    {
      'name': 'Portokol',
      'color': const Color(0xFFFF5722),
      'gradient': const LinearGradient(
        colors: [Color(0xFFFF5722), Color(0xFFE64A19)],
      ),
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050813),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              
              // Title
              const Text(
                'SIZNING RANGINGIZ',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 16),
              
              const Text(
                'Territoriya rangini tanlang',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 16),
              
              Text(
                'Yugurgan hududlaringiz xaritada shu rangda ko\'rinadi va sizga tegishli bo\'ladi',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade400,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 48),
              
              // Color Grid
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: _colors.length,
                  itemBuilder: (context, index) {
                    final colorData = _colors[index];
                    final isSelected = _selectedColorIndex == index;
                    
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedColorIndex = index);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          gradient: colorData['gradient'] as LinearGradient,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? Colors.white : Colors.transparent,
                            width: 3,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: (colorData['color'] as Color).withOpacity(0.5),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : [],
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle,
                                      color: Colors.white,
                                      size: 40,
                                    ),
                                  const SizedBox(height: 8),
                                  Text(
                                    colorData['name'],
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.check,
                                    color: colorData['color'] as Color,
                                    size: 16,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Preview & Continue Button
              if (_selectedColorIndex != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1020),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: _colors[_selectedColorIndex!]['gradient'] as LinearGradient,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tanlangan rang',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _colors[_selectedColorIndex!]['name'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 16),
              ],
              
              // Continue Button
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _selectedColorIndex != null ? _saveAndContinue : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedColorIndex != null
                        ? const Color(0xFF00E0FF)
                        : Colors.grey.shade800,
                    disabledBackgroundColor: Colors.grey.shade800,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'DAVOM ETISH',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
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

  Future<void> _saveAndContinue() async {
    if (_selectedColorIndex == null) return;
    
    final prefs = await SharedPreferences.getInstance();
    
    // Save color data
    await prefs.setInt('territoryColorIndex', _selectedColorIndex!);
    await prefs.setString(
      'territoryColorName',
      _colors[_selectedColorIndex!]['name'],
    );
    await prefs.setInt(
      'territoryColorValue',
      (_colors[_selectedColorIndex!]['color'] as Color).value,
    );
    await prefs.setBool('hasSelectedTerritoryColor', true);
    
    if (!mounted) return;
    
    // Go back to Activity screen
    Navigator.of(context).pop(true);
  }
}

