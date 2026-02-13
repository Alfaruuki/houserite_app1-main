import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class AdminAnalyticsPage extends StatefulWidget {
  const AdminAnalyticsPage({super.key});

  @override
  State<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends State<AdminAnalyticsPage> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;

  // Analytics data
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
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    try {
      setState(() => _isLoading = true);

      // Load all analytics data in parallel - don't capture the result
      await Future.wait<void>([
        _loadUserStats(),
        _loadPropertyStats(),
        _loadRevenueData(),
        _loadRecentActivities(),
        _loadPropertyTypeData(),
        _loadMonthlyStats(),
        _loadUserGrowthData(),
      ]);

    } catch (e) {
      debugPrint('Error loading analytics: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load analytics: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadUserStats() async {
    try {
      final userResponse = await supabase
          .from('users')
          .select('uid');

      setState(() {
        _totalUsers = userResponse.length; // Just get the length of the list
      });

      print('User count: $_totalUsers');

    } catch (e) {
      debugPrint('Error loading user stats: $e');
      setState(() {
        _totalUsers = 0;
      });
    }
  }

  Future<void> _loadPropertyStats() async {
    try {
      final propertyResponse = await supabase.from('properties').select('uid');
      final pendingResponse = await supabase.from('properties').select('uid').eq('status', 'pending');
      final approvedResponse = await supabase.from('properties').select('uid').eq('status', 'approved');
      final rejectedResponse = await supabase.from('properties').select('uid').eq('status', 'rejected');
      final soldResponse = await supabase.from('properties').select('uid').eq('status', 'sold');
      final conversationsResponse = await supabase.from('conversations').select('id');

      setState(() {
        _totalProperties = propertyResponse.length;
        _pendingApprovals = pendingResponse.length;
        _approvedProperties = approvedResponse.length;
        _rejectedProperties = rejectedResponse.length;
        _soldProperties = soldResponse.length;
        _totalConversations = conversationsResponse.length;
      });

      print('Properties: $_totalProperties, Pending: $_pendingApprovals');

    } catch (e) {
      debugPrint('Error loading property stats: $e');
    }
  }

  Future<void> _loadRevenueData() async {
    // Assuming you have a transactions table with amount and status
    try {
      final revenueResponse = await supabase
          .from('transactions')
          .select('amount')
          .eq('status', 'completed');

      double revenue = 0;
      for (var transaction in revenueResponse) {
        revenue += (transaction['amount'] as num).toDouble();
      }

      setState(() {
        _totalRevenue = revenue;
      });
    } catch (e) {
      debugPrint('Error loading revenue: $e');
      // If transactions table doesn't exist, we'll skip this
    }
  }

  Future<void> _loadRecentActivities() async {
    try {
      // Get recent property approvals, rejections, and user signups
      final properties = await supabase
          .from('properties')
          .select('title, status, created_at')
          .order('created_at', ascending: false)
          .limit(10);

      final users = await supabase
          .from('users')
          .select('first_name, last_name, created_at')
          .order('created_at', ascending: false)
          .limit(5);

      List<Map<String, dynamic>> activities = [];

      // Add property activities
      for (var property in properties) {
        activities.add({
          'type': 'property',
          'title': property['title'] ?? 'Untitled Property',
          'subtitle': 'Status: ${property['status']}',
          'time': property['created_at'],
          'icon': Icons.home,
        });
      }

      // Add user activities
      for (var user in users) {
        activities.add({
          'type': 'user',
          'title': '${user['first_name']} ${user['last_name']}',
          'subtitle': 'New user registered',
          'time': user['created_at'],
          'icon': Icons.person_add,
        });
      }

      // Sort by time and take the 10 most recent
      activities.sort((a, b) => (b['time'] as String).compareTo(a['time'] as String));
      activities = activities.take(10).toList();

      setState(() {
        _recentActivities = activities;
      });
    } catch (e) {
      debugPrint('Error loading recent activities: $e');
    }
  }

  Future<void> _loadPropertyTypeData() async {
    try {
      final typeResponse = await supabase
          .from('properties')
          .select('listingType')
          .eq('status', 'approved');

      Map<String, int> typeCounts = {};
      for (var property in typeResponse) {
        final type = property['listingType'] ?? 'Other';
        typeCounts[type] = (typeCounts[type] ?? 0) + 1;
      }

      List<PropertyTypeData> data = [];
      typeCounts.forEach((key, value) {
        data.add(PropertyTypeData(key, value));
      });

      setState(() {
        _propertyTypeData = data;
      });
    } catch (e) {
      debugPrint('Error loading property type data: $e');
    }
  }

  Future<void> _loadMonthlyStats() async {
    try {
      // Get properties created in the last 6 months
      final sixMonthsAgo = DateTime.now().subtract(const Duration(days: 180));
      final propertiesResponse = await supabase
          .from('properties')
          .select('created_at, status')
          .gte('created_at', sixMonthsAgo.toIso8601String());

      // Group by month and status
      Map<String, Map<String, int>> monthlyData = {};

      for (var property in propertiesResponse) {
        final date = DateTime.parse(property['created_at'] as String);
        final monthKey = '${date.year}-${date.month}';
        final status = property['status'] as String? ?? 'unknown';

        if (!monthlyData.containsKey(monthKey)) {
          monthlyData[monthKey] = {
            'approved': 0,
            'pending': 0,
            'rejected': 0,
            'sold': 0,
            'total': 0,
          };
        }

        monthlyData[monthKey]![status] = (monthlyData[monthKey]![status] ?? 0) + 1;
        monthlyData[monthKey]!['total'] = (monthlyData[monthKey]!['total'] ?? 0) + 1;
      }

      // Convert to list for chart
      List<MonthlyStat> stats = [];
      monthlyData.forEach((key, value) {
        final parts = key.split('-');
        final year = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        stats.add(MonthlyStat(
          DateTime(year, month),
          value['approved'] ?? 0,
          value['pending'] ?? 0,
          value['rejected'] ?? 0,
          value['sold'] ?? 0,
          value['total'] ?? 0,
        ));
      });

      // Sort by date
      stats.sort((a, b) => a.month.compareTo(b.month));

      setState(() {
        _monthlyStats = stats;
      });
    } catch (e) {
      debugPrint('Error loading monthly stats: $e');
    }
  }

  Future<void> _loadUserGrowthData() async {
    try {
      final usersResponse = await supabase
          .from('users')
          .select('created_at');

      // Group by month
      Map<String, int> monthlyUserCounts = {};
      int cumulativeCount = 0;

      for (var user in usersResponse) {
        final date = DateTime.parse(user['created_at'] as String);
        final monthKey = '${date.year}-${date.month}';

        monthlyUserCounts[monthKey] = (monthlyUserCounts[monthKey] ?? 0) + 1;
      }

      // Convert to cumulative data for chart
      List<UserGrowthData> growthData = [];
      var sortedKeys = monthlyUserCounts.keys.toList()..sort();
      for (var key in sortedKeys) {
        final parts = key.split('-');
        final year = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        cumulativeCount += monthlyUserCounts[key]!;

        growthData.add(UserGrowthData(
          DateTime(year, month),
          cumulativeCount,
          monthlyUserCounts[key]!,
        ));
      }

      setState(() {
        _userGrowthData = growthData;
      });
    } catch (e) {
      debugPrint('Error loading user growth data: $e');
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
    final statusData = [
      StatusData('Approved', _approvedProperties, Colors.green),
      StatusData('Pending', _pendingApprovals, Colors.orange),
      StatusData('Rejected', _rejectedProperties, Colors.red),
      StatusData('Sold', _soldProperties, Colors.purple),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Property Status Distribution',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: SfCircularChart(
                series: <CircularSeries<StatusData, String>>[
                  DoughnutSeries<StatusData, String>(
                    dataSource: statusData,
                    xValueMapper: (StatusData data, _) => data.status,
                    yValueMapper: (StatusData data, _) => data.count,
                    pointColorMapper: (StatusData data, _) => data.color,
                    dataLabelSettings: const DataLabelSettings(isVisible: true),
                  )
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
              'Property Types',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: _propertyTypeData.isEmpty
                  ? const Center(child: Text('No data available'))
                  : SfCircularChart(
                series: <CircularSeries<PropertyTypeData, String>>[
                  PieSeries<PropertyTypeData, String>(
                    dataSource: _propertyTypeData,
                    xValueMapper: (PropertyTypeData data, _) => data.type,
                    yValueMapper: (PropertyTypeData data, _) => data.count,
                    dataLabelSettings: const DataLabelSettings(isVisible: true),
                  )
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
              'Monthly Property Activity',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: _monthlyStats.isEmpty
                  ? const Center(child: Text('No data available'))
                  : SfCartesianChart(
                primaryXAxis: CategoryAxis(),
                series: <CartesianSeries>[ // Use CartesianSeries instead of ChartSeries
                  ColumnSeries<MonthlyStat, String>(
                    dataSource: _monthlyStats,
                    xValueMapper: (MonthlyStat stat, _) =>
                        DateFormat('MMM yyyy').format(stat.month),
                    yValueMapper: (MonthlyStat stat, _) => stat.total,
                    name: 'Total',
                    color: Colors.blue,
                  ),
                  LineSeries<MonthlyStat, String>(
                    dataSource: _monthlyStats,
                    xValueMapper: (MonthlyStat stat, _) =>
                        DateFormat('MMM yyyy').format(stat.month),
                    yValueMapper: (MonthlyStat stat, _) => stat.approved,
                    name: 'Approved',
                    markerSettings: const MarkerSettings(isVisible: true),
                  )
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
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: _userGrowthData.isEmpty
                  ? const Center(child: Text('No data available'))
                  : SfCartesianChart(
                primaryXAxis: CategoryAxis(),
                series: <CartesianSeries<UserGrowthData, String>>[
                  LineSeries<UserGrowthData, String>(
                    dataSource: _userGrowthData,
                    xValueMapper: (UserGrowthData data, _) =>
                        DateFormat('MMM yyyy').format(data.month),
                    yValueMapper: (UserGrowthData data, _) => data.cumulative,
                    name: 'Total Users',
                    markerSettings: const MarkerSettings(isVisible: true),
                  )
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
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: _recentActivities.isEmpty
            ? const Padding(
          padding: EdgeInsets.all(16),
          child: Text('No recent activity'),
        )
            : ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _recentActivities.length,
          itemBuilder: (context, index) {
            final activity = _recentActivities[index];
            final time = activity['time'] != null
                ? DateFormat('MMM d, yyyy - hh:mm a').format(
                DateTime.parse(activity['time'] as String).toLocal())
                : 'Unknown time';

            return ListTile(
              leading: Icon(activity['icon'] as IconData, color: Colors.blue),
              title: Text(activity['title'] as String),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(activity['subtitle'] as String),
                  Text(time, style: const TextStyle(fontSize: 12)),
                ],
              ),
              trailing: const Icon(Icons.chevron_right),
            );
          },
        ),
      ),
    );
  }
}

// Data models for charts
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
  final int cumulative;
  final int monthly;

  UserGrowthData(this.month, this.cumulative, this.monthly);
}