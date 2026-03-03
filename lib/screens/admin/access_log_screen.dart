import 'package:flutter/material.dart';
import 'package:ntry_mobile/theme/app_colors.dart';

class AccessLogEntry {
  final String id;
  final String name;
  final String type;
  final DateTime timestamp;
  final bool isActive;

  AccessLogEntry({
    required this.id,
    required this.name,
    required this.type,
    required this.timestamp,
    required this.isActive,
  });
}

class AccessLogScreen extends StatefulWidget {
  const AccessLogScreen({super.key});

  @override
  State<AccessLogScreen> createState() => _AccessLogScreenState();
}

class _AccessLogScreenState extends State<AccessLogScreen> {
  String _selectedFilter = 'All';
  RangeValues _dateRange = const RangeValues(0, 24);

  final List<AccessLogEntry> _allEntries = [
    AccessLogEntry(
      id: '1',
      name: 'Eli Manning',
      type: 'bluetooth',
      timestamp: DateTime(2026, 3, 2, 20, 14),
      isActive: true,
    ),
    AccessLogEntry(
      id: '2',
      name: 'Guest - Sarah',
      type: 'qr',
      timestamp: DateTime(2026, 3, 2, 18, 44),
      isActive: true,
    ),
    AccessLogEntry(
      id: '3',
      name: 'Eli Manning',
      type: 'bluetooth',
      timestamp: DateTime(2026, 3, 2, 16, 44),
      isActive: true,
    ),
    AccessLogEntry(
      id: '4',
      name: 'Unknown Device',
      type: 'bluetooth',
      timestamp: DateTime(2026, 3, 2, 15, 44),
      isActive: false,
    ),
    AccessLogEntry(
      id: '5',
      name: 'John Resident',
      type: 'manual',
      timestamp: DateTime(2026, 3, 1, 22, 30),
      isActive: true,
    ),
    AccessLogEntry(
      id: '6',
      name: 'Guest - Mike',
      type: 'qr',
      timestamp: DateTime(2026, 3, 1, 19, 15),
      isActive: true,
    ),
  ];

  List<AccessLogEntry> get _filteredEntries {
    return _allEntries.where((entry) {
      if (_selectedFilter != 'All' && entry.type != _selectedFilter.toLowerCase().replaceAll(' ', '')) {
        return false;
      }
      return true;
    }).toList();
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'bluetooth':
        return Icons.bluetooth;
      case 'qr':
        return Icons.qr_code_2;
      case 'manual':
        return Icons.vpn_key;
      default:
        return Icons.device_unknown;
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    if (dateTime.year == now.year &&
        dateTime.month == now.month &&
        dateTime.day == now.day) {
      return 'Today ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (dateTime.year == yesterday.year &&
        dateTime.month == yesterday.month &&
        dateTime.day == yesterday.day) {
      return 'Yesterday ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else {
      return 'Mar ${dateTime.day}, ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')} ${dateTime.hour >= 12 ? 'PM' : 'AM'}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Access Logs',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${_filteredEntries.length}',
              style: const TextStyle(
                color: AppColors.black,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                _buildFilterChip('All'),
                const SizedBox(width: 8),
                _buildFilterChip('Bluetooth'),
                const SizedBox(width: 8),
                _buildFilterChip('QR Code'),
                const SizedBox(width: 8),
                _buildFilterChip('Manual'),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Time Range: ${_dateRange.start.toStringAsFixed(0)} - ${_dateRange.end.toStringAsFixed(0)} hours',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                RangeSlider(
                  values: _dateRange,
                  min: 0,
                  max: 24,
                  divisions: 24,
                  activeColor: AppColors.accent,
                  inactiveColor: AppColors.border,
                  onChanged: (RangeValues values) {
                    setState(() {
                      _dateRange = values;
                    });
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: _filteredEntries.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history,
                          size: 48,
                          color: AppColors.subtle,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No access logs found',
                          style: TextStyle(
                            color: AppColors.subtle,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: _filteredEntries.length,
                    itemBuilder: (context, index) {
                      final entry = _filteredEntries[index];
                      return _buildAccessLogTile(entry);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : AppColors.elevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.black : AppColors.white,
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildAccessLogTile(AccessLogEntry entry) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.elevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              _getIconForType(entry.type),
              color: AppColors.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTime(entry.timestamp),
                  style: const TextStyle(
                    color: AppColors.subtle,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: entry.isActive ? const Color(0xFF4CAF50) : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}