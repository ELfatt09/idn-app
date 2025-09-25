import 'package:flutter/material.dart';
import 'attendance_screen.dart';
import 'attendance_history_screen.dart';
import '../services/firebase_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;
  String _firebaseStatus = 'Initializing...';
  Color _firebaseStatusColor = Colors.orange;
  Map<String, dynamic> _syncStatus = {};
  bool _isReconnecting = false;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      setState(() {
        _isLoading = true;
        _firebaseStatus = 'Initializing Firebase...';
        _firebaseStatusColor = Colors.orange;
      });

      await FirebaseService.initialize();
      _syncStatus = FirebaseService.getSyncStatus();

      setState(() {
        _isLoading = false;
        _updateFirebaseStatus();
      });

      _testConnectionInBackground();
    } catch (e) {
      setState(() {
        _isLoading = false;
        _firebaseStatus = 'Initialization Error';
        _firebaseStatusColor = Colors.red;
      });
    }
  }

  void _updateFirebaseStatus() {
    if (FirebaseService.hasPermissionError) {
      _firebaseStatus = 'Permission Denied';
      _firebaseStatusColor = Colors.red;
    } else if (FirebaseService.isInitialized) {
      _firebaseStatus = 'Online';
      _firebaseStatusColor = Colors.green;
    } else if (FirebaseService.isOfflineMode) {
      _firebaseStatus = 'Offline Mode';
      _firebaseStatusColor = Colors.orange;
    } else {
      _firebaseStatus = 'Disconnected';
      _firebaseStatusColor = Colors.red;
    }
  }

  Future<void> _testConnectionInBackground() async {
    await Future.delayed(const Duration(seconds: 2));

    if (mounted && !FirebaseService.isInitialized) {
      bool connectionResult = await FirebaseService.testConnection();

      if (mounted) {
        setState(() {
          _syncStatus = FirebaseService.getSyncStatus();
          _updateFirebaseStatus();
        });

        if (connectionResult) {
          _showSnackBar('Connection restored!', Colors.green);
        }
      }
    }
  }

  Future<void> _attemptReconnection() async {
    setState(() {
      _isReconnecting = true;
      _firebaseStatus = 'Reconnecting...';
      _firebaseStatusColor = Colors.black;
    });

    try {
      bool success = await FirebaseService.attemptReconnection();

      setState(() {
        _isReconnecting = false;
        _syncStatus = FirebaseService.getSyncStatus();
        _updateFirebaseStatus();
      });

      if (success) {
        _showSnackBar('Reconnection successful!', Colors.green);
      } else {
        _showSnackBar(
          'Reconnection failed. Check your internet connection.',
          Colors.red,
        );
      }
    } catch (e) {
      setState(() {
        _isReconnecting = false;
        _updateFirebaseStatus();
      });
      _showSnackBar('Reconnection error: $e', Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  // --- UI ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Attendance System'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isReconnecting ? null : _attemptReconnection,
          ),
        ],
      ),
      body: _isLoading ? _buildLoadingScreen() : _buildMainContent(),
    );
  }

  Widget _buildLoadingScreen() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Initializing services...', style: TextStyle(fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Welcome Card
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: const [
                  Icon(Icons.face_retouching_natural,
                      size: 72, color: Colors.black),
                  SizedBox(height: 16),
                  Text(
                    'Welcome to Face Attendance',
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Use facial recognition for quick and secure attendance tracking',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Grid Navigation
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            children: [
              _buildNavigationCard(
                'History',
                Icons.history,
                Colors.blue,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AttendanceHistoryScreen()),
                  );
                },
              ),
              _buildNavigationCard(
                'Check In',
                Icons.login,
                Colors.green,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const AttendanceScreen(mode: AttendanceMode.checkIn),
                    ),
                  );
                },
              ),
              _buildNavigationCard(
                'Check Out',
                Icons.logout,
                Colors.red,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const AttendanceScreen(mode: AttendanceMode.checkOut),
                    ),
                  );
                },
              ),
              _buildNavigationCard(
                'Summary',
                Icons.analytics,
                Colors.purple,
                () {
                  // TODO: Navigate to summary screen
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Status Card
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: const [
                      Icon(Icons.settings, color: Colors.black54),
                      SizedBox(width: 8),
                      Text(
                        "System Status",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildStatusItem("🔥 Firebase", _firebaseStatus,
                      _firebaseStatusColor),
                  _buildStatusItem("📱 Camera", "Ready", Colors.green),
                  _buildStatusItem("🤖 ML Kit", "Ready", Colors.green),
                  if (_syncStatus['localRecordsCount'] != null &&
                      _syncStatus['localRecordsCount'] > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.storage,
                                size: 18, color: Colors.orange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "${_syncStatus['localRecordsCount']} records stored locally",
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.orange),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationCard(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.15), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(2, 4),
            )
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusItem(String label, String status, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(status,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}
