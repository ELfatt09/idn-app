import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../models/attendance_record.dart';
import '../services/firebase_service.dart';
import '../widgets/export_report_widget.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({Key? key}) : super(key: key);

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  List<AttendanceRecord> _attendanceRecords = [];
  bool _isLoading = true;
  DateTime _selectedDate = DateTime.now();
  String _selectedFilter = 'All'; // All, Check In, Check Out

  @override
  void initState() {
    super.initState();
    _loadAttendanceRecords();
  }

  Future<void> _loadAttendanceRecords() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<AttendanceRecord> records =
          await FirebaseService.getAttendanceRecords(_selectedDate);

      setState(() {
        _attendanceRecords = records;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading attendance records: $e');
      setState(() {
        _isLoading = false;
      });

      _showErrorSnackBar('Failed to load attendance records: $e');
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(colorScheme: ColorScheme.fromSeed(seedColor: Colors.black)),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _loadAttendanceRecords();
    }
  }

  List<AttendanceRecord> _getFilteredRecords() {
    if (_selectedFilter == 'All') {
      return _attendanceRecords;
    }

    AttendanceType filterType = _selectedFilter == 'Check In'
        ? AttendanceType.checkIn
        : AttendanceType.checkOut;

    return _attendanceRecords
        .where((record) => record.type == filterType)
        .toList();
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Export Attendance Data'),
          content: const SizedBox(
            width: double.maxFinite,
            child: ExportReportWidget(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showRecordDetails(AttendanceRecord record) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                record.type == AttendanceType.checkIn
                    ? Icons.login
                    : Icons.logout,
                color: record.type == AttendanceType.checkIn
                    ? Colors.green
                    : Colors.red,
              ),
              const SizedBox(width: 8),
              Text(
                record.type == AttendanceType.checkIn
                    ? 'Check In Details'
                    : 'Check Out Details',
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('User', record.userName),
                _buildDetailRow(
                  'Time',
                  DateFormat('HH:mm:ss').format(record.timestamp),
                ),
                _buildDetailRow(
                  'Date',
                  DateFormat('EEEE, dd MMM yyyy').format(record.timestamp),
                ),
                if (record.confidence != null)
                  _buildDetailRow(
                    'Confidence',
                    '${(record.confidence! * 100).toStringAsFixed(1)}%',
                  ),
                const SizedBox(height: 16),

                if (record.photoPath != null &&
                    File(record.photoPath!).existsSync())
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Captured Photo:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(record.photoPath!),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ],
                  ),

                if (record.faceData != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      const Text(
                        'Face Detection Data:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      _buildFaceDataWidget(record.faceData!),
                    ],
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildFaceDataWidget(Map<String, dynamic> faceData) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (faceData['boundingBox'] != null)
            Text(
              'Face Size: ${faceData['boundingBox']['width'].toInt()} x ${faceData['boundingBox']['height'].toInt()}',
            ),

          if (faceData['headEulerAngleY'] != null)
            Text(
              'Head Rotation: ${faceData['headEulerAngleY'].toStringAsFixed(1)}°',
            ),

          if (faceData['smilingProbability'] != null)
            Text(
              'Smiling: ${(faceData['smilingProbability'] * 100).toStringAsFixed(1)}%',
            ),

          if (faceData['leftEyeOpenProbability'] != null)
            Text(
              'Left Eye Open: ${(faceData['leftEyeOpenProbability'] * 100).toStringAsFixed(1)}%',
            ),

          if (faceData['rightEyeOpenProbability'] != null)
            Text(
              'Right Eye Open: ${(faceData['rightEyeOpenProbability'] * 100).toStringAsFixed(1)}%',
            ),
        ],
      ),
    );
  }

  String _getAttendanceSummary() {
    List<AttendanceRecord> filteredRecords = _getFilteredRecords();
    int checkInCount = filteredRecords
        .where((r) => r.type == AttendanceType.checkIn)
        .length;
    int checkOutCount = filteredRecords
        .where((r) => r.type == AttendanceType.checkOut)
        .length;

    return 'Check In: $checkInCount, Check Out: $checkOutCount';
  }

  @override
  @override
  Widget build(BuildContext context) {
    final filteredRecords = _getFilteredRecords();

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Attendance History'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download),
            tooltip: "Export Data",
            onPressed: _showExportDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAttendanceRecords,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date
                GestureDetector(
                  onTap: _selectDate,
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.black),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          DateFormat('EEEE, dd MMM yyyy').format(_selectedDate),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Filter
                Row(
                  children: [
                    const Icon(Icons.filter_list, color: Colors.black),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: _selectedFilter,
                      underline: const SizedBox(),
                      items: ['All', 'Check In', 'Check Out']
                          .map((val) => DropdownMenuItem(
                                value: val,
                                child: Text(val),
                              ))
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedFilter = val ?? 'All'),
                    ),
                    const Spacer(),
                    Chip(
                      label: Text(_getAttendanceSummary(), style: const TextStyle(color: Colors.white)),
                      backgroundColor: Colors.black,
                      labelStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : filteredRecords.isEmpty
                    ? _buildEmptyState()
                    : _buildAttendanceList(filteredRecords),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            "No Records Found",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            DateFormat('dd MMM yyyy').format(_selectedDate),
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _loadAttendanceRecords,
            icon: const Icon(Icons.refresh),
            label: const Text("Try Again"),
          )
        ],
      ),
    );
  }

   Widget _buildAttendanceList(List<AttendanceRecord> records) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: records.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final record = records[i];
        final isCheckIn = record.type == AttendanceType.checkIn;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showRecordDetails(record),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                )
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: isCheckIn ? Colors.green : Colors.red,
                  child: Icon(
                    isCheckIn ? Icons.login : Icons.logout,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCheckIn ? "Check In" : "Check Out",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        record.userName,
                        style: TextStyle(color: Colors.grey[800]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('dd MMM yyyy, HH:mm:ss')
                            .format(record.timestamp),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        );
      },
    );
  }
}
