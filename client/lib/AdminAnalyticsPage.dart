import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/Service/api_service.dart';

class AdminAnalyticsPage extends StatefulWidget {
  const AdminAnalyticsPage({super.key});

  @override
  State<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends State<AdminAnalyticsPage> {
  bool _isLoading = true;
  final _secureStorage = const FlutterSecureStorage();
  String? _token;

  // Analytics data with default values
  int _totalUsers = 0;
  int _totalProperties = 0;
  int _pendingApprovals = 0;
  int _approvedProperties = 0;
  int _rejectedProperties = 0;
  int _soldProperties = 0;
  int _totalConversations = 0;
  double _totalRevenue = 0;

  List<Map<String, dynamic>> _recentActivities = [];
  List<PropertyTypeData> _propertyTypeData = [];
  List<MonthlyStat> _monthlyStats = [];
  List<UserGrowthData> _userGrowthData = [];

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    _token = await _secureStorage.read(key: 'auth_token');
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    if (_token == null) {
      debugPrint('DEBUG: Token is null');
      setState(() => _isLoading = false);
      return;
    }

    try {
      setState(() => _isLoading = true);

      // Load all analytics data in parallel
      debugPrint('DEBUG: Loading user count...');
      final userCount = await ApiService.getUserCount(token: _token!);
      debugPrint('DEBUG: User count = $userCount');

      debugPrint('DEBUG: Loading property count...');
      final propertyCount = await ApiService.getPropertyCount(token: _token!);
      debugPrint('DEBUG: Property count = $propertyCount');

      debugPrint('DEBUG: Loading status counts...');
      final statusCounts = await ApiService.getPropertyCountsByStatus(token: _token!);
      debugPrint('DEBUG: Status counts = $statusCounts');

      debugPrint('DEBUG: Loading type counts...');
      final typeCounts = await ApiService.getPropertyCountsByType(token: _token!);
      debugPrint('DEBUG: Type counts = $typeCounts');

      setState(() {
        _totalUsers = userCount;
        _totalProperties = propertyCount;
        _pendingApprovals = statusCounts['pending'] ?? 0;
        _approvedProperties = statusCounts['approved'] ?? 0;
        _rejectedProperties = statusCounts['rejected'] ?? 0;
        _soldProperties = statusCounts['sold'] ?? 0;
        _totalConversations = 0; // TODO: Add conversation count endpoint
        _totalRevenue = 0; // TODO: Add revenue calculation endpoint

        // Build property type data
        _propertyTypeData = [];
        typeCounts.forEach((type, count) {
          _propertyTypeData.add(PropertyTypeData(type, count));
        });

        // Mock monthly stats (TODO: integrate with backend)
        _monthlyStats = [
          MonthlyStat(DateTime(2024, 1), 5, 3, 0, 1, 9),
          MonthlyStat(DateTime(2024, 2), 8, 2, 1, 2, 13),
          MonthlyStat(DateTime(2024, 3), 4, 4, 0, 2, 10),
          MonthlyStat(DateTime(2024, 4), 6, 3, 1, 3, 13),
          MonthlyStat(DateTime(2024, 5), 3, 5, 0, 2, 10),
          MonthlyStat(DateTime(2024, 6), 7, 4, 1, 4, 16),
        ];

        // Mock user growth data (TODO: integrate with backend)
        _userGrowthData = [
          UserGrowthData(DateTime(2024, 1), 20, 20),
          UserGrowthData(DateTime(2024, 2), 55, 35),
          UserGrowthData(DateTime(2024, 3), 97, 42),
          UserGrowthData(DateTime(2024, 4), 152, 55),
        ];

        // Mock recent activities (TODO: fetch from backend)
        _recentActivities = [
          {
            'type': 'property',
            'title': 'Latest Property Added',
            'subtitle': 'Status: Pending',
            'time': DateTime.now().subtract(const Duration(hours: 2)),
            'icon': Icons.home,
          },
          {
            'type': 'user',
            'title': 'New User Registration',
            'subtitle': 'New user registered',
            'time': DateTime.now().subtract(const Duration(hours: 5)),
            'icon': Icons.person_add,
          },
        ];
      });

    } catch (e) {
      debugPrint('Error loading analytics: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load analytics: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAnalyticsData,
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary Cards
            _buildSummaryCards(),

            const SizedBox(height: 24),

            // Charts Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _buildPropertyStatusChart(),
                      const SizedBox(height: 16),
                      _buildPropertyTypeChart(),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      _buildMonthlyActivityChart(),
                      const SizedBox(height: 16),
                      _buildUserGrowthChart(),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Recent Activity
            const Text(
              'Recent Activity',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildRecentActivityList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildSummaryCard('Total Users', _totalUsers.toString(), Icons.people, Colors.blue),
        _buildSummaryCard('Total Properties', _totalProperties.toString(), Icons.home, Colors.green),
        _buildSummaryCard('Pending Approvals', _pendingApprovals.toString(), Icons.pending_actions, Colors.orange),
        _buildSummaryCard('Approved Properties', _approvedProperties.toString(), Icons.check_circle, Colors.teal),
        _buildSummaryCard('Sold Properties', _soldProperties.toString(), Icons.attach_money, Colors.purple),
        _buildSummaryCard('Total Conversations', _totalConversations.toString(), Icons.chat, Colors.indigo),
        if (_totalRevenue > 0)
          _buildSummaryCard('Total Revenue', '₦${_totalRevenue.toStringAsFixed(2)}', Icons.currency_exchange, Colors.green),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 150,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPropertyStatusChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Property Status Distribution',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: SfCircularChart(
                series: <CircularSeries>[
                  PieSeries<StatusData, String>(
                    dataSource: [
                      StatusData('Approved', _approvedProperties, Colors.green),
                      StatusData('Pending', _pendingApprovals, Colors.orange),
                      StatusData('Rejected', _rejectedProperties, Colors.red),
                      StatusData('Sold', _soldProperties, Colors.purple),
                    ],
                    xValueMapper: (StatusData data, _) => data.status,
                    yValueMapper: (StatusData data, _) => data.count,
                    pointColorMapper: (StatusData data, _) => data.color,
                    dataLabelSettings: const DataLabelSettings(isVisible: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertyTypeChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Property Type Distribution',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (_propertyTypeData.isEmpty)
              const Center(child: Text('No data available'))
            else
              SizedBox(
                height: 300,
                child: SfCartesianChart(
                  primaryXAxis: CategoryAxis(),
                  series: <CartesianSeries>[
                    BarSeries<PropertyTypeData, String>(
                      dataSource: _propertyTypeData,
                      xValueMapper: (PropertyTypeData data, _) => data.type,
                      yValueMapper: (PropertyTypeData data, _) => data.count,
                      color: Colors.teal,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyActivityChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Monthly Activity',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (_monthlyStats.isEmpty)
              const Center(child: Text('No data available'))
            else
              SizedBox(
                height: 300,
                child: SfCartesianChart(
                  primaryXAxis: CategoryAxis(),
                  series: <CartesianSeries>[
                    LineSeries<MonthlyStat, String>(
                      dataSource: _monthlyStats,
                      xValueMapper: (MonthlyStat data, _) => DateFormat('MMM').format(data.month),
                      yValueMapper: (MonthlyStat data, _) => data.approved,
                      name: 'Approved',
                      color: Colors.green,
                    ),
                    LineSeries<MonthlyStat, String>(
                      dataSource: _monthlyStats,
                      xValueMapper: (MonthlyStat data, _) => DateFormat('MMM').format(data.month),
                      yValueMapper: (MonthlyStat data, _) => data.pending,
                      name: 'Pending',
                      color: Colors.orange,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserGrowthChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'User Growth',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: SfCartesianChart(
                primaryXAxis: CategoryAxis(),
                series: <CartesianSeries>[
                  LineSeries<UserGrowthData, String>(
                    dataSource: _userGrowthData,
                    xValueMapper: (UserGrowthData data, _) => DateFormat('MMM').format(data.month),
                    yValueMapper: (UserGrowthData data, _) => data.cumulativeCount,
                    color: Colors.blue,
                    markerSettings: const MarkerSettings(isVisible: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivityList() {
    return Card(
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _recentActivities.length,
        itemBuilder: (context, index) {
          final activity = _recentActivities[index];
          return ListTile(
            leading: Icon(activity['icon'] as IconData),
            title: Text(activity['title'] as String),
            subtitle: Text(activity['subtitle'] as String),
            trailing: Text(
              DateFormat('MM/dd HH:mm').format(activity['time'] as DateTime),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          );
        },
      ),
    );
  }
}

// Data models
class StatusData {
  final String status;
  final int count;
  final Color color;

  StatusData(this.status, this.count, this.color);
}

class PropertyTypeData {
  final String type;
  final int count;

  PropertyTypeData(this.type, this.count);
}

class MonthlyStat {
  final DateTime month;
  final int approved;
  final int pending;
  final int rejected;
  final int sold;
  final int total;

  MonthlyStat(this.month, this.approved, this.pending, this.rejected, this.sold, this.total);
}

class UserGrowthData {
  final DateTime month;
  final int cumulativeCount;
  final int newUsers;

  UserGrowthData(this.month, this.cumulativeCount, this.newUsers);
}
