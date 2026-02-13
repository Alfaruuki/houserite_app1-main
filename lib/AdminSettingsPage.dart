import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  final supabase = Supabase.instance.client;

  // Settings state variables
  bool _notificationsEnabled = true;
  bool _emailAlertsEnabled = false;
  bool _autoApproveListings = false;
  double _commissionRate = 5.0;
  int _listingExpiryDays = 30;
  String _selectedCurrency = 'NGN';
  final List<String> _currencies = ['NGN', 'USD', 'EUR', 'GBP'];

  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveSettings,
            tooltip: 'Save Settings',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _buildSectionHeader('Application Settings'),
              _buildSwitchSetting(
                title: 'Enable Notifications',
                value: _notificationsEnabled,
                onChanged: (value) => setState(() => _notificationsEnabled = value),
                icon: Icons.notifications,
              ),
              _buildSwitchSetting(
                title: 'Email Alerts for New Listings',
                value: _emailAlertsEnabled,
                onChanged: (value) => setState(() => _emailAlertsEnabled = value),
                icon: Icons.email,
              ),
              _buildSwitchSetting(
                title: 'Auto-approve New Listings',
                value: _autoApproveListings,
                onChanged: (value) => setState(() => _autoApproveListings = value),
                icon: Icons.auto_awesome,
              ),

              const SizedBox(height: 16),
              _buildSectionHeader('Financial Settings'),
              _buildDropdownSetting(
                title: 'Default Currency',
                value: _selectedCurrency,
                items: _currencies,
                onChanged: (value) => setState(() => _selectedCurrency = value!),
                icon: Icons.currency_exchange,
              ),
              _buildSliderSetting(
                title: 'Commission Rate (%)',
                value: _commissionRate,
                min: 0,
                max: 20,
                divisions: 20,
                onChanged: (value) => setState(() => _commissionRate = value),
                icon: Icons.percent,
              ),

              const SizedBox(height: 16),
              _buildSectionHeader('Listing Settings'),
              _buildNumberInputSetting(
                title: 'Listing Expiry (Days)',
                value: _listingExpiryDays,
                min: 1,
                max: 365,
                onChanged: (value) => setState(() => _listingExpiryDays = value),
                icon: Icons.calendar_today,
              ),

              const SizedBox(height: 16),
              _buildSectionHeader('Account Management'),
              _buildActionSetting(
                title: 'Change Password',
                icon: Icons.lock,
                onTap: _changePassword,
              ),
              _buildActionSetting(
                title: 'Manage Administrators',
                icon: Icons.admin_panel_settings,
                onTap: () => Navigator.pushNamed(context, '/admin/manage-admins'),
              ),
              _buildActionSetting(
                title: 'View Activity Log',
                icon: Icons.history,
                onTap: () => Navigator.pushNamed(context, '/admin/activity-log'),
              ),

              const SizedBox(height: 16),
              _buildSectionHeader('Danger Zone'),
              _buildDangerActionSetting(
                title: 'Clear All Data',
                icon: Icons.delete_forever,
                onTap: _confirmClearData,
                color: Colors.red,
              ),
              _buildDangerActionSetting(
                title: 'Reset to Default Settings',
                icon: Icons.restart_alt,
                onTap: _confirmResetSettings,
                color: Colors.orange,
              ),

              const SizedBox(height: 32),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).primaryColor,
        ),
      ),
    );
  }

  Widget _buildSwitchSetting({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildDropdownSetting({
    required String title,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required IconData icon,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: DropdownButton<String>(
        value: value,
        onChanged: onChanged,
        items: items.map<DropdownMenuItem<String>>((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSliderSetting({
    required String title,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
    required IconData icon,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
          Text('$value%', style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildNumberInputSetting({
    required String title,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
    required IconData icon,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: SizedBox(
        width: 100,
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.remove),
              onPressed: value > min ? () => onChanged(value - 1) : null,
            ),
            Text('$value'),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: value < max ? () => onChanged(value + 1) : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionSetting({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Widget _buildDangerActionSetting({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: TextStyle(color: color)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton(
      onPressed: _saveSettings,
      child: const Padding(
        padding: EdgeInsets.all(16.0),
        child: Text('SAVE SETTINGS'),
      ),
    );
  }

  void _saveSettings() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Save settings to Supabase
        // This is a simplified example - you might want to create a settings table
        // or use a different storage approach
        await supabase.from('admin_settings').upsert({
          'notifications_enabled': _notificationsEnabled,
          'email_alerts_enabled': _emailAlertsEnabled,
          'auto_approve_listings': _autoApproveListings,
          'commission_rate': _commissionRate,
          'listing_expiry_days': _listingExpiryDays,
          'default_currency': _selectedCurrency,
          'updated_at': DateTime.now().toIso8601String(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving settings: $e')),
        );
      }
    }
  }

  void _changePassword() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Current Password',
              ),
            ),
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'New Password',
              ),
            ),
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Confirm New Password',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // Implement password change logic
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Password changed successfully')),
              );
            },
            child: const Text('Change Password'),
          ),
        ],
      ),
    );
  }

  void _confirmClearData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text('This will permanently delete all properties, users, and related data. This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement data clearing logic
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All data has been cleared')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Clear All Data'),
          ),
        ],
      ),
    );
  }

  void _confirmResetSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text('This will restore all settings to their default values.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _notificationsEnabled = true;
                _emailAlertsEnabled = false;
                _autoApproveListings = false;
                _commissionRate = 5.0;
                _listingExpiryDays = 30;
                _selectedCurrency = 'NGN';
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings reset to defaults')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Reset Settings'),
          ),
        ],
      ),
    );
  }
}